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
