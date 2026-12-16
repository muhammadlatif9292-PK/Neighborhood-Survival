class_name Act1SurvivalController
extends Node
## Decoupled Act 1 survival loop coordinator (HP, contact cooldown, invuln, shove,
## respawn, one-shot escape state machine, and ChunkManager handoff).
## Keeps player.gd untouched (GUARD_4) and S12-listed scripts free of HP/damage symbols.

const SafetyFilterScript := preload("res://scripts/combat/safety_target_filter.gd")

enum EscapePhase { NONE, ESCAPE_READY, ESCAPING, COMPLETED }

const SAFE_POCKET_POS := Vector3(28.0, 0.06, -81.0)
const RESPAWN_POS := Vector3(9.0, 0.06, -74.0)
const BREACH_START_X := 24.0
const BREACH_X_MIN := 16.0
const BREACH_X_MAX := 32.0
const BREACH_TRIGGER_Z := -91.5
const BREACH_APPROACH_Z := -85.5
const BARRICADE_POS := Vector3(24.0, 3.3, -91.0)
const CHASE_UNLOCK_RANGE_MULT := 2.5

signal hp_changed(new_hp: float, max_hp: float)
signal player_damaged(new_hp: float)
signal player_died()
signal player_respawned()
signal escape_ready(source: StringName)
signal escape_started()
signal escape_completed()
signal shove_performed(hit_count: int)

var _player: Player = null
var _router: Node = null
var _touch_input: Node = null
var _vault_sensor: Node = null
var _safety_filter: SafetyTargetFilter = SafetyFilterScript.new()
var _hud: Node = null
var _chunk_mgr: Node = null
var _barricade: StaticBody3D = null
var _barricade_shape: CollisionShape3D = null
var _barricade_mesh: MeshInstance3D = null
var _barricade_material: StandardMaterial3D = null
var _barricade_base_color: Color = Color(0.45, 0.32, 0.22)
var _escape_arch_mat: StandardMaterial3D = null
var _escape_arch_base_color: Color = Color(0.86, 0.62, 0.18)
var _adults_despawn_cb: Callable = Callable()
var _adults_respawn_cb: Callable = Callable()

var _registered_adults: Array[Node3D] = []
var _sim_time_s: float = 0.0
var _max_hp: float = 100.0
var _hp: float = 100.0
var _invuln_until_s: float = -1.0
var _shove_cooldown_until_s: float = -1.0
var _contact_cooldown_until: Dictionary = {}
var _phase: int = EscapePhase.NONE
var _escape_completed_once: bool = false
var _chase_elapsed_s: float = 0.0
var _respawning: bool = false
var _respawn_remaining_s: float = 0.0
var _finishing_escape: bool = false
var _last_melee_query: Dictionary = {}
var _last_melee_result: Variant = null
var _last_chunk_start_origin: Transform3D = Transform3D.IDENTITY
var _barricade_open_visual_elapsed_s: float = 0.0


func _ready() -> void:
	_max_hp = _tuning_float("survival.player.max_hp", 100.0)
	_hp = _max_hp


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var kev := event as InputEventKey
		if kev.pressed and not kev.echo and kev.keycode == KEY_Q:
			shove()


func bind_actors(
	player: Player,
	router: Node = null,
	touch_input: Node = null,
	vault_sensor: Node = null
) -> void:
	if _player != null and is_instance_valid(_player):
		var old_cb := Callable(self, "_on_player_gameplay_mode_changed")
		if _player.is_connected("gameplay_mode_changed", old_cb):
			_player.disconnect("gameplay_mode_changed", old_cb)
	_player = player
	_router = router
	_touch_input = touch_input
	_vault_sensor = vault_sensor
	if _player != null and is_instance_valid(_player):
		var cb := Callable(self, "_on_player_gameplay_mode_changed")
		if not _player.is_connected("gameplay_mode_changed", cb):
			_player.connect("gameplay_mode_changed", cb)
	_max_hp = _tuning_float("survival.player.max_hp", 100.0)
	_hp = clampf(_hp, 0.0, _max_hp)
	hp_changed.emit(_hp, _max_hp)


