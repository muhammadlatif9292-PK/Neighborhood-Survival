# Gemini Batch D3 Response

## 1. Game/scripts/combat/combat_router.gd

`
class_name CombatRouter
extends Node

enum Phase {
	IDLE,
	TRANSITIONING,
	ACTIVE,
	ENDING,
}

signal phase_changed(old_phase: int, new_phase: int)
signal strike_resolved(outcome: CombatHitCheck.Outcome)
signal player_hit(agent_id: StringName, stagger_s: float, accepted: bool)
signal loop_ended(outcome: StringName, reason: StringName)
signal bind_failed(missing: PackedStringArray)
signal fight_rejected(reasons: PackedStringArray)

const EPSILON: float = 0.0001
const DUMMY_SCENE_PATH := "res://scenes/combat_dummy.tscn"

const REQUIRED_KEYS: Array[String] = [
	"player",
	"camera_rig",
	"gate",
	"transition",
	"encounter",
	"filter",
	"pool",
]

const REQUIRED_METHODS: Dictionary = {
	"player": ["apply_stagger", "get_gameplay_mode", "get_locomotion_state", "is_staggered", "teleport"],
	"camera_rig": ["get_look_ray"],
	"gate": ["request_fight", "evaluate", "notify_returned"],
	"transition": ["enter", "return_to_run", "get_active_arena"],
	"encounter": ["configure", "attach", "begin", "request_attack_token", "release_attack_token", "request_retreat", "abort", "is_running"],
	"filter": ["evaluate_ray_target", "tick_reticle", "filter_aim_candidates", "can_register_hit", "filter_melee_targets", "filter_aoe_targets"],
	"pool": ["request_token", "refresh_token", "release_token", "has_token", "tick", "get_active_count", "clear"],
}

const REQUIRED_SIGNALS: Dictionary = {
	"gate": ["fight_requested", "fight_rejected"],
	"transition": ["entered_arena", "returned_to_run"],
	"encounter": ["ended", "target_defeated"],
	"pool": ["token_granted", "token_denied", "token_released"],
}

var _phase: int = Phase.IDLE
var _bound: bool = false
var _arena_parent_ok: bool = true
var _default_mode_name: StringName = &"ESCAPE"

var _player: Variant = null
var _camera_rig: Variant = null
var _gate: Variant = null
var _transition: Variant = null
var _encounter: Variant = null
var _filter: Variant = null
var _pool: Variant = null
var _debug_ui: Variant = null

var _hit_check: CombatHitCheck = CombatHitCheck.new()
var _dummy_scene: PackedScene = null
var _snapshot_provider: Callable = Callable()
var _spawned_dummies: Array[Node3D] = []

var _transition_elapsed_s: float = 0.0
var _active_elapsed_s: float = 0.0
var _cooldown_remaining_s: float = 0.0
var _tick_id: int = 0
var _last_strike_tick: int = -1
var _reticle_fire_allowed: bool = true

var _cleanup_done: bool = false
var _fight_requested_received: bool = false
var _entered_arena_received: bool = false
var _pending_abort_reason: StringName = &""

var _stats: Dictionary = {
	"strikes": 0,
	"rejected": 0,
	"player_hits": 0,
	"player_hits_rejected": 0,
	"late_strikes_dropped": 0,
}


func _init() -> void:
	process_physics_priority = -10


func _ready() -> void:
	process_physics_priority = -10
	if _dummy_scene == null:
		_dummy_scene = load(DUMMY_SCENE_PATH) as PackedScene


func _exit_tree() -> void:
	if _phase == Phase.TRANSITIONING or _phase == Phase.ACTIVE:
		abort(&"EXIT_TREE")
	unbind()


func _physics_process(delta: float) -> void:
	if _phase == Phase.TRANSITIONING or _phase == Phase.ACTIVE:
		step_active(delta)


static func _is_valid_obj(v: Variant) -> bool:
	return typeof(v) == TYPE_OBJECT and is_instance_valid(v)


static func _is_valid_node3d(v: Variant) -> bool:
	return _is_valid_obj(v) and v is Node3D


static func find_arena_root(from: Variant) -> Node3D:
	if not _is_valid_obj(from):
		return null
	if from.has_method("get_active_arena"):
		var raw: Variant = from.call("get_active_arena")
		if _is_valid_node3d(raw):
			return raw as Node3D
	if from is Node:
		var root_node: Node = from as Node
		for child in root_node.get_children():
			if child is Node3D and child.get_node_or_null("SpawnPoint_01") != null:
				return child as Node3D
			var nested: Node3D = find_arena_root(child)
			if nested != null:
				return nested
	return null


func bind(refs: Dictionary) -> bool:
	var missing := PackedStringArray()
	for key in REQUIRED_KEYS:
		if not refs.has(key) or not _is_valid_obj(refs[key]):
			missing.append("%s.missing" % key)
			continue
		var obj: Object = refs[key] as Object
		var methods: Array = REQUIRED_METHODS.get(key, [])
		for m_v in methods:
			var m_name: String = String(m_v)
			if not obj.has_method(m_name):
				missing.append("%s.%s" % [key, m_name])
		var sigs: Array = REQUIRED_SIGNALS.get(key, [])
		for s_v in sigs:
			var s_name: String = String(s_v)
			if not obj.has_signal(s_name):
				missing.append("%s.%s" % [key, s_name])

	if not missing.is_empty():
		bind_failed.emit(missing)
		return false

	if _bound:
		unbind()

	_player = refs["player"]
	_camera_rig = refs["camera_rig"]
	_gate = refs["gate"]
	_transition = refs["transition"]
	_encounter = refs["encounter"]
	_filter = refs["filter"]
	_pool = refs["pool"]
	_bound = true

	if _dummy_scene == null:
		_dummy_scene = load(DUMMY_SCENE_PATH) as PackedScene

	_hit_check.setup(_filter)
	_encounter.call("configure", Callable(self, "_spawn_dummy"), _filter, _pool)
	_encounter.call("attach", _gate, _transition)

	if not _gate.is_connected("fight_rejected", _on_gate_fight_rejected):
		_gate.connect("fight_rejected", _on_gate_fight_rejected)

	return true


func bind_debug_ui(ui: Variant) -> bool:
	if _is_valid_obj(_debug_ui):
		if _debug_ui.has_signal("action_requested") and _debug_ui.is_connected("action_requested", _on_debug_action_requested):
			_debug_ui.disconnect("action_requested", _on_debug_action_requested)
	_debug_ui = null
	if not _is_valid_obj(ui) or not ui.has_signal("action_requested"):
		return false
	_debug_ui = ui
	if not _debug_ui.is_connected("action_requested", _on_debug_action_requested):
		_debug_ui.connect("action_requested", _on_debug_action_requested)
	return true


func unbind() -> void:
	_deactivate_all_dummies()
	_disconnect_encounter_signals()
	if _is_valid_obj(_gate):
		if _gate.has_signal("fight_rejected") and _gate.is_connected("fight_rejected", _on_gate_fight_rejected):
			_gate.disconnect("fight_rejected", _on_gate_fight_rejected)
	if _is_valid_obj(_debug_ui):
		if _debug_ui.has_signal("action_requested") and _debug_ui.is_connected("action_requested", _on_debug_action_requested):
			_debug_ui.disconnect("action_requested", _on_debug_action_requested)

	_spawned_dummies.clear()
	_player = null
	_camera_rig = null
	_gate = null
	_transition = null
	_encounter = null
	_filter = null
	_pool = null
	_debug_ui = null
	_hit_check.setup(null)
	_bound = false


func set_snapshot_provider(cb: Callable) -> void:
	_snapshot_provider = cb


func set_arena_parent_ok(v: bool) -> void:
	_arena_parent_ok = v


func get_phase() -> int:
	return _phase


func is_reticle_fire_allowed() -> bool:
	return _reticle_fire_allowed


func get_candidates() -> Array[Node3D]:
	var clean: Array[Node3D] = []
	for item in _spawned_dummies:
		if _is_valid_node3d(item) and item.is_inside_tree():
			clean.append(item)
	return clean


func get_stats() -> Dictionary:
	return _stats.duplicate(true)


func request_fight(now_s: float = -1.0) -> bool:
	if not _bound or _phase != Phase.IDLE:
		return false
	if (
		not _is_valid_obj(_gate)
		or not _is_valid_obj(_transition)
		or not _is_valid_obj(_encounter)
		or not _is_valid_node3d(_player)
		or not _is_valid_obj(_filter)
		or not _is_valid_obj(_pool)
	):
		return false

	var mode_name: StringName = _read_player_mode_name()
	var eligibility: FightEligibility = FightEligibilityAdapter.build(
		_player,
		mode_name,
		_arena_parent_ok
	)

	_cleanup_done = false
	_fight_requested_received = false
	_entered_arena_received = false
	_pending_abort_reason = &""
	_transition_elapsed_s = 0.0
	_active_elapsed_s = 0.0

	_connect_encounter_signals()

	var accepted: bool = false
	if now_s >= 0.0:
		accepted = bool(_gate.call("request_fight", eligibility, now_s))
	else:
		accepted = bool(_gate.call("request_fight", eligibility))

	if not accepted or not _fight_requested_received:
		if _phase == Phase.IDLE:
			_disconnect_encounter_signals()
		return false

	return _phase == Phase.ACTIVE or _phase == Phase.TRANSITIONING


func step_active(delta: float) -> void:
	if delta <= 0.0:
		return

	if _phase == Phase.TRANSITIONING:
		_transition_elapsed_s += delta
		if _transition_elapsed_s + EPSILON >= CombatTuning.f("transition_timeout_s"):
			_cleanup_failed_transition(&"TRANSITION_TIMEOUT")
		return

	if _phase != Phase.ACTIVE:
		return

	# (1) Advance tick counter and strike cooldown.
	_tick_id += 1
	_cooldown_remaining_s = maxf(0.0, _cooldown_remaining_s - delta)

	# (2) Freed player guard.
	if not _is_valid_node3d(_player):
		abort(&"PLAYER_LOST")
		return

	# (3) Tick attack token pool.
	if _is_valid_obj(_pool) and _pool.has_method("tick"):
		_pool.call("tick", delta)

	# (4) Encounter timeout watchdog.
	_active_elapsed_s += delta
	if _active_elapsed_s + EPSILON >= CombatTuning.f("encounter_timeout_s"):
		abort(&"TIMEOUT")
		return

	# (5) Reticle safety query (tick_reticle returns is_lowered -> fire allowed = not lowered).
	var space: PhysicsDirectSpaceState3D = _get_space()
	if space != null and _is_valid_obj(_filter) and _is_valid_obj(_camera_rig):
		var ray_max_m: float = CombatTuning.f("test_strike.ray_max_m")
		var look: Dictionary = _get_look_ray(ray_max_m)
		var origin: Vector3 = look.get("origin", Vector3.ZERO)
		var dir: Vector3 = look.get("direction", Vector3.FORWARD)
		var excl: Array[RID] = _build_player_exclude()
		var verdict: Variant = _filter.evaluate_ray_target(
			space,
			origin,
			dir,
			ray_max_m,
			0xFFFFFFFF,
			excl
		)
		var lowered: bool = bool(_filter.tick_reticle(verdict, delta))
		_reticle_fire_allowed = not lowered


func test_strike(vec: int, use_assist: bool = false) -> CombatHitCheck.Outcome:
	if not _is_valid_obj(_filter):
		var no_flt := CombatHitCheck.Outcome.new()
		no_flt.vec = vec
		no_flt.accepted = false
		no_flt.reason = &"NO_FILTER"
		return no_flt

	if _phase != Phase.ACTIVE:
		return null

	if _cooldown_remaining_s > EPSILON or _last_strike_tick == _tick_id:
		var cd := CombatHitCheck.Outcome.new()
		cd.vec = vec
		cd.accepted = false
		cd.reason = &"COOLDOWN"
		_stats["rejected"] = int(_stats["rejected"]) + 1
		strike_resolved.emit(cd)
		return cd

	if vec == SafetyTypes.Vec.RAY and not _reticle_fire_allowed:
		var sup := CombatHitCheck.Outcome.new()
		sup.vec = vec
		sup.accepted = false
		sup.reason = &"SUPPRESSED"
		_stats["rejected"] = int(_stats["rejected"]) + 1
		strike_resolved.emit(sup)
		return sup

	var req: CombatStrikeRequest = null
	match vec:
		SafetyTypes.Vec.RAY:
			var look: Dictionary = _get_look_ray(CombatTuning.f("test_strike.ray_max_m"))
			req = CombatStrikeRequest.ray(look, use_assist)
		SafetyTypes.Vec.MELEE:
			var p_pos: Vector3 = (_player as Node3D).global_position if _is_valid_node3d(_player) else Vector3.ZERO
			req = CombatStrikeRequest.melee(p_pos, _get_player_forward())
		SafetyTypes.Vec.AOE:
			var p_pos: Vector3 = (_player as Node3D).global_position if _is_valid_node3d(_player) else Vector3.ZERO
			var center: Vector3 = p_pos + _get_player_forward() * CombatTuning.f("test_strike.aoe_forward_m")
			req = CombatStrikeRequest.aoe(center)
		_:
			req = CombatStrikeRequest.new()
			req.vec = vec

	var out: CombatHitCheck.Outcome = _hit_check.execute(
		req,
		_get_space(),
		get_candidates(),
		_build_player_exclude()
	)
	_last_strike_tick = _tick_id
	_cooldown_remaining_s = CombatTuning.f("test_strike.cooldown_s")
	_stats["strikes"] = int(_stats["strikes"]) + 1
	if not out.accepted:
		_stats["rejected"] = int(_stats["rejected"]) + 1
	strike_resolved.emit(out)
	return out


func strike_ray(use_assist: bool = false) -> CombatHitCheck.Outcome:
	return test_strike(SafetyTypes.Vec.RAY, use_assist)


func strike_melee() -> CombatHitCheck.Outcome:
	return test_strike(SafetyTypes.Vec.MELEE, false)


func strike_aoe() -> CombatHitCheck.Outcome:
	return test_strike(SafetyTypes.Vec.AOE, false)


func request_retreat() -> bool:
	if _phase == Phase.TRANSITIONING:
		_cleanup_failed_transition(&"RETREAT")
		return true
	if _phase != Phase.ACTIVE:
		return false
	_deactivate_all_dummies()
	if _is_valid_obj(_encounter) and _encounter.has_method("request_retreat"):
		return bool(_encounter.call("request_retreat"))
	return false


func abort(reason: StringName = &"ABORT") -> bool:
	if _phase == Phase.TRANSITIONING:
		_cleanup_failed_transition(reason)
		return true
	if _phase != Phase.ACTIVE:
		return false
	_deactivate_all_dummies()
	_pending_abort_reason = reason
	if _is_valid_obj(_encounter) and _encounter.has_method("abort"):
		var ok: bool = bool(_encounter.call("abort", reason))
		if not ok and _phase == Phase.ACTIVE:
			_pending_abort_reason = &""
		return ok
	_pending_abort_reason = &""
	return false


func _set_phase(new_phase: int) -> void:
	if _phase == new_phase:
		return
	var old_phase: int = _phase
	_phase = new_phase
	phase_changed.emit(old_phase, new_phase)


func _connect_encounter_signals() -> void:
	if _is_valid_obj(_gate):
		if _gate.has_signal("fight_requested") and not _gate.is_connected("fight_requested", _on_gate_fight_requested):
			_gate.connect("fight_requested", _on_gate_fight_requested)
	if _is_valid_obj(_transition):
		if _transition.has_signal("entered_arena") and not _transition.is_connected("entered_arena", _on_transition_entered_arena):
			_transition.connect("entered_arena", _on_transition_entered_arena)
	if _is_valid_obj(_encounter):
		if _encounter.has_signal("ended") and not _encounter.is_connected("ended", _on_encounter_ended):
			_encounter.connect("ended", _on_encounter_ended)


func _disconnect_encounter_signals() -> void:
	if _is_valid_obj(_gate):
		if _gate.has_signal("fight_requested") and _gate.is_connected("fight_requested", _on_gate_fight_requested):
			_gate.disconnect("fight_requested", _on_gate_fight_requested)
	if _is_valid_obj(_transition):
		if _transition.has_signal("entered_arena") and _transition.is_connected("entered_arena", _on_transition_entered_arena):
			_transition.disconnect("entered_arena", _on_transition_entered_arena)
	if _is_valid_obj(_encounter):
		if _encounter.has_signal("ended") and _encounter.is_connected("ended", _on_encounter_ended):
			_encounter.disconnect("ended", _on_encounter_ended)


func _on_gate_fight_rejected(reasons: Variant) -> void:
	var packed := PackedStringArray()
	if reasons is PackedStringArray:
		packed = reasons
	elif typeof(reasons) == TYPE_ARRAY:
		for r in reasons:
			packed.append(String(r))
	fight_rejected.emit(packed)


func _on_gate_fight_requested(_arena_id: Variant = &"") -> void:
	if _phase != Phase.IDLE:
		return
	_fight_requested_received = true
	_cleanup_done = false
	_entered_arena_received = false
	_transition_elapsed_s = 0.0
	_set_phase(Phase.TRANSITIONING)

	var snapshot: Dictionary = {}
	if _snapshot_provider.is_valid():
		var raw_snap: Variant = _snapshot_provider.call()
		if typeof(raw_snap) == TYPE_DICTIONARY:
			snapshot = raw_snap as Dictionary

	if not _is_valid_obj(_transition) or not _transition.has_method("enter"):
		_cleanup_failed_transition(&"ENTER_FAILED")
		return

	var enter_ok: bool = bool(_transition.call("enter", snapshot))
	if not enter_ok and _phase == Phase.TRANSITIONING:
		_cleanup_failed_transition(&"ENTER_FAILED")


func _on_transition_entered_arena(_arena_id: Variant = &"") -> void:
	if _phase != Phase.TRANSITIONING:
		return
	_entered_arena_received = true
	var arena_root: Node3D = find_arena_root(_transition)
	_begin_encounter_with_arena(arena_root)


func _begin_encounter_with_arena(arena_root: Node3D) -> void:
	if _phase != Phase.TRANSITIONING:
		return
	if arena_root == null or not is_instance_valid(arena_root) or not _is_valid_obj(_encounter):
		_cleanup_failed_transition(&"BEGIN_FAILED")
		return

	_spawned_dummies.clear()
	var began: bool = bool(_encounter.call("begin", arena_root))
	if not began:
		_cleanup_failed_transition(&"BEGIN_FAILED")
		return

	# Encounter might have ended synchronously during begin().
	if _phase != Phase.TRANSITIONING:
		return

	for d in _spawned_dummies:
		if _is_valid_obj(d) and d is CombatDummy:
			var ag: DummyThreatAgent = (d as CombatDummy).get_agent()
			if ag != null and is_instance_valid(ag):
				ag.activate(_player)

	_active_elapsed_s = 0.0
	_cooldown_remaining_s = 0.0
	_last_strike_tick = -1
	_reticle_fire_allowed = true
	_set_phase(Phase.ACTIVE)


func _cleanup_failed_transition(reason: StringName) -> void:
	if _cleanup_done:
		return
	_cleanup_done = true
	_deactivate_all_dummies()
	_spawned_dummies.clear()
	if _is_valid_obj(_pool) and _pool.has_method("clear"):
		_pool.call("clear")
	_disconnect_encounter_signals()

	var did_ret: bool = false
	var transition_valid: bool = _is_valid_obj(_transition)
	if transition_valid and _transition.has_method("return_to_run"):
		did_ret = bool(_transition.call("return_to_run", &"ABORT"))

	var transition_gate: Variant = _transition.get("_fight_gate") if transition_valid else null
	var need_direct_notify: bool = (
		not transition_valid
		or not did_ret
		or transition_gate != _gate
	)
	if need_direct_notify and _is_valid_obj(_gate) and _gate.has_method("notify_returned"):
		_gate.call("notify_returned", &"ABORT")

	_set_phase(Phase.ENDING)
	loop_ended.emit(&"ABORT", reason)
	call_deferred("_finish_ending_to_idle")


func _on_encounter_ended(outcome: Variant) -> void:
	if _phase == Phase.IDLE or _phase == Phase.ENDING:
		return
	_cleanup_done = true
	_deactivate_all_dummies()
	_disconnect_encounter_signals()
	_spawned_dummies.clear()

	var outcome_sn: StringName = &"ABORT"
	if typeof(outcome) == TYPE_STRING_NAME or typeof(outcome) == TYPE_STRING:
		outcome_sn = StringName(outcome)
	var reason_sn: StringName = _pending_abort_reason if not String(_pending_abort_reason).is_empty() else outcome_sn
	_pending_abort_reason = &""

	_set_phase(Phase.ENDING)
	loop_ended.emit(outcome_sn, reason_sn)
	call_deferred("_finish_ending_to_idle")


func _finish_ending_to_idle() -> void:
	if _phase == Phase.ENDING:
		_set_phase(Phase.IDLE)


func _spawn_dummy(index: int, marker: Variant) -> Node3D:
	if _dummy_scene == null:
		_dummy_scene = load(DUMMY_SCENE_PATH) as PackedScene
	var d: CombatDummy = _dummy_scene.instantiate() as CombatDummy
	var role: int = CombatDummy.Role.HOSTILE_AGENT
	var eid: StringName = &"agent_01"
	if index == 0:
		role = CombatDummy.Role.HOSTILE_AGENT
		eid = &"agent_01"
	elif index == 1:
		role = CombatDummy.Role.HOSTILE_AGENT
		eid = &"agent_02"
	elif index == 2:
		role = CombatDummy.Role.PROTECTED_CAMEO
		eid = &"cameo_test_01"
	else:
		role = CombatDummy.Role.HOSTILE_AGENT
		eid = StringName("agent_%02d" % [index + 1])

	d.name = String(eid)
	d.configure(role, eid)
	if _is_valid_node3d(marker):
		d.transform = (marker as Node3D).transform

	var ag: DummyThreatAgent = d.get_agent()
	if ag != null and is_instance_valid(ag):
		ag.setup(d, _encounter, _pool)
		if not ag.is_connected("strike_executed", _on_agent_strike_executed):
			ag.connect("strike_executed", _on_agent_strike_executed)

	_spawned_dummies.append(d)
	return d


func _deactivate_all_dummies() -> void:
	for item in _spawned_dummies:
		if not _is_valid_obj(item) or not (item is CombatDummy):
			continue
		var ag: DummyThreatAgent = (item as CombatDummy).get_agent()
		if ag != null and is_instance_valid(ag):
			if ag.is_connected("strike_executed", _on_agent_strike_executed):
				ag.disconnect("strike_executed", _on_agent_strike_executed)
			ag.deactivate()


func _on_agent_strike_executed(aid: Variant, stagger_s: Variant, impulse: Variant) -> void:
	var running: bool = (
		_phase == Phase.ACTIVE
		and _is_valid_obj(_encounter)
		and bool(_encounter.call("is_running"))
		and _is_valid_node3d(_player)
	)
	if not running:
		_stats["late_strikes_dropped"] = int(_stats["late_strikes_dropped"]) + 1
		return

	var agent_id: StringName = StringName(aid) if (typeof(aid) == TYPE_STRING_NAME or typeof(aid) == TYPE_STRING) else &"dummy_agent"
	var stag_f: float = float(stagger_s) if (typeof(stagger_s) == TYPE_FLOAT or typeof(stagger_s) == TYPE_INT) else CombatTuning.f("agent.player_stagger_s")
	var imp_v: Vector3 = impulse if typeof(impulse) == TYPE_VECTOR3 else Vector3.ZERO
	var acc: bool = bool(_player.call("apply_stagger", stag_f, imp_v))
	if acc:
		_stats["player_hits"] = int(_stats["player_hits"]) + 1
	else:
		_stats["player_hits_rejected"] = int(_stats["player_hits_rejected"]) + 1
	player_hit.emit(agent_id, stag_f, acc)


func _on_debug_action_requested(action: Variant) -> void:
	var act: StringName = StringName(action) if (typeof(action) == TYPE_STRING_NAME or typeof(action) == TYPE_STRING) else &""
	match act:
		&"fight":
			request_fight()
		&"strike_ray":
			strike_ray(false)
		&"strike_melee":
			strike_melee()
		&"strike_aoe":
			strike_aoe()
		&"retreat":
			request_retreat()


func _build_player_exclude() -> Array[RID]:
	var excl: Array[RID] = []
	if _is_valid_obj(_player) and _player is CollisionObject3D:
		excl.append((_player as CollisionObject3D).get_rid())
	return excl


func _get_space() -> PhysicsDirectSpaceState3D:
	if _is_valid_node3d(_player) and (_player as Node3D).is_inside_tree():
		var w3d: World3D = (_player as Node3D).get_world_3d()
		if w3d != null:
			return w3d.direct_space_state
	if is_inside_tree() and get_viewport() != null:
		var vp_w3d: World3D = get_viewport().get_world_3d()
		if vp_w3d != null:
			return vp_w3d.direct_space_state
	return null


func _get_look_ray(max_dist: float) -> Dictionary:
	if _is_valid_obj(_camera_rig) and _camera_rig.has_method("get_look_ray"):
		var raw: Variant = _camera_rig.call("get_look_ray", max_dist)
		if typeof(raw) == TYPE_DICTIONARY:
			return raw as Dictionary
	var origin: Vector3 = (_player as Node3D).global_position + Vector3(0.0, 1.4, 0.0) if _is_valid_node3d(_player) else Vector3.ZERO
	var dir: Vector3 = _get_player_forward()
	return {"origin": origin, "direction": dir, "end": origin + dir * max_dist}


func _get_player_forward() -> Vector3:
	if _is_valid_node3d(_player):
		var fwd: Vector3 = -(_player as Node3D).global_transform.basis.z
		fwd.y = 0.0
		if fwd.length_squared() > 0.0001:
			return fwd.normalized()
	return Vector3.FORWARD


func _read_player_mode_name() -> StringName:
	if not _is_valid_obj(_player) or not _player.has_method("get_gameplay_mode"):
		return _default_mode_name
	var raw: Variant = _player.call("get_gameplay_mode")
	if typeof(raw) == TYPE_STRING_NAME or typeof(raw) == TYPE_STRING:
		var up: String = String(raw).to_upper()
		if up == "COMBAT" or up == "INDOOR_HORROR" or up == "ESCAPE":
			return StringName(up)
		return _default_mode_name
	if typeof(raw) == TYPE_INT:
		var scr: Script = _player.get_script() as Script
		if scr != null:
			var cmap: Dictionary = scr.get_script_constant_map()
			for k_v in cmap.keys():
				var cval: Variant = cmap[k_v]
				if typeof(cval) == TYPE_DICTIONARY:
					for ek_v in cval.keys():
						if typeof(cval[ek_v]) == TYPE_INT and int(cval[ek_v]) == int(raw):
							var ename: String = String(ek_v).to_upper()
							if ename == "COMBAT" or ename == "INDOOR_HORROR" or ename == "ESCAPE":
								return StringName(ename)
	return _default_mode_name

`

