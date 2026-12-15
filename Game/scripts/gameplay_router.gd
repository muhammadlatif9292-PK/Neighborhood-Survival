class_name GameplayRouter
extends Node

signal mode_routed(new_mode: int)
signal overlay_action_handled(action: StringName)

var _input: TouchInput = null
var _player: Player = null
var _camera: CameraRig = null
var _vault_sensor: VaultSensor = null
var _arena_parent: Node = null
var _chunk_manager: ChunkManager = null
var _fight_gate: FightGate = null
var _arena_transition: ArenaTransition = null

var _saved_yaw_mode: int = CameraRig.YawMode.FOLLOW
var _has_saved_yaw_mode: bool = false


func bind(
	p_input: TouchInput,
	p_player: Player,
	p_camera: CameraRig,
	p_vault_sensor: VaultSensor = null
) -> void:
	_disconnect_input()
	_input = p_input
	_player = p_player
	_camera = p_camera
	if p_vault_sensor != null:
		_vault_sensor = p_vault_sensor

	if _input != null:
		if not _input.action_intent.is_connected(Callable(self, "_on_action_intent")):
			_input.action_intent.connect(Callable(self, "_on_action_intent"))
		if not _input.camera_look.is_connected(Callable(self, "_on_camera_look")):
			_input.camera_look.connect(Callable(self, "_on_camera_look"))
		if not _input.touches_cleared.is_connected(Callable(self, "_on_touches_cleared")):
			_input.touches_cleared.connect(Callable(self, "_on_touches_cleared"))

	if _camera != null and _player != null:
		_camera.set_target(_player)
		var mode := _player.get_gameplay_mode()
		_camera.set_profile(_mode_to_profile(mode), 0.0)
		if mode == Player.GameplayMode.ESCAPE:
			_player.set_movement_constraint(_build_escape_constraint())
			_camera.set_yaw_mode(CameraRig.YawMode.FIXED)
		else:
			_player.clear_movement_constraint()
		_sync_input_routing(mode)


func set_vault_sensor(p_sensor: VaultSensor) -> void:
	_vault_sensor = p_sensor


func set_arena_context(p_arena_parent: Node, p_chunk_manager: ChunkManager = null) -> void:
	_arena_parent = p_arena_parent
	_chunk_manager = p_chunk_manager
	_ensure_fight_system()
	if _arena_transition != null:
		_arena_transition.bind(_arena_parent, _player, _chunk_manager, self, _fight_gate)


func get_fight_gate() -> FightGate:
	_ensure_fight_system()
	return _fight_gate


func get_arena_transition() -> ArenaTransition:
	_ensure_fight_system()
	return _arena_transition


func get_fight_debug_status() -> String:
	_ensure_fight_system()
	if _arena_transition != null and _arena_transition.is_in_arena():
		return "RETURN"
	var reasons: PackedStringArray = _fight_gate.evaluate(_build_debug_fight_eligibility())
	return "READY" if reasons.is_empty() else "LOCKED"


func _ensure_fight_system() -> void:
	if _fight_gate == null:
		_fight_gate = FightGate.new()
	if _arena_transition == null:
		_arena_transition = ArenaTransition.new()
	if _arena_parent != null and _player != null:
		_arena_transition.bind(_arena_parent, _player, _chunk_manager, self, _fight_gate)


func _build_debug_fight_eligibility() -> FightEligibility:
	var has_weapon: bool = _get_tuning_bool("escape.fight.debug_has_weapon", true)
	var ammo: int = _get_tuning_int("escape.fight.debug_ammo", 12)
	var gap_min: float = _get_tuning_float("escape.fight.pursuit_gap_min_m", 15.0)
	var arena_ok: bool = _get_tuning_bool("escape.fight.debug_arena_available", true) and (_arena_parent != null)
	var vaulting: bool = _player.is_vaulting() if _player != null else false
	var staggered: bool = _player.is_staggered() if _player != null else false
	var mode_name: StringName = &"NONE"
	if _player != null:
		var keys := Player.GameplayMode.keys()
		var idx := _player.get_gameplay_mode()
		if idx >= 0 and idx < keys.size():
			mode_name = StringName(str(keys[idx]))
	return FightEligibility.make(has_weapon, ammo, maxf(gap_min, 20.0), arena_ok, vaulting, staggered, mode_name)


func _exit_tree() -> void:
	_disconnect_input()


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	var intent := _input.get_move_intent() if _input != null else Vector2.ZERO
	var yaw := _camera.get_yaw() if _camera != null else 0.0
	_player.set_move_intent(intent, yaw)
	if _camera != null:
		_camera.set_target_motion(_player.velocity, intent)