func _on_player_gameplay_mode_changed(_old_mode: int, new_mode: int) -> void:
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("set_mode"):
		_hud.call("set_mode", new_mode)


func bind_hud(hud: Node) -> void:
	_hud = hud
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("bind"):
		_hud.call("bind", self, _touch_input)
	if _hud != null and _hud.has_method("set_hp"):
		_hud.call("set_hp", _hp, _max_hp)


func bind_barricade(
	barricade: StaticBody3D,
	shape: CollisionShape3D,
	mesh: MeshInstance3D = null,
	arch_mat: StandardMaterial3D = null
) -> void:
	_barricade = barricade
	_barricade_shape = shape
	_barricade_mesh = mesh
	_escape_arch_mat = arch_mat
	if _escape_arch_mat != null:
		_escape_arch_base_color = _escape_arch_mat.albedo_color
	if _barricade_mesh != null:
		var mat := _barricade_mesh.material_override as StandardMaterial3D
		if mat == null:
			mat = StandardMaterial3D.new()
			_barricade_mesh.material_override = mat
		else:
			mat = mat.duplicate() as StandardMaterial3D
			_barricade_mesh.material_override = mat
		_barricade_material = mat
		_barricade_base_color = mat.albedo_color


func bind_chunk_manager(chunk_mgr: Node) -> void:
	_chunk_mgr = chunk_mgr


func bind_adult_callbacks(despawn_cb: Callable, respawn_cb: Callable) -> void:
	_adults_despawn_cb = despawn_cb
	_adults_respawn_cb = respawn_cb


func register_adult(adult: Node3D) -> void:
	if adult != null and is_instance_valid(adult) and not _registered_adults.has(adult):
		_registered_adults.append(adult)


func unregister_adult(adult: Node3D) -> void:
	_registered_adults.erase(adult)


func get_hp() -> float:
	return _hp


func get_max_hp() -> float:
	return _max_hp


func get_phase() -> int:
	return _phase


func is_escape_completed() -> bool:
	return _escape_completed_once


func is_invulnerable() -> bool:
	return _sim_time_s < _invuln_until_s


func is_respawning() -> bool:
	return _respawning


func is_barricade_solid() -> bool:
	if _barricade_shape != null and is_instance_valid(_barricade_shape):
		return not _barricade_shape.disabled
	if _barricade != null and is_instance_valid(_barricade):
		return _barricade.collision_layer != 0
	return false


func get_last_melee_query() -> Dictionary:
	return _last_melee_query.duplicate(true)


func get_last_melee_result() -> Variant:
	return _last_melee_result


func get_last_chunk_start_origin() -> Transform3D:
	return _last_chunk_start_origin


func get_nearest_adult_distance() -> float:
	if _player == null or not is_instance_valid(_player) or not _player.is_inside_tree():
		return INF
	var p_pos := _player.global_position
	var best := INF
	for adult in _registered_adults:
		if adult == null or not is_instance_valid(adult) or not adult.is_inside_tree():
			continue
		var d := Vector2(adult.global_position.x - p_pos.x, adult.global_position.z - p_pos.z).length()
		if d < best:
			best = d
	return best


func set_sim_hp_for_test(value: float) -> void:
	_hp = clampf(value, 0.0, _max_hp)
	hp_changed.emit(_hp, _max_hp)


func reset_state_for_test() -> void:
	_max_hp = _tuning_float("survival.player.max_hp", 100.0)
	_hp = _max_hp
	_invuln_until_s = -1.0
	_shove_cooldown_until_s = -1.0
	_contact_cooldown_until.clear()
	_phase = EscapePhase.NONE
	_escape_completed_once = false
	_chase_elapsed_s = 0.0
	_respawning = false
	_respawn_remaining_s = 0.0
	_finishing_escape = false
	_set_barricade_solid(true)
	_set_barricade_visual_ready(false)
	hp_changed.emit(_hp, _max_hp)