## 2. Game/scripts/combat/combat_debug_panel.gd

`
class_name CombatDebugPanel
extends Control

signal action_requested(action: StringName)

const BUTTON_SPECS: Array[Dictionary] = [
	{"label": "FIGHT", "action": &"fight"},
	{"label": "RAY", "action": &"strike_ray"},
	{"label": "MELEE", "action": &"strike_melee"},
	{"label": "AOE", "action": &"strike_aoe"},
	{"label": "RETREAT", "action": &"retreat"},
]

const MIN_BUTTON_PX: float = 96.0
const BUTTON_GAP_PX: float = 12.0

var _buttons: Dictionary = {}
var _row: HBoxContainer = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_buttons()
	_apply_safe_layout()
	visible = should_be_visible()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _row != null:
		_apply_safe_layout()


static func should_be_visible() -> bool:
	if OS.has_feature("editor") or OS.is_debug_build():
		return true
	var ml := Engine.get_main_loop() as SceneTree
	var bi: Node = ml.root.get_node_or_null("BuildInfo") if ml != null and ml.root != null else null
	if bi != null and is_instance_valid(bi):
		if bi.has_method("get_profile"):
			if String(bi.call("get_profile")).to_upper() == "PRIVATE_DEV":
				return true
		var prof: Variant = bi.get("profile")
		if (typeof(prof) == TYPE_STRING or typeof(prof) == TYPE_STRING_NAME) and String(prof).to_upper() == "PRIVATE_DEV":
			return true
	return false


func get_button(action: StringName) -> Button:
	if _buttons.has(action):
		var b: Variant = _buttons[action]
		if typeof(b) == TYPE_OBJECT and is_instance_valid(b) and b is Button:
			return b as Button
	return null


func trigger_action_for_test(action: StringName) -> bool:
	var btn: Button = get_button(action)
	if btn != null:
		btn.pressed.emit()
		return true
	return false


func _build_buttons() -> void:
	if _row != null and is_instance_valid(_row):
		return
	var btn_px: float = maxf(MIN_BUTTON_PX, _safe_dp_to_px(48.0))

	_row = HBoxContainer.new()
	_row.name = "DebugActionRow"
	_row.add_theme_constant_override("separation", int(BUTTON_GAP_PX))
	add_child(_row)

	for spec in BUTTON_SPECS:
		var lbl: String = String(spec["label"])
		var act: StringName = spec["action"]
		var btn := Button.new()
		btn.name = "Btn_" + lbl
		btn.text = lbl
		btn.custom_minimum_size = Vector2(btn_px, btn_px)
		btn.size = Vector2(btn_px, btn_px)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func(): _on_button_pressed(act))
		_row.add_child(btn)
		_buttons[act] = btn


func _apply_safe_layout() -> void:
	if _row == null or not is_instance_valid(_row):
		return
	var safe: Rect2 = _get_safe_rect_or_fallback()
	var btn_px: float = maxf(MIN_BUTTON_PX, _safe_dp_to_px(48.0))
	var count: int = BUTTON_SPECS.size()
	var total_w: float = btn_px * float(count) + BUTTON_GAP_PX * float(maxi(0, count - 1))
	var pad: float = maxf(12.0, _safe_dp_to_px(8.0))

	set_anchors_preset(Control.PRESET_FULL_RECT)
	_row.size = Vector2(total_w, btn_px)
	var x_pos: float = maxf(safe.position.x + pad, safe.position.x + safe.size.x - total_w - pad)
	var y_pos: float = maxf(safe.position.y + pad, safe.position.y + safe.size.y - btn_px - pad)
	_row.position = Vector2(x_pos, y_pos)


func _on_button_pressed(action: StringName) -> void:
	action_requested.emit(action)


func _get_safe_rect_or_fallback() -> Rect2:
	var rect: Rect2 = SafeAreaLayout.get_safe_rect()
	if rect.size.x > 1.0 and rect.size.y > 1.0:
		return rect
	var vp_rect: Rect2 = get_viewport_rect()
	if vp_rect.size.x > 1.0 and vp_rect.size.y > 1.0:
		return vp_rect
	return Rect2(Vector2.ZERO, Vector2(1280.0, 720.0))


func _safe_dp_to_px(dp: float) -> float:
	var px: float = SafeAreaLayout.dp_to_px(dp)
	if px <= 0.0:
		return dp * 2.0
	return px

`