func set_mode(mode: int) -> bool:
	if _player == null:
		return false
	if not Player.GameplayMode.values().has(mode):
		return false

	var prev_mode := _player.get_gameplay_mode()
	var mode_changed := (mode != prev_mode)
	var entering_escape := (mode == Player.GameplayMode.ESCAPE and prev_mode != Player.GameplayMode.ESCAPE)
	var leaving_escape := (prev_mode == Player.GameplayMode.ESCAPE and mode != Player.GameplayMode.ESCAPE)

	var candidate_saved_yaw := _saved_yaw_mode
	var candidate_has_saved := _has_saved_yaw_mode
	if entering_escape and _camera != null:
		candidate_saved_yaw = _camera.get_yaw_mode()
		candidate_has_saved = true

	var ok := _player.set_gameplay_mode(mode)
	if not ok:
		return false

	if mode_changed:
		if _input != null:
			_input.clear_all_touches()
		else:
			var clear_yaw := _camera.get_yaw() if _camera != null else 0.0
			_player.set_move_intent(Vector2.ZERO, clear_yaw)

	_saved_yaw_mode = candidate_saved_yaw
	_has_saved_yaw_mode = candidate_has_saved

	if mode == Player.GameplayMode.ESCAPE:
		_player.set_movement_constraint(_build_escape_constraint())
		if _camera != null:
			_camera.set_profile(CameraRig.ProfileId.ESCAPE)
			_camera.set_yaw_mode(CameraRig.YawMode.FIXED)
	else:
		_player.clear_movement_constraint()
		if _camera != null:
			_camera.set_profile(_mode_to_profile(mode))
			if leaving_escape and _has_saved_yaw_mode:
				_camera.set_yaw_mode(_saved_yaw_mode)
				_has_saved_yaw_mode = false

	_sync_input_routing(mode)
	mode_routed.emit(mode)
	return true


func _sync_input_routing(mode: int) -> void:
	if _input == null:
		return
	var is_escape := (mode == Player.GameplayMode.ESCAPE)
	_input.set_escape_swipes_enabled(is_escape)
	if is_escape:
		_input.look_channel_enabled = false
	else:
		var tuning := _get_tuning()
		var look_en := true
		if tuning != null and tuning.has_method("get_bool"):
			look_en = bool(tuning.call("get_bool", "touch.look_channel_enabled", true))
		_input.look_channel_enabled = look_en


func cycle_mode() -> int:
	if _player == null:
		return Player.GameplayMode.EXPLORATION
	var modes := Player.GameplayMode.values()
	var idx := modes.find(_player.get_gameplay_mode())
	var next_mode: int = int(modes[(idx + 1) % modes.size()])
	set_mode(next_mode)
	return next_mode


func handle_overlay_action(action: StringName) -> void:
	match action:
		&"cycle_mode", &"mode_next":
			cycle_mode()
		&"mode_exploration":
			set_mode(Player.GameplayMode.EXPLORATION)
		&"mode_escape":
			set_mode(Player.GameplayMode.ESCAPE)
		&"mode_combat":
			set_mode(Player.GameplayMode.COMBAT)
		&"mode_horror":
			set_mode(Player.GameplayMode.HORROR)
		&"toggle_yaw", &"toggle_yaw_mode":
			if _camera != null:
				_camera.toggle_yaw_mode()
		&"stagger", &"test_stagger":
			if _player != null:
				_player.apply_stagger()
		&"reset_pos", &"reset_player", &"teleport_origin":
			if _player != null:
				_player.teleport(Vector3(0.0, 1.0, 0.0), 0.0)
				if _player.get_gameplay_mode() == Player.GameplayMode.ESCAPE:
					_player.set_movement_constraint(_build_escape_constraint())
		&"clear_touches":
			if _input != null:
				_input.clear_all_touches()
		&"reload_tuning":
			var tuning := _get_tuning()
			if tuning != null and tuning.has_method("reload"):
				tuning.call("reload")
			if _player != null and _player.get_gameplay_mode() == Player.GameplayMode.ESCAPE:
				_player.set_movement_constraint(_build_escape_constraint())
		&"fight", &"toggle_fight":
			_ensure_fight_system()
			if _arena_transition != null and _arena_transition.is_in_arena():
				_arena_transition.return_to_run(&"ABORT")
			elif _fight_gate != null and _arena_transition != null:
				var elig := _build_debug_fight_eligibility()
				if _fight_gate.request_fight(elig):
					if not _arena_transition.enter():
						_fight_gate.notify_returned(&"ABORT")
		_:
			pass
	overlay_action_handled.emit(action)