func _physics_process(delta: float) -> void:
	step_simulation(delta)


## Deterministic physics-tick advancement used by runtime and fixed-fps tests.
func step_simulation(delta: float) -> void:
	_sim_time_s += delta

	if _respawning:
		_respawn_remaining_s -= delta
		if _respawn_remaining_s <= 0.0:
			_complete_respawn()
		return

	_prune_adults()

	if _phase == EscapePhase.NONE and not _escape_completed_once:
		if _any_adult_within_chase_range():
			_chase_elapsed_s += delta
			var unlock_s := _tuning_float("survival.escape.chase_unlock_s", 3.5)
			if _chase_elapsed_s >= unlock_s:
				_trigger_escape_ready(&"chase_survived")

	elif _phase == EscapePhase.ESCAPE_READY:
		_barricade_open_visual_elapsed_s += delta
		_pulse_barricade_visual()
		if _player != null and is_instance_valid(_player):
			var pos := _player.global_position
			var in_lane := pos.x >= BREACH_X_MIN and pos.x <= BREACH_X_MAX
			if in_lane and pos.z <= BREACH_APPROACH_Z:
				_set_barricade_solid(false)
			if in_lane and pos.z < BREACH_TRIGGER_Z:
				_begin_escape_run()

	elif _phase == EscapePhase.ESCAPING and not _finishing_escape:
		_check_chunk_terminal()


func take_contact(adult: Node3D) -> bool:
	if _respawning or _finishing_escape or _phase == EscapePhase.ESCAPING or _phase == EscapePhase.COMPLETED:
		return false
	if _player == null or not is_instance_valid(_player):
		return false
	if _sim_time_s < _invuln_until_s:
		return false
	if adult == null or not is_instance_valid(adult):
		return false

	var range_m := _tuning_float("survival.adult.contact_range_m", 1.8)
	if adult.is_inside_tree() and _player.is_inside_tree():
		var a_pos := adult.global_position
		var p_pos := _player.global_position
		var dist_xz := Vector2(a_pos.x - p_pos.x, a_pos.z - p_pos.z).length()
		if dist_xz > range_m + 0.35:
			return false

	var adult_id := adult.get_instance_id()
	var next_allowed := float(_contact_cooldown_until.get(adult_id, -1.0))
	if _sim_time_s < next_allowed:
		return false

	var cooldown_s := _tuning_float("survival.adult.contact_cooldown_s", 1.5)
	_contact_cooldown_until[adult_id] = _sim_time_s + cooldown_s

	var dmg := _tuning_float("survival.adult.contact_damage", 20.0)
	var invuln_s := _tuning_float("survival.player.invuln_after_hit_s", 1.0)
	_invuln_until_s = _sim_time_s + invuln_s
	_hp = maxf(0.0, _hp - dmg)

	_player.apply_stagger()
	if _hud != null and is_instance_valid(_hud):
		if _hud.has_method("set_hp"):
			_hud.call("set_hp", _hp, _max_hp)
		if _hud.has_method("pulse_damage"):
			_hud.call("pulse_damage", _hp, _max_hp)

	hp_changed.emit(_hp, _max_hp)
	player_damaged.emit(_hp)

	var ready_thresh := _tuning_float("survival.escape.ready_hp_threshold", 30.0)
	if _hp > 0.0 and _hp <= ready_thresh:
		_trigger_escape_ready(&"low_hp")

	if _hp <= 0.0:
		_queue_respawn()

	return true


func on_adult_contact(adult: Node3D, target: Node3D) -> void:
	if target != _player:
		return
	take_contact(adult)