## 3. Game/scripts/combat_loop_host.gd and Game/scenes/combat_loop_test.tscn

## Game/scripts/combat_loop_host.gd

`
class_name CombatLoopHost
extends Node

var _gate: Variant = null
var _transition: Variant = null
var _encounter: Variant = null
var _filter: SafetyTargetFilter = null
var _pool: AttackTokenPool = null

var _player: Node3D = null
var _camera_rig: Node3D = null
var _arena_world: Node3D = null
var _router: CombatRouter = null
var _debug_panel: CombatDebugPanel = null
var _return_marker: Marker3D = null
var _initialized: bool = false


func _ready() -> void:
	_setup_host()


func _exit_tree() -> void:
	if _router != null and is_instance_valid(_router):
		_router.unbind()


func _maybe_add_child(obj: Variant, node_name: String) -> void:
	if typeof(obj) == TYPE_OBJECT and is_instance_valid(obj) and obj is Node:
		var n: Node = obj as Node
		n.name = node_name
		add_child(n)


func _setup_host() -> void:
	if _initialized:
		return
	_initialized = true

	var scene_root: Node = get_parent()
	if scene_root == null:
		return

	_player = scene_root.get_node_or_null("Player") as Node3D
	_camera_rig = scene_root.get_node_or_null("CameraRig") as Node3D
	_arena_world = scene_root.get_node_or_null("ArenaWorld") as Node3D
	_router = scene_root.get_node_or_null("CombatRouter") as CombatRouter
	_debug_panel = scene_root.get_node_or_null("DebugLayer/CombatDebugPanel") as CombatDebugPanel
	_return_marker = scene_root.get_node_or_null("ReturnMarker") as Marker3D

	var player_spawn: Marker3D = scene_root.get_node_or_null("PlayerSpawn") as Marker3D
	if _player != null and player_spawn != null:
		if _player.has_method("teleport"):
			_player.call("teleport", player_spawn.global_position, player_spawn.rotation.y)
		else:
			_player.global_position = player_spawn.global_position

	_wire_camera_to_player()

	_filter = SafetyTargetFilter.new()
	_maybe_add_child(_filter, "SafetyTargetFilter")
	_filter.setup(get_tree())

	var max_active: int = CombatTuning.i_global("combat_foundation.max_active_attackers", 1)
	var ttl_s: float = CombatTuning.f_global("combat_foundation.attack_token_ttl_s", 2.0)
	_pool = AttackTokenPool.new()
	_maybe_add_child(_pool, "AttackTokenPool")
	_pool.setup(max_active, ttl_s)

	_gate = FightGate.new()
	_maybe_add_child(_gate, "FightGate")

	_transition = ArenaTransition.new()
	_maybe_add_child(_transition, "ArenaTransition")
	if _transition.has_method("bind"):
		_transition.call("bind", _arena_world, _player, null, null, _gate)

	_encounter = EncounterController.new()
	_maybe_add_child(_encounter, "EncounterController")

	if _router != null:
		_router.set_arena_parent_ok(_arena_world != null)
		_router.set_snapshot_provider(Callable(self, "_build_return_snapshot"))
		_router.bind({
			"player": _player,
			"camera_rig": _camera_rig,
			"gate": _gate,
			"transition": _transition,
			"encounter": _encounter,
			"filter": _filter,
			"pool": _pool,
		})
		if _debug_panel != null:
			_router.bind_debug_ui(_debug_panel)


func _wire_camera_to_player() -> void:
	if _camera_rig == null or _player == null:
		return
	if _camera_rig.has_method("set_target"):
		_camera_rig.call("set_target", _player)
	elif _camera_rig.has_method("bind"):
		_camera_rig.call("bind", _player)
	elif _camera_rig.has_method("setup"):
		_camera_rig.call("setup", _player)


func _build_return_snapshot() -> Dictionary:
	var pos: Vector3 = Vector3.ZERO
	var yaw: float = 0.0
	if _return_marker != null and is_instance_valid(_return_marker):
		pos = _return_marker.global_position
		yaw = _return_marker.rotation.y
	elif _player != null and is_instance_valid(_player):
		pos = _player.global_position
		yaw = _player.rotation.y
	return {
		"position": pos,
		"yaw": yaw,
	}


func get_router() -> CombatRouter:
	return _router


func get_debug_panel() -> CombatDebugPanel:
	return _debug_panel


func get_player() -> Node3D:
	return _player


func get_camera_rig() -> Node3D:
	return _camera_rig


func get_arena_world() -> Node3D:
	return _arena_world


func get_fight_gate() -> Variant:
	return _gate


func get_arena_transition() -> Variant:
	return _transition


func get_encounter_controller() -> Variant:
	return _encounter


func get_safety_filter() -> SafetyTargetFilter:
	return _filter


func get_token_pool() -> AttackTokenPool:
	return _pool

`