func _on_action_intent(action: int) -> void:
	if _player == null:
		return

	if action == Player.ActionIntent.JUMP and _vault_sensor != null and not _player.is_vaulting():
		var fwd: Vector3 = _resolve_vault_forward()
		var origin: Vector3 = _player.global_position if _player.is_inside_tree() else _player.position
		var speed: float = _player.get_speed_xz()
		var now_s: float = float(Time.get_ticks_msec()) / 1000.0
		var query: VaultQuery = VaultQuery.make(origin, fwd, speed, _player.is_grounded(), now_s)
		var cand: VaultCandidate = _vault_sensor.query(query)
		var pose_tol: float = _get_tuning_float("vault.pose_tolerance_m", 0.25)
		var dur_s: float = _get_tuning_float("vault.duration_s", 0.60)
		if cand != null and cand.valid and cand.is_valid_at(origin, now_s, pose_tol) == &"OK":
			var plan: VaultPlan = cand.to_plan(dur_s, speed)
			if plan != null and _player.begin_vault(plan):
				return

	_player.request_action(action)


func _resolve_vault_forward() -> Vector3:
	if _player == null:
		return Vector3.FORWARD

	if _player.get_gameplay_mode() == Player.GameplayMode.ESCAPE:
		var constraint: MovementConstraint = _player.get_movement_constraint()
		if constraint != null:
			var flat_c: Vector3 = Vector3(constraint.forward_axis.x, 0.0, constraint.forward_axis.z)
			if flat_c.length_squared() > 0.0001:
				return flat_c.normalized()

	if _player.get_speed_xz() > 0.2:
		var hv: Vector3 = _player.get_horizontal_velocity()
		var flat_v: Vector3 = Vector3(hv.x, 0.0, hv.z)
		if flat_v.length_squared() > 0.0001:
			return flat_v.normalized()

	var basis_fwd: Vector3 = -_player.global_transform.basis.z if _player.is_inside_tree() else -_player.transform.basis.z
	var flat_b: Vector3 = Vector3(basis_fwd.x, 0.0, basis_fwd.z)
	if flat_b.length_squared() > 0.0001:
		return flat_b.normalized()

	return Vector3.FORWARD


func _on_camera_look(delta: Vector2) -> void:
	if _camera != null:
		_camera.apply_look_delta(delta)


func _on_touches_cleared() -> void:
	if _player != null:
		var yaw := _camera.get_yaw() if _camera != null else 0.0
		_player.set_move_intent(Vector2.ZERO, yaw)


func _disconnect_input() -> void:
	if _input == null or not is_instance_valid(_input):
		return
	if _input.action_intent.is_connected(Callable(self, "_on_action_intent")):
		_input.action_intent.disconnect(Callable(self, "_on_action_intent"))
	if _input.camera_look.is_connected(Callable(self, "_on_camera_look")):
		_input.camera_look.disconnect(Callable(self, "_on_camera_look"))
	if _input.touches_cleared.is_connected(Callable(self, "_on_touches_cleared")):
		_input.touches_cleared.disconnect(Callable(self, "_on_touches_cleared"))


func _build_escape_constraint() -> MovementConstraint:
	var c := MovementConstraint.new()
	var fwd_speed := _get_tuning_float("escape.forward_speed", 6.0)
	var lat_speed := _get_tuning_float("escape.lateral_speed", 5.0)
	var half_width := _get_tuning_float("escape.half_width", 7.0)
	c.lock_heading = true
	c.use_lateral_bounds = true
	c.forward_axis = Vector3.FORWARD
	c.forward_speed = fwd_speed
	c.lateral_axis = Vector3.RIGHT
	c.lateral_speed = lat_speed
	c.lateral_min = -half_width
	c.lateral_max = half_width
	if _player != null:
		c.path_origin = _player.global_position if _player.is_inside_tree() else _player.position
	else:
		c.path_origin = Vector3.ZERO
	return c


func _mode_to_profile(mode: int) -> int:
	match mode:
		Player.GameplayMode.ESCAPE:
			return CameraRig.ProfileId.ESCAPE
		Player.GameplayMode.COMBAT:
			return CameraRig.ProfileId.COMBAT
		Player.GameplayMode.HORROR:
			return CameraRig.ProfileId.HORROR
		_:
			return CameraRig.ProfileId.EXPLORATION


func _get_tuning() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/Tuning")


func _get_tuning_float(key: String, fallback: float) -> float:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", key, fallback))
	return fallback


func _get_tuning_bool(key: String, fallback: bool) -> bool:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_bool"):
		return bool(tuning.call("get_bool", key, fallback))
	return fallback


func _get_tuning_int(key: String, fallback: int) -> int:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_int"):
		return int(tuning.call("get_int", key, fallback))
	return fallback