func shove() -> bool:
	if _respawning or _finishing_escape or _phase == EscapePhase.ESCAPING:
		return false
	if _player == null or not is_instance_valid(_player):
		return false
	if _player.get_gameplay_mode() == Player.GameplayMode.ESCAPE:
		return false
	if _sim_time_s < _shove_cooldown_until_s:
		return false

	var origin := _player.global_position
	var fwd := _resolve_player_forward()
	var range_m := _tuning_float("survival.adult.shove_range_m", 2.0)
	var arc_deg := _tuning_float("survival.adult.shove_arc_deg", 60.0)
	var candidates := _collect_adult_candidates()

	_last_melee_query = {
		"origin": origin,
		"forward": fwd,
		"range_m": range_m,
		"arc_deg": arc_deg,
		"candidate_count": candidates.size(),
	}
	var m_res := _safety_filter.filter_melee_targets(origin, fwd, range_m, arc_deg, candidates)
	_last_melee_result = m_res

	if m_res == null or m_res.allowed_targets.is_empty():
		return false

	var nearest := _pick_nearest_node(origin, m_res.allowed_targets)
	if nearest == null:
		return false

	var push_dir := nearest.global_position - origin
	push_dir.y = 0.0
	if push_dir.length_squared() <= 0.0001:
		push_dir = fwd
	else:
		push_dir = push_dir.normalized()

	var shove_dist := _tuning_float("survival.adult.shove_distance_m", 1.5)
	var shove_stag := _tuning_float("survival.adult.shove_stagger_s", 1.0)
	if nearest.has_method("apply_shove"):
		nearest.call("apply_shove", push_dir, shove_dist, shove_stag)

	var self_stag := _tuning_float("survival.player.shove_self_stagger_s", 0.4)
	if self_stag > 0.0:
		_player.apply_stagger(self_stag, fwd * 0.4)

	var cd_s := _tuning_float("survival.player.shove_cooldown_s", 0.9)
	_shove_cooldown_until_s = _sim_time_s + cd_s

	shove_performed.emit(1)
	_trigger_escape_ready(&"shove")
	return true


func _trigger_escape_ready(source: StringName) -> void:
	if _escape_completed_once or _phase != EscapePhase.NONE:
		return
	_phase = EscapePhase.ESCAPE_READY
	_barricade_open_visual_elapsed_s = 0.0
	_set_barricade_visual_ready(true)
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("set_escape_prompt"):
		_hud.call("set_escape_prompt", true)
	escape_ready.emit(source)


func _queue_respawn() -> void:
	if _respawning:
		return
	_respawning = true
	_respawn_remaining_s = _tuning_float("survival.player.respawn_fade_s", 0.4)
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("fade_out"):
		_hud.call("fade_out", _respawn_remaining_s)
	player_died.emit()


func _complete_respawn() -> void:
	_max_hp = _tuning_float("survival.player.max_hp", 100.0)
	_hp = _max_hp
	_contact_cooldown_until.clear()
	_invuln_until_s = _sim_time_s + _tuning_float("survival.player.invuln_after_respawn_s", 1.5)
	if _player != null and is_instance_valid(_player):
		_player.teleport(RESPAWN_POS, 0.0)
	if not _escape_completed_once:
		_phase = EscapePhase.NONE
		_chase_elapsed_s = 0.0
		_set_barricade_solid(true)
		_set_barricade_visual_ready(false)
		if _hud != null and is_instance_valid(_hud) and _hud.has_method("set_escape_prompt"):
			_hud.call("set_escape_prompt", false)
		if _adults_despawn_cb.is_valid():
			_adults_despawn_cb.call()
		if _adults_respawn_cb.is_valid():
			_adults_respawn_cb.call()
	_respawning = false
	_respawn_remaining_s = 0.0
	if _hud != null and is_instance_valid(_hud):
		if _hud.has_method("set_hp"):
			_hud.call("set_hp", _hp, _max_hp)
		if _hud.has_method("fade_in"):
			_hud.call("fade_in", 0.25)
	hp_changed.emit(_hp, _max_hp)
	player_respawned.emit()