## Game/scenes/combat_loop_test.tscn

`
[gd_scene load_steps=8 format=3]

[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="1_player"]
[ext_resource type="Script" path="res://scripts/camera_rig.gd" id="2_camera_rig"]
[ext_resource type="Script" path="res://scripts/combat/combat_router.gd" id="3_combat_router"]
[ext_resource type="Script" path="res://scripts/combat_loop_host.gd" id="4_combat_loop_host"]
[ext_resource type="Script" path="res://scripts/combat/combat_debug_panel.gd" id="5_combat_debug_panel"]

[sub_resource type="BoxShape3D" id="BoxShape3D_floor"]
size = Vector3(30, 1, 30)

[sub_resource type="BoxMesh" id="BoxMesh_floor"]
size = Vector3(30, 1, 30)

[node name="CombatLoopTest" type="Node3D"]

[node name="Floor" type="StaticBody3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -0.5, 0)
collision_layer = 1
collision_mask = 0

[node name="CollisionShape3D" type="CollisionShape3D" parent="Floor"]
shape = SubResource("BoxShape3D_floor")

[node name="FloorMesh" type="MeshInstance3D" parent="Floor"]
cast_shadow = 0
mesh = SubResource("BoxMesh_floor")

[node name="DirectionalLight3D" type="DirectionalLight3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 0.707107, 0.707107, 0, -0.707107, 0.707107, 0, 10, 0)
shadow_enabled = false

[node name="Player" parent="." instance=ExtResource("1_player")]

[node name="CameraRig" type="Node3D" parent="."]
script = ExtResource("2_camera_rig")

[node name="ArenaWorld" type="Node3D" parent="."]

[node name="CombatRouter" type="Node" parent="."]
script = ExtResource("3_combat_router")

[node name="CombatLoopHost" type="Node" parent="."]
script = ExtResource("4_combat_loop_host")

[node name="DebugLayer" type="CanvasLayer" parent="."]

[node name="CombatDebugPanel" type="Control" parent="DebugLayer"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("5_combat_debug_panel")

[node name="PlayerSpawn" type="Marker3D" parent="."]

[node name="SpawnPoint_01" type="Marker3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -3, 0, -6)

[node name="SpawnPoint_02" type="Marker3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 3, 0, -6)

[node name="SpawnPoint_03" type="Marker3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, -8)

[node name="ReturnMarker" type="Marker3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 2)

`

## 4. Additive D3 Additions to Game/tests/test_combat_loop.gd (S8.5, S8.6, S8.7 + _run_d3_tests())

`
# ---------------------------------------------------------------------------
# Batch D3 Spies & Test Runner (S8.5 + S8.6 + S8.7)
# ---------------------------------------------------------------------------

const LOOP_SCENE_PATH := "res://scenes/combat_loop_test.tscn"
const PLAYER_SCENE_PATH := "res://scenes/player.tscn"


class SpyPlayerBody extends CharacterBody3D:
	var mode_name: StringName = &"ESCAPE"
	var staggered: bool = false
	var vaulting: bool = false
	var stagger_calls: int = 0
	var last_stagger_s: float = 0.0
	var last_impulse: Vector3 = Vector3.ZERO
	var accept_stagger: bool = true

	func _init() -> void:
		collision_layer = 2
		collision_mask = 1
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.6, 1.8, 0.6)
		col.shape = box
		col.position = Vector3(0.0, 0.9, 0.0)
		add_child(col)

	func apply_stagger(duration: float = -1.0, impulse: Vector3 = Vector3.ZERO) -> bool:
		stagger_calls += 1
		last_stagger_s = duration
		last_impulse = impulse
		if accept_stagger:
			staggered = true
			return true
		return false

	func get_gameplay_mode() -> StringName:
		return mode_name

	func get_locomotion_state() -> StringName:
		return &"IDLE"

	func is_staggered() -> bool:
		return staggered

	func is_vaulting() -> bool:
		return vaulting

	func teleport(pos: Vector3, yaw: float = 0.0) -> void:
		global_position = pos
		rotation.y = yaw


class SpyCameraRig extends Node3D:
	var ray_origin: Vector3 = Vector3(0.0, 0.9, 2.0)
	var ray_direction: Vector3 = Vector3(0.0, 0.0, -1.0)

	func get_look_ray(max_distance: float = 50.0) -> Dictionary:
		var dir: Vector3 = ray_direction.normalized() if ray_direction.length_squared() > 0.0001 else Vector3.FORWARD
		return {
			"origin": ray_origin,
			"direction": dir,
			"end": ray_origin + dir * max_distance,
		}


class SpyFightGate extends RefCounted:
	signal fight_requested(arena_id: StringName)
	signal fight_rejected(reasons: PackedStringArray)

	var accept_request: bool = true
	var request_calls: int = 0
	var notify_calls: int = 0
	var last_outcome: StringName = &""
	var event_log: Array[String] = []

	func evaluate(_e: Variant, _now_s: float = -1.0) -> PackedStringArray:
		return PackedStringArray() if accept_request else PackedStringArray(["SPY_REJECTED"])

	func request_fight(e: Variant, now_s: float = -1.0) -> bool:
		request_calls += 1
		var reasons: PackedStringArray = evaluate(e, now_s)
		if not reasons.is_empty():
			fight_rejected.emit(reasons)
			return false
		fight_requested.emit(&"spy_arena")
		return true

	func notify_returned(outcome: StringName, _now_s: float = -1.0) -> void:
		notify_calls += 1
		last_outcome = outcome
		event_log.append("notify:" + String(outcome))


class SpyArenaTransition extends RefCounted:
	signal entered_arena(arena_id: StringName)
	signal returned_to_run(outcome: StringName)

	var _fight_gate: Variant = null
	var active_arena: Node3D = null
	var enter_returns: bool = true
	var emit_entered_sync: bool = true
	var return_returns: bool = true
	var enter_calls: int = 0
	var return_calls: int = 0
	var event_log: Array[String] = []

	func bind_spy(gate: Variant, arena: Node3D, shared_log: Array[String]) -> void:
		_fight_gate = gate
		active_arena = arena
		event_log = shared_log

	func enter(_snapshot_override: Dictionary = {}) -> bool:
		enter_calls += 1
		event_log.append("enter")
		if not enter_returns:
			return false
		if emit_entered_sync:
			entered_arena.emit(&"spy_arena")
		return true

	func return_to_run(outcome: StringName = &"ABORT", now_s: float = -1.0) -> bool:
		return_calls += 1
		event_log.append("return:" + String(outcome))
		if not return_returns:
			return false
		if typeof(_fight_gate) == TYPE_OBJECT and is_instance_valid(_fight_gate) and _fight_gate.has_method("notify_returned"):
			_fight_gate.call("notify_returned", outcome, now_s)
		returned_to_run.emit(outcome)
		return true

	func get_active_arena() -> Node3D:
		return active_arena


class SpyEncounterController extends RefCounted:
	signal ended(outcome: StringName)
	signal target_defeated(eid: StringName, remaining: int)

	var _factory: Callable = Callable()
	var _pool: Variant = null
	var _transition: Variant = null
	var _running: bool = false
	var begin_returns: bool = true
	var spawned: Array[Node3D] = []

	func configure(spawn_factory: Callable, _filter: Variant, pool: Variant) -> void:
		_factory = spawn_factory
		_pool = pool

	func attach(_gate: Variant, transition: Variant) -> void:
		_transition = transition

	func begin(arena_root: Node3D) -> bool:
		if not begin_returns or arena_root == null or not is_instance_valid(arena_root):
			return false
		spawned.clear()
		var markers: Array[Marker3D] = []
		for ch in arena_root.get_children():
			if ch is Marker3D and String(ch.name).begins_with("SpawnPoint_"):
				markers.append(ch as Marker3D)
		if markers.is_empty():
			return false
		for idx in range(markers.size()):
			var d: Node3D = _factory.call(idx, markers[idx]) as Node3D
			if d != null:
				arena_root.add_child(d)
				spawned.append(d)
		_running = true
		return true

	func request_attack_token(attacker: Variant) -> bool:
		if typeof(_pool) == TYPE_OBJECT and is_instance_valid(_pool):
			return bool(_pool.call("request_token", attacker))
		return false

	func release_attack_token(attacker: Variant) -> void:
		if typeof(_pool) == TYPE_OBJECT and is_instance_valid(_pool):
			_pool.call("release_token", attacker, &"RELEASED")

	func request_retreat() -> bool:
		return _finish(&"RETREAT")

	func abort(_reason: StringName = &"ABORT") -> bool:
		return _finish(&"ABORT")

	func finish_won() -> bool:
		return _finish(&"WON")

	func _finish(outcome: StringName) -> bool:
		if not _running:
			return false
		_running = false
		if typeof(_pool) == TYPE_OBJECT and is_instance_valid(_pool):
			_pool.call("clear")
		if typeof(_transition) == TYPE_OBJECT and is_instance_valid(_transition):
			_transition.call("return_to_run", outcome)
		ended.emit(outcome)
		return true

	func is_running() -> bool:
		return _running


func _run_d3_tests() -> void:
	# S8.5: CombatRouter contracts, cooldown, player RID exclusion, reticle, watchdog, freed player, late strike, debug panel.
	_test_s8_5_incomplete_bind_fails_cleanly()
	await _test_s8_5_strike_guards_cooldown_rid_and_reticle()
	await _test_s8_5_busy_fight_gate_reject_watchdog_freed_late_and_debug_panel()

	# S8.6: Real round-trips (WON, RETREAT, ABORT), Spy edge cases, leak/memory/scene budgets.
	await _test_s8_6_real_round_trip_won_retreat_abort()
	await _test_s8_6_spy_lifecycle_and_audit_fix_2()
	await _test_s8_6_scene_budget_and_20_cycle_memory_leaks()

	# S8.7: D3 static scans, frozen baseline immutability, zero binary media, git ancestry.
	_test_s8_7_d3_static_scans_and_repo_guards()


func _make_arena_with_markers(container: Node, marker_count: int = 3) -> Node3D:
	var arena := Node3D.new()
	arena.name = "SpyArena"
	container.add_child(arena)
	var positions: Array[Vector3] = [
		Vector3(0.0, 0.0, -3.0),
		Vector3(2.0, 0.0, -3.0),
		Vector3(-2.0, 0.0, -4.0),
	]
	for i in range(marker_count):
		var m := Marker3D.new()
		m.name = "SpawnPoint_%02d" % [i + 1]
		m.position = positions[i] if i < positions.size() else Vector3(float(i), 0.0, -5.0)
		arena.add_child(m)
	return arena


# ---------------------------------------------------------------------------
# S8.5: CombatRouter Contracts & Safety Guards
# ---------------------------------------------------------------------------

func _test_s8_5_incomplete_bind_fails_cleanly() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var router := CombatRouter.new()
	c.add_child(router)

	var reported := [PackedStringArray()]
	router.bind_failed.connect(func(m: PackedStringArray): reported[0] = m)

	var bad_gate := Node.new()
	c.add_child(bad_gate)
	var ok_empty: bool = router.bind({"gate": bad_gate})
	var missing: PackedStringArray = reported[0]
	var has_player_missing: bool = missing.has("player.missing")
	var has_gate_method: bool = missing.has("gate.request_fight")
	var has_gate_signal: bool = missing.has("gate.fight_requested")
	var no_conns: bool = bad_gate.get_incoming_connections().is_empty()

	_check(
		"S8.5.1_incomplete_bind_emits_exact_missing_members_zero_connections",
		not ok_empty and has_player_missing and has_gate_method and has_gate_signal and no_conns,
		"ok=%s missing=%s" % [str(ok_empty), str(missing)]
	)
	_safe_free(c)


func _test_s8_5_strike_guards_cooldown_rid_and_reticle() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var router := CombatRouter.new()
	c.add_child(router)

	# 1. Unbound test_strike -> NO_FILTER.
	var o_unbound := router.test_strike(SafetyTypes.Vec.RAY)
	var ok_unbound: bool = (o_unbound != null and not o_unbound.accepted and o_unbound.reason == &"NO_FILTER")

	# Bind spy stack.
	var player := SpyPlayerBody.new()
	c.add_child(player)
	var cam := SpyCameraRig.new()
	c.add_child(cam)
	var flt := _make_filter(c)
	var pool := _make_pool(c, 1, 2.0)
	var gate := SpyFightGate.new()
	var arena := _make_arena_with_markers(c, 3)
	var trans := SpyArenaTransition.new()
	var shared_log: Array[String] = []
	trans.bind_spy(gate, arena, shared_log)
	var enc := SpyEncounterController.new()

	var bound_ok: bool = router.bind({
		"player": player,
		"camera_rig": cam,
		"gate": gate,
		"transition": trans,
		"encounter": enc,
		"filter": flt,
		"pool": pool,
	})

	# 2. Bound but IDLE (non-ACTIVE) -> null.
	var o_idle := router.test_strike(SafetyTypes.Vec.RAY)
	var ok_idle: bool = (o_idle == null)

	# Enter ACTIVE.
	var started: bool = router.request_fight()
	await _sync_physics()

	# 3. Camera ray pointing FROM behind player (+Z=2.0) THROUGH player (0,0,0) toward hostile at (0,0,-3.0):
	#    Must exclude player.get_rid() and hit hostile without self-hit!
	cam.ray_origin = Vector3(0.0, 0.9, 2.0)
	cam.ray_direction = Vector3(0.0, 0.0, -1.0)
	router.step_active(DT)
	var o_ray := router.strike_ray(false)
	var ok_ray_hit: bool = (
		o_ray != null
		and o_ray.accepted
		and o_ray.entries.size() == 1
		and o_ray.entries[0].entity_id == &"agent_01"
	)

	# 4. Same-tick second strike -> COOLDOWN.
	var o_same_tick := router.strike_ray(false)
	var ok_same_tick: bool = (o_same_tick != null and not o_same_tick.accepted and o_same_tick.reason == &"COOLDOWN")

	# 5. Strike within cooldown_s (after 1 tick < 0.25s) -> COOLDOWN.
	router.step_active(DT)
	var o_mid_cd := router.strike_ray(false)
	var ok_mid_cd: bool = (o_mid_cd != null and not o_mid_cd.accepted and o_mid_cd.reason == &"COOLDOWN")

	# 6. Expire cooldown (16 ticks = 0.266s > 0.25s), aim at PROTECTED_CAMEO at (-2, 0, -4) -> reticle lowered -> SUPPRESSED.
	cam.ray_origin = Vector3(-2.0, 0.6, 0.0)
	cam.ray_direction = Vector3(0.0, 0.0, -1.0)
	for _t in range(16):
		router.step_active(DT)
	var reticle_lowered_ok: bool = not router.is_reticle_fire_allowed()
	var o_sup := router.strike_ray(false)
	var ok_sup: bool = (o_sup != null and not o_sup.accepted and o_sup.reason == &"SUPPRESSED")

	_check(
		"S8.5.2_strike_guards_cooldown_player_rid_and_reticle",
		ok_unbound and bound_ok and ok_idle and started and ok_ray_hit and ok_same_tick and ok_mid_cd and reticle_lowered_ok and ok_sup,
		"unb=%s bnd=%s idl=%s st=%s hit=%s same=%s mid=%s low=%s sup=%s" % [
			str(ok_unbound), str(bound_ok), str(ok_idle), str(started),
			str(ok_ray_hit), str(ok_same_tick), str(ok_mid_cd), str(reticle_lowered_ok), str(ok_sup)
		]
	)

	router.abort(&"CLEANUP")
	await process_frame
	router.unbind()
	_safe_free(flt)
	_safe_free(pool)
	_safe_free(c)


func _test_s8_5_busy_fight_gate_reject_watchdog_freed_late_and_debug_panel() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var router := CombatRouter.new()
	c.add_child(router)
	var player := SpyPlayerBody.new()
	c.add_child(player)
	var cam := SpyCameraRig.new()
	c.add_child(cam)
	var flt := _make_filter(c)
	var pool := _make_pool(c, 1, 2.0)
	var gate := SpyFightGate.new()
	var arena := _make_arena_with_markers(c, 3)
	var trans := SpyArenaTransition.new()
	var shared_log: Array[String] = []
	trans.bind_spy(gate, arena, shared_log)
	var enc := SpyEncounterController.new()

	router.bind({
		"player": player,
		"camera_rig": cam,
		"gate": gate,
		"transition": trans,
		"encounter": enc,
		"filter": flt,
		"pool": pool,
	})

	# 1. Gate rejection relayed & router stays IDLE.
	var rej_relayed := [PackedStringArray()]
	router.fight_rejected.connect(func(r: PackedStringArray): rej_relayed[0] = r)
	gate.accept_request = false
	var rf_rej: bool = router.request_fight()
	var ok_gate_rej: bool = (not rf_rej and router.get_phase() == CombatRouter.Phase.IDLE and not rej_relayed[0].is_empty())

	# 2. request_fight while busy -> false with 0 extra gate calls.
	gate.accept_request = true
	var calls_before: int = gate.request_calls
	var started: bool = router.request_fight()
	var calls_after_start: int = gate.request_calls
	var busy_res: bool = router.request_fight()
	var ok_busy: bool = (started and not busy_res and gate.request_calls == calls_after_start and calls_after_start == calls_before + 1)

	# 3. Watchdog timeout -> single ended(&"ABORT") + loop_ended(&"ABORT", &"TIMEOUT").
	var ended_outcomes: Array[StringName] = []
	var loop_reasons: Array[StringName] = []
	enc.ended.connect(func(o: StringName): ended_outcomes.append(o))
	router.loop_ended.connect(func(_o: StringName, r: StringName): loop_reasons.append(r))
	var timeout_s: float = CombatTuning.f("encounter_timeout_s")
	router.step_active(timeout_s + 0.05)
	var ok_watchdog: bool = (
		ended_outcomes.size() == 1 and ended_outcomes[0] == &"ABORT"
		and loop_reasons.size() == 1 and loop_reasons[0] == &"TIMEOUT"
	)

	# 4. Late agent strike while ENDING/IDLE -> dropped & counted, zero player stagger calls.
	var stagger_before: int = player.stagger_calls
	router.call("_on_agent_strike_executed", &"agent_01", 0.5, Vector3.FORWARD)
	var ok_late: bool = (
		player.stagger_calls == stagger_before
		and int(router.get_stats()["late_strikes_dropped"]) == 1
	)
	await process_frame

	# 5. Freed player while ACTIVE -> single abort(&"PLAYER_LOST"), 0 errors.
	ended_outcomes.clear()
	loop_reasons.clear()
	var arena2 := _make_arena_with_markers(c, 3)
	trans.active_arena = arena2
	router.request_fight()
	c.remove_child(player)
	player.free()
	router.step_active(DT)
	var ok_freed_player: bool = (
		ended_outcomes.size() == 1 and ended_outcomes[0] == &"ABORT"
		and loop_reasons.size() == 1 and loop_reasons[0] == &"PLAYER_LOST"
	)
	await process_frame

	# 6. Debug panel buttons >= 96x96 px and emit matching actions wired to router.
	var panel := CombatDebugPanel.new()
	c.add_child(panel)
	await process_frame
	var panel_actions: Array[StringName] = []
	panel.action_requested.connect(func(act: StringName): panel_actions.append(act))
	var expected_acts: Array[StringName] = [&"fight", &"strike_ray", &"strike_melee", &"strike_aoe", &"retreat"]
	var btn_sizes_ok: bool = true
	for act in expected_acts:
		var b: Button = panel.get_button(act)
		if b == null or b.custom_minimum_size.x < 96.0 or b.custom_minimum_size.y < 96.0:
			btn_sizes_ok = false
		panel.trigger_action_for_test(act)
	var ok_panel_bind: bool = router.bind_debug_ui(panel)
	var ok_panel: bool = (btn_sizes_ok and panel_actions == expected_acts and ok_panel_bind)

	_check(
		"S8.5.3_gate_reject_busy_watchdog_late_freed_and_debug_panel",
		ok_gate_rej and ok_busy and ok_watchdog and ok_late and ok_freed_player and ok_panel,
		"rej=%s busy=%s wd=%s late=%s freed=%s panel=%s" % [
			str(ok_gate_rej), str(ok_busy), str(ok_watchdog), str(ok_late), str(ok_freed_player), str(ok_panel)
		]
	)

	router.unbind()
	_safe_free(flt)
	_safe_free(pool)
	_safe_free(c)


# ---------------------------------------------------------------------------
# S8.6: Real Round-Trips, Spies, Audit Fix #2, Leaks & Budgets
# ---------------------------------------------------------------------------

func _build_real_stack(container: Node) -> Dictionary:
	var player_scene: PackedScene = load(PLAYER_SCENE_PATH) as PackedScene
	var player: Node3D = player_scene.instantiate() as Node3D
	container.add_child(player)

	var cam := SpyCameraRig.new()
	container.add_child(cam)

	var arena_world := Node3D.new()
	arena_world.name = "ArenaWorld"
	container.add_child(arena_world)

	var gate := FightGate.new()
	var trans := ArenaTransition.new()
	var enc := EncounterController.new()
	var flt := _make_filter(container)
	var pool := _make_pool(container, 1, 2.0)

	if gate is Node:
		container.add_child(gate)
	if trans is Node:
		container.add_child(trans)
	if enc is Node:
		container.add_child(enc)

	trans.bind(arena_world, player, null, null, gate)

	var router := CombatRouter.new()
	container.add_child(router)
	router.set_snapshot_provider(func() -> Dictionary: return {"position": Vector3(0.0, 0.0, 2.0), "yaw": 0.0})
	router.bind({
		"player": player,
		"camera_rig": cam,
		"gate": gate,
		"transition": trans,
		"encounter": enc,
		"filter": flt,
		"pool": pool,
	})
	return {
		"player": player,
		"cam": cam,
		"arena_world": arena_world,
		"gate": gate,
		"trans": trans,
		"enc": enc,
		"flt": flt,
		"pool": pool,
		"router": router,
	}


func _test_s8_6_real_round_trip_won_retreat_abort() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var s: Dictionary = _build_real_stack(c)
	var router: CombatRouter = s["router"]
	var player: Node3D = s["player"]
	var trans: Variant = s["trans"]
	var enc: Variant = s["enc"]
	var gate: Variant = s["gate"]

	var enc_outcomes: Array[StringName] = []
	enc.ended.connect(func(o: StringName): enc_outcomes.append(o))

	# --- A: WON (real FightGate + ArenaTransition + EncounterController) ---
	var started_a: bool = router.request_fight()
	await _sync_physics()
	var cands_a: Array[Node3D] = router.get_candidates()
	var cameo_a: CombatDummy = null
	var hostiles_a: Array[CombatDummy] = []
	for node in cands_a:
		if node is CombatDummy:
			var cd := node as CombatDummy
			if cd.get_role() == CombatDummy.Role.PROTECTED_CAMEO:
				cameo_a = cd
			elif cd.get_role() == CombatDummy.Role.HOSTILE_AGENT:
				hostiles_a.append(cd)

	var cameo_hp_before_win: float = cameo_a.get_combat_target().hp if cameo_a != null else -1.0
	for h in hostiles_a:
		for _hit in range(6):
			if router.get_phase() != CombatRouter.Phase.ACTIVE or not is_instance_valid(h) or not h.get_combat_target().is_alive():
				break
			var strike_pos: Vector3 = h.global_position + Vector3(0.0, 0.0, 1.2)
			player.call("teleport", strike_pos, 0.0)
			for _t in range(16):
				router.step_active(DT)
			router.strike_melee()
			if is_instance_valid(cameo_a) and cameo_a.get_combat_target() != null:
				cameo_hp_before_win = cameo_a.get_combat_target().hp

	await process_frame
	await process_frame

	var arena_freed_a: bool = (trans.get_active_arena() == null)
	var immediate_rej_a: bool = not router.request_fight()
	var future_now_s: float = float(Time.get_ticks_msec()) / 1000.0 + 3600.0
	var after_cd_ok: bool = router.request_fight(future_now_s)
	var ok_a: bool = (
		started_a
		and hostiles_a.size() == 2
		and cameo_a != null
		and absf(cameo_hp_before_win - 100.0) < 0.001
		and enc_outcomes.size() == 1 and enc_outcomes[0] == &"WON"
		and arena_freed_a
		and immediate_rej_a
		and after_cd_ok
	)
	_check(
		"S8.6.1_real_won_round_trip_and_gate_cooldown",
		ok_a,
		"st=%s h=%d cameo=%.1f out=%s free=%s cd_rej=%s cd_ok=%s" % [
			str(started_a), hostiles_a.size(), cameo_hp_before_win, str(enc_outcomes),
			str(arena_freed_a), str(immediate_rej_a), str(after_cd_ok)
		]
	)

	# --- B: RETREAT (real — already entered ACTIVE via after_cd_ok above!) ---
	enc_outcomes.clear()
	await _sync_physics()
	var hostiles_b: Array[CombatDummy] = []
	for node in router.get_candidates():
		if node is CombatDummy and (node as CombatDummy).get_role() == CombatDummy.Role.HOSTILE_AGENT:
			hostiles_b.append(node as CombatDummy)

	var hit_accepted := [0]
	var strikes_per_visit_ok := [true]
	var strikes_in_cur_visit := [0]
	router.player_hit.connect(func(_aid: StringName, _s: float, acc: bool):
		if acc:
			hit_accepted[0] += 1
	)
	if not hostiles_b.is_empty():
		var h0: CombatDummy = hostiles_b[0]
		var ag0: DummyThreatAgent = h0.get_agent()
		ag0.state_changed.connect(func(_o: int, n: int):
			if n == DummyThreatAgent.State.STRIKE:
				strikes_in_cur_visit[0] = 0
		)
		ag0.strike_executed.connect(func(_id: StringName, _st: float, _imp: Vector3):
			strikes_in_cur_visit[0] += 1
			if strikes_in_cur_visit[0] > 1:
				strikes_per_visit_ok[0] = false
		)
		# Place passive player within strike_range_m of hostile 0.
		player.call("teleport", h0.global_position + Vector3(0.0, 0.0, 1.4), 0.0)
		for _t in range(100):
			router.step_active(DT)
			ag0.step(DT)
			if hit_accepted[0] >= 1:
				break

	var retreated: bool = router.request_retreat()
	await process_frame
	await process_frame
	var ok_b: bool = (
		hit_accepted[0] >= 1
		and strikes_per_visit_ok[0]
		and retreated
		and enc_outcomes.size() == 1 and enc_outcomes[0] == &"RETREAT"
		and router.get_phase() == CombatRouter.Phase.IDLE
	)
	_check(
		"S8.6.2_real_retreat_after_player_stagger",
		ok_b,
		"hits=%d no_dup=%s ret=%s out=%s phase=%d" % [
			hit_accepted[0], str(strikes_per_visit_ok[0]), str(retreated), str(enc_outcomes), router.get_phase()
		]
	)

	# --- C: ABORT at tick 5 (real) ---
	enc_outcomes.clear()
	var started_c: bool = router.request_fight(future_now_s + 3600.0)
	await _sync_physics()
	for _t in range(5):
		router.step_active(DT)
	var aborted_c: bool = router.abort(&"TEST")
	var ret_noop: bool = not router.request_retreat()
	var abt_noop: bool = not router.abort(&"AGAIN")
	await process_frame
	await process_frame
	var ok_c: bool = (
		started_c
		and aborted_c
		and ret_noop
		and abt_noop
		and enc_outcomes.size() == 1 and enc_outcomes[0] == &"ABORT"
		and router.get_phase() == CombatRouter.Phase.IDLE
	)
	_check(
		"S8.6.3_real_abort_at_tick5_and_idempotent_noops",
		ok_c,
		"st=%s abt=%s rno=%s ano=%s out=%s" % [str(started_c), str(aborted_c), str(ret_noop), str(abt_noop), str(enc_outcomes)]
	)

	router.unbind()
	_safe_free(s["flt"])
	_safe_free(s["pool"])
	_safe_free(gate)
	_safe_free(trans)
	_safe_free(enc)
	_safe_free(c)


func _run_spy_case(container: Node, case_name: String) -> bool:
	var router := CombatRouter.new()
	container.add_child(router)
	var player := SpyPlayerBody.new()
	container.add_child(player)
	var cam := SpyCameraRig.new()
	container.add_child(cam)
	var flt := _make_filter(container)
	var pool := _make_pool(container, 1, 2.0)

	var shared_log: Array[String] = []
	var gate := SpyFightGate.new()
	gate.event_log = shared_log
	var other_gate := SpyFightGate.new()
	var trans := SpyArenaTransition.new()

	var use_real_enc: bool = (case_name == "BEGIN_MISSING_MARKERS")
	var arena: Node3D = _make_arena_with_markers(container, 0 if use_real_enc else 3)
	trans.bind_spy(other_gate if case_name == "DIFF_GATE_RET_TRUE" else gate, arena, shared_log)

	if case_name == "SAME_GATE_RET_FALSE":
		trans.return_returns = false
	elif case_name == "TRANSITION_TIMEOUT":
		trans.emit_entered_sync = false

	var enc: Variant = EncounterController.new() if use_real_enc else SpyEncounterController.new()
	if enc is Node:
		container.add_child(enc)
	if not use_real_enc and (case_name == "SAME_GATE_RET_FALSE" or case_name == "DIFF_GATE_RET_TRUE"):
		(enc as SpyEncounterController).begin_returns = false

	router.bind({
		"player": player,
		"camera_rig": cam,
		"gate": gate,
		"transition": trans,
		"encounter": enc,
		"filter": flt,
		"pool": pool,
	})

	router.request_fight()
	match case_name:
		"WON":
			(enc as SpyEncounterController).finish_won()
		"RETREAT":
			router.request_retreat()
		"ABORT":
			router.abort(&"SPY_ABORT")
		"TRANSITION_TIMEOUT":
			router.step_active(CombatTuning.f("transition_timeout_s") + 0.05)

	await process_frame

	var ok: bool = false
	match case_name:
		"WON":
			ok = (trans.return_calls == 1 and gate.notify_calls == 1 and shared_log == ["enter", "return:WON", "notify:WON"])
		"RETREAT":
			ok = (trans.return_calls == 1 and gate.notify_calls == 1 and shared_log == ["enter", "return:RETREAT", "notify:RETREAT"])
		"ABORT":
			ok = (trans.return_calls == 1 and gate.notify_calls == 1 and shared_log == ["enter", "return:ABORT", "notify:ABORT"])
		"BEGIN_MISSING_MARKERS":
			ok = (trans.return_calls == 1 and gate.notify_calls == 1 and shared_log == ["enter", "return:ABORT", "notify:ABORT"])
		"SAME_GATE_RET_FALSE":
			ok = (trans.return_calls == 1 and gate.notify_calls == 1)
		"DIFF_GATE_RET_TRUE":
			ok = (trans.return_calls == 1 and gate.notify_calls == 1 and other_gate.notify_calls == 1)
		"TRANSITION_TIMEOUT":
			ok = (trans.return_calls == 1 and gate.notify_calls == 1 and shared_log == ["enter", "return:ABORT", "notify:ABORT"])

	router.unbind()
	_safe_free(enc)
	_safe_free(flt)
	_safe_free(pool)
	_safe_free(arena)
	_safe_free(cam)
	_safe_free(player)
	_safe_free(router)
	return ok


func _test_s8_6_spy_lifecycle_and_audit_fix_2() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var cases: Array[String] = [
		"WON",
		"RETREAT",
		"ABORT",
		"BEGIN_MISSING_MARKERS",
		"SAME_GATE_RET_FALSE",
		"DIFF_GATE_RET_TRUE",
		"TRANSITION_TIMEOUT",
	]
	var failures: Array[String] = []
	for cname in cases:
		var passed_case: bool = await _run_spy_case(c, cname)
		if not passed_case:
			failures.append(cname)
	_check("S8.6.4_spy_order_and_audit_fix_2_all_7_cases", failures.is_empty(), ", ".join(failures))
	_safe_free(c)


func _count_subtree_nodes(n: Node) -> int:
	var cnt: int = 1
	for ch in n.get_children():
		cnt += _count_subtree_nodes(ch)
	return cnt


func _collect_scene_budgets(n: Node, out: Dictionary) -> void:
	if n is MeshInstance3D:
		out["meshes"] = int(out["meshes"]) + 1
	if n is Light3D and (n as Light3D).shadow_enabled:
		out["shadow_lights"] = int(out["shadow_lights"]) + 1
	if n is CollisionShape3D:
		var sh: Shape3D = (n as CollisionShape3D).shape
		var min_dim: float = CombatTuning.f("dummy.min_collider_dim_m")
		if sh is BoxShape3D:
			var sz: Vector3 = (sh as BoxShape3D).size
			if sz.x < min_dim - 0.001 or sz.y < min_dim - 0.001 or sz.z < min_dim - 0.001:
				out["small_colliders"] = int(out["small_colliders"]) + 1
		elif sh is CapsuleShape3D:
			var cap := sh as CapsuleShape3D
			if cap.radius * 2.0 < min_dim - 0.001 or cap.height < min_dim - 0.001:
				out["small_colliders"] = int(out["small_colliders"]) + 1
	for ch in n.get_children():
		_collect_scene_budgets(ch, out)


func _test_s8_6_scene_budget_and_20_cycle_memory_leaks() -> void:
	var loop_ps: PackedScene = load(LOOP_SCENE_PATH) as PackedScene
	_check("S8.6.5_combat_loop_test_scene_loaded", loop_ps != null, "failed to load " + LOOP_SCENE_PATH)
	if loop_ps == null:
		return

	var host_scene: Node = loop_ps.instantiate()
	root.add_child(host_scene)
	await process_frame
	await process_frame

	var idle_budgets: Dictionary = {"meshes": 0, "shadow_lights": 0, "small_colliders": 0}
	_collect_scene_budgets(host_scene, idle_budgets)
	var max_scene_meshes: int = CombatTuning.i("budget.scene_max_meshes")
	var ok_scene_budget: bool = (
		int(idle_budgets["meshes"]) <= max_scene_meshes
		and int(idle_budgets["shadow_lights"]) == 0
		and int(idle_budgets["small_colliders"]) == 0
	)
	_check(
		"S8.6.6_scene_meshes_lights_and_colliders_budget",
		ok_scene_budget,
		"meshes=%d/%d shadow_lights=%d small_col=%d" % [
			int(idle_budgets["meshes"]), max_scene_meshes,
			int(idle_budgets["shadow_lights"]), int(idle_budgets["small_colliders"])
		]
	)

	var host: CombatLoopHost = host_scene.get_node("CombatLoopHost") as CombatLoopHost
	var router: CombatRouter = host.get_router()
	var pool: AttackTokenPool = host.get_token_pool()
	var player: Node3D = host.get_player()

	var base_nodes: int = _count_subtree_nodes(host_scene)
	var base_tags: int = get_nodes_in_group("safety_tag").size()
	var base_orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# Run 1 ACTIVE check for runtime encounter mesh budget + agents never target cameo.
	var base_now_s: float = float(Time.get_ticks_msec()) / 1000.0 + 10000.0
	var active_ok: bool = router.request_fight(base_now_s)
	await _sync_physics()
	var active_budgets: Dictionary = {"meshes": 0, "shadow_lights": 0, "small_colliders": 0}
	_collect_scene_budgets(host_scene, active_budgets)
	var max_enc_meshes: int = CombatTuning.i("budget.encounter_max_meshes")

	var agents_target_player_only: bool = true
	var cameo_ref: CombatDummy = null
	for cand in router.get_candidates():
		if cand is CombatDummy:
			var cd := cand as CombatDummy
			if cd.get_role() == CombatDummy.Role.PROTECTED_CAMEO:
				cameo_ref = cd
			elif cd.get_role() == CombatDummy.Role.HOSTILE_AGENT:
				var ag: DummyThreatAgent = cd.get_agent()
				if ag == null or ag.get("_target") != player:
					agents_target_player_only = false

	var cameo_ok: bool = (cameo_ref != null and absf(cameo_ref.get_combat_target().hp - 100.0) < 0.001)
	router.abort(&"BUDGET_CHECK")
	await process_frame
	await process_frame

	_check(
		"S8.6.7_active_encounter_budget_and_agents_ignore_cameo",
		active_ok and int(active_budgets["meshes"]) <= max_enc_meshes and int(active_budgets["shadow_lights"]) == 0 and agents_target_player_only and cameo_ok,
		"act=%s meshes=%d/%d sh=%d tgt_ok=%s cameo=%s" % [
			str(active_ok), int(active_budgets["meshes"]), max_enc_meshes,
			int(active_budgets["shadow_lights"]), str(agents_target_player_only), str(cameo_ok)
		]
	)

	# 20 seeded cycles -> verify static memory growth <= budget.memory_growth_mb & zero leaks.
	var mem_before_b: float = float(Performance.get_monitor(Performance.MEMORY_STATIC))
	var cycles_ok: bool = true
	for cyc in range(20):
		var cyc_now: float = base_now_s + float(cyc + 1) * 120.0
		if not router.request_fight(cyc_now):
			cycles_ok = false
			break
		router.step_active(DT)
		if cyc % 2 == 0:
			router.request_retreat()
		else:
			router.abort(&"CYCLE_ABORT")
		await process_frame
		await process_frame

	var mem_after_b: float = float(Performance.get_monitor(Performance.MEMORY_STATIC))
	var mem_growth_mb: float = maxf(0.0, (mem_after_b - mem_before_b) / (1024.0 * 1024.0))
	var max_mem_mb: float = CombatTuning.f("budget.memory_growth_mb")

	var nodes_after: int = _count_subtree_nodes(host_scene)
	var tags_after: int = get_nodes_in_group("safety_tag").size()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var ok_leaks: bool = (
		cycles_ok
		and nodes_after == base_nodes
		and tags_after == base_tags
		and orphans_after == base_orphans
		and pool.get_active_count() == 0
		and router.get_phase() == CombatRouter.Phase.IDLE
		and mem_growth_mb <= max_mem_mb
	)
	_check(
		"S8.6.8_20_cycles_zero_leaks_and_memory_budget",
		ok_leaks,
		"cyc=%s nodes=%d/%d tags=%d/%d orph=%d/%d tok=%d phase=%d mem=%.3f/%.2fMB" % [
			str(cycles_ok), nodes_after, base_nodes, tags_after, base_tags,
			orphans_after, base_orphans, pool.get_active_count(), router.get_phase(),
			mem_growth_mb, max_mem_mb
		]
	)

	_safe_free(host_scene)
	await process_frame


# ---------------------------------------------------------------------------
# S8.7: D3 Static Scans, Frozen Baseline, Zero Binary Media & Git Ancestry
# ---------------------------------------------------------------------------

func _scan_dir_for_binary_media(dir_path: String, bad_exts: Array[String], hits: Array[String]) -> void:
	var da := DirAccess.open(dir_path)
	if da == null:
		return
	da.list_dir_begin()
	var fname: String = da.get_next()
	while not fname.is_empty():
		if fname == "." or fname == ".." or fname == ".godot":
			fname = da.get_next()
			continue
		var full: String = dir_path.path_join(fname)
		if da.current_is_dir():
			_scan_dir_for_binary_media(full, bad_exts, hits)
		else:
			var ext: String = "." + fname.get_extension().to_lower()
			if bad_exts.has(ext):
				hits.append(full)
		fname = da.get_next()
	da.list_dir_end()


func _test_s8_7_d3_static_scans_and_repo_guards() -> void:
	var d3_files: Array[String] = [
		"res://scripts/combat/combat_router.gd",
		"res://scripts/combat/combat_debug_panel.gd",
		"res://scripts/combat_loop_host.gd",
		"res://scenes/combat_loop_test.tscn",
	]
	var tuning_rx := RegEx.new()
	tuning_rx.compile("(?<![A-Za-z0-9_])Tun" + "ing\\.")
	var apply_tok: String = "apply_" + "damage("
	var direct_hp_tok: String = ".h" + "p ="
	var stop_tokens: Array[String] = [
		"rif" + "le", "pis" + "tol", "shot" + "gun", "am" + "mo", "wea" + "pon",
		"zom" + "bie", "blo" + "od", "go" + "re", "dism" + "ember",
		"tak" + "bir", "ru" + "ku", "sa" + "jd", "qi" + "yam", "sa" + "lam", "qun" + "oot",
	]

	var scan_issues: Array[String] = []
	for path in d3_files:
		var fa := FileAccess.open(path, FileAccess.READ)
		if fa == null:
			scan_issues.append("unreadable:" + path)
			continue
		var content: String = fa.get_as_text()
		fa.close()
		if tuning_rx.search(content) != null:
			scan_issues.append("bare_tuning:" + path)
		if content.find(apply_tok) != -1:
			scan_issues.append("apply_damage:" + path)
		if content.find(direct_hp_tok) != -1:
			scan_issues.append("direct_hp:" + path)
		var lower: String = content.to_lower()
		for tok in stop_tokens:
			if lower.find(tok) != -1:
				scan_issues.append("stop02:%s:%s" % [path, tok])

	_check("S8.7.1_d3_static_scans_clean", scan_issues.is_empty(), ", ".join(scan_issues))

	# Zero binary media inside Game/ (excluding .godot/).
	var media_exts: Array[String] = [
		".png", ".jpg", ".jpeg", ".webp", ".bmp", ".tga",
		".wav", ".ogg", ".mp3", ".mp4", ".webm",
		".glb", ".gltf", ".fbx", ".blend",
	]
	var media_hits: Array[String] = []
	_scan_dir_for_binary_media("res://", media_exts, media_hits)
	_check("S8.7.2_zero_binary_media_in_game", media_hits.is_empty(), ", ".join(media_hits))

	# Frozen baseline files unmodified & milestone-03 ancestry check via git.
	var proj_dir: String = ProjectSettings.globalize_path("res://")
	var frozen_names: Array[String] = [
		"player.gd", "touch_input.gd", "camera_rig.gd", "gameplay_router.gd",
		"main.gd", "debug_overlay.gd", "tuning.gd", "perf_logger.gd",
		"main.tscn", "project.godot", "fight_gate.gd", "arena_transition.gd",
		"safety_types.gd", "safety_entity_tag.gd", "safety_target_filter.gd",
		"combat_target.gd", "damage_packet.gd", "damage_result.gd",
		"attack_token_pool.gd", "encounter_controller.gd",
	]
	var status_out: Array = []
	var st_code: int = OS.execute("git", ["-C", proj_dir, "status", "--porcelain"], status_out, true)
	var dirty_frozen: Array[String] = []
	if st_code == 0:
		var lines: PackedStringArray = "".join(status_out).split("\n")
		for line in lines:
			var trimmed: String = line.strip_edges()
			if trimmed.is_empty():
				continue
			for fn in frozen_names:
				if trimmed.ends_with("/" + fn) or trimmed.ends_with(" " + fn):
					dirty_frozen.append(fn)
	_check("S8.7.3_frozen_baseline_files_unmodified", st_code == 0 and dirty_frozen.is_empty(), "code=%d dirty=%s" % [st_code, ", ".join(dirty_frozen)])

	var anc_out: Array = []
	var anc_code: int = OS.execute("git", ["-C", proj_dir, "merge-base", "--is-ancestor", "milestone-03-foundation-8eda6be", "HEAD"], anc_out, true)
	_check("S8.7.4_milestone_03_git_ancestry", anc_code == 0, "exit=%d" % anc_code)

`

## Verification Commands (Batch D3)

`
godot --headless --path Game -s res://tests/tuning_schema_test.gd
godot --headless --path Game -s res://tests/test_combat_loop.gd
godot --headless --path Game --quit res://scenes/combat_loop_test.tscn

`