func _begin_escape_run() -> void:
	if _phase != EscapePhase.ESCAPE_READY or _escape_completed_once:
		return
	_phase = EscapePhase.ESCAPING
	_set_barricade_solid(false)
	_despawn_all_hostile_adults()

	if _player != null and is_instance_valid(_player):
		var start_pos := Vector3(BREACH_START_X, 0.0, _player.global_position.z)
		_last_chunk_start_origin = Transform3D(Basis.IDENTITY, start_pos)
		if _vault_sensor != null and is_instance_valid(_vault_sensor) and _vault_sensor.has_method("force_update"):
			_vault_sensor.call("force_update")
		if _chunk_mgr != null and is_instance_valid(_chunk_mgr) and _chunk_mgr.has_method("start_run"):
			_chunk_mgr.call("start_run", _last_chunk_start_origin)

	if _router != null and is_instance_valid(_router) and _router.has_method("set_mode"):
		_router.call("set_mode", Player.GameplayMode.ESCAPE)
	if _hud != null and is_instance_valid(_hud):
		if _hud.has_method("set_escape_prompt"):
			_hud.call("set_escape_prompt", false)
		if _hud.has_method("set_mode"):
			_hud.call("set_mode", Player.GameplayMode.ESCAPE)

	escape_started.emit()


func _check_chunk_terminal() -> void:
	if _chunk_mgr == null or not is_instance_valid(_chunk_mgr):
		return
	var terminal_count := _tuning_int("survival.escape.chunk_terminal_count", 5)
	var terminal_dist := _tuning_float("survival.escape.chunk_terminal_dist_m", 240.0)
	var cur_idx := int(_chunk_mgr.call("get_current_index")) if _chunk_mgr.has_method("get_current_index") else 0
	var dist_m := 0.0
	if _chunk_mgr.has_method("snapshot"):
		var snap: Variant = _chunk_mgr.call("snapshot")
		if snap is Dictionary:
			dist_m = float((snap as Dictionary).get("distance_m", 0.0))
	if cur_idx >= terminal_count or dist_m >= terminal_dist:
		_finish_escape_to_safe_pocket()


func _finish_escape_to_safe_pocket() -> void:
	if _finishing_escape or _phase != EscapePhase.ESCAPING:
		return
	_finishing_escape = true
	var fade_s := _tuning_float("survival.escape.fade_s", 0.3)
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("fade_out"):
		_hud.call("fade_out", fade_s)

	if is_inside_tree() and get_tree() != null:
		var tw := create_tween()
		tw.tween_interval(fade_s)
		await tw.finished

	if _chunk_mgr != null and is_instance_valid(_chunk_mgr) and _chunk_mgr.has_method("stop_run"):
		_chunk_mgr.call("stop_run")

	if is_inside_tree() and get_tree() != null:
		await get_tree().physics_frame

	_set_barricade_solid(true)
	_set_barricade_visual_ready(false)

	if _player != null and is_instance_valid(_player):
		_player.teleport(SAFE_POCKET_POS, 0.0)
	if _vault_sensor != null and is_instance_valid(_vault_sensor) and _vault_sensor.has_method("force_update"):
		_vault_sensor.call("force_update")

	if _router != null and is_instance_valid(_router) and _router.has_method("set_mode"):
		_router.call("set_mode", Player.GameplayMode.EXPLORATION)

	_despawn_all_hostile_adults()
	_phase = EscapePhase.COMPLETED
	_escape_completed_once = true
	_finishing_escape = false

	if _hud != null and is_instance_valid(_hud):
		if _hud.has_method("set_escape_prompt"):
			_hud.call("set_escape_prompt", false)
		if _hud.has_method("set_mode"):
			_hud.call("set_mode", Player.GameplayMode.EXPLORATION)
		if _hud.has_method("set_wounded"):
			_hud.call("set_wounded", _hp < _max_hp)
		if _hud.has_method("fade_in"):
			_hud.call("fade_in", fade_s)

	escape_completed.emit()


func _despawn_all_hostile_adults() -> void:
	if _adults_despawn_cb.is_valid():
		_adults_despawn_cb.call()
	var list := _collect_adult_candidates()
	for node in list:
		if node != null and is_instance_valid(node):
			node.queue_free()
	_registered_adults.clear()


func _collect_adult_candidates() -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	if is_inside_tree() and get_tree() != null:
		for node in get_tree().get_nodes_in_group(&"adult_infected"):
			if node is Node3D and is_instance_valid(node):
				var id := node.get_instance_id()
				if not seen.has(id):
					seen[id] = true
					out.append(node)
	for node in _registered_adults:
		if node != null and is_instance_valid(node):
			var id := node.get_instance_id()
			if not seen.has(id):
				seen[id] = true
				out.append(node)
	return out


func _prune_adults() -> void:
	for i in range(_registered_adults.size() - 1, -1, -1):
		if not is_instance_valid(_registered_adults[i]):
			_registered_adults.remove_at(i)


func _any_adult_within_chase_range() -> bool:
	if _player == null or not is_instance_valid(_player):
		return false
	var chase_range := _tuning_float("survival.adult.contact_range_m", 1.8) * CHASE_UNLOCK_RANGE_MULT
	var p_pos := _player.global_position
	for node in _collect_adult_candidates():
		var n3 := node as Node3D
		if n3 != null:
			var dist := Vector2(n3.global_position.x - p_pos.x, n3.global_position.z - p_pos.z).length()
			if dist <= chase_range:
				return true
	return false


func _resolve_player_forward() -> Vector3:
	if _player == null or not is_instance_valid(_player):
		return Vector3.FORWARD
	var fwd := -_player.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() <= 0.0001:
		return Vector3.FORWARD
	return fwd.normalized()


func _pick_nearest_node(origin: Vector3, nodes: Array) -> Node3D:
	var best: Node3D = null
	var best_d2 := INF
	for n in nodes:
		if n == null or not is_instance_valid(n) or not (n is Node3D):
			continue
		var n3 := n as Node3D
		var d2 := origin.distance_squared_to(n3.global_position)
		if d2 < best_d2:
			best_d2 = d2
			best = n3
	return best


func _set_barricade_solid(solid: bool) -> void:
	if _barricade_shape != null and is_instance_valid(_barricade_shape):
		_barricade_shape.disabled = not solid
	if _barricade != null and is_instance_valid(_barricade):
		_barricade.collision_layer = 1 if solid else 0
		_barricade.visible = solid


func _set_barricade_visual_ready(ready: bool) -> void:
	if _barricade_material != null:
		_barricade_material.albedo_color = Color(0.88, 0.24, 0.16) if ready else _barricade_base_color
	if _escape_arch_mat != null:
		_escape_arch_mat.albedo_color = Color(0.18, 0.92, 0.52) if ready else _escape_arch_base_color


func _pulse_barricade_visual() -> void:
	var wave := 0.5 + 0.5 * sin(_barricade_open_visual_elapsed_s * 6.0)
	if _barricade_material != null:
		_barricade_material.albedo_color = Color(lerpf(0.70, 0.98, wave), lerpf(0.16, 0.34, wave), 0.14)
	if _escape_arch_mat != null:
		_escape_arch_mat.albedo_color = Color(lerpf(0.12, 0.32, wave), lerpf(0.78, 1.0, wave), lerpf(0.42, 0.62, wave))


func _get_tuning() -> Node:
	var loop := Engine.get_main_loop() as SceneTree
	if loop == null or loop.root == null:
		return null
	return loop.root.get_node_or_null("Tuning")


func _tuning_float(key: String, fallback: float) -> float:
	var t := _get_tuning()
	if t != null and t.has_method("get_float"):
		return float(t.call("get_float", key, fallback))
	return fallback


func _tuning_int(key: String, fallback: int) -> int:
	var t := _get_tuning()
	if t != null and t.has_method("get_int"):
		return int(t.call("get_int", key, fallback))
	return fallback
