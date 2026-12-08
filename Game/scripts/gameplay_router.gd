class_name GameplayRouter
extends Node

signal mode_routed(new_mode: int)
signal overlay_action_handled(action: StringName)

var _input: TouchInput = null
var _player: Player = null
var _camera: CameraRig = null

var _saved_yaw_mode: int = CameraRig.YawMode.FOLLOW
var _has_saved_yaw_mode: bool = false


func bind(p_input: TouchInput, p_player: Player, p_camera: CameraRig) -> void:
	_disconnect_input()
	_input = p_input
	_player = p_player
	_camera = p_camera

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
	var entering_escape := (mode == Player.GameplayMode.ESCAPE and prev_mode != Player.GameplayMode.ESCAPE)
	var leaving_escape := (prev_mode == Player.GameplayMode.ESCAPE and mode != Player.GameplayMode.ESCAPE)

	if entering_escape and _camera != null:
		_saved_yaw_mode = _camera.get_yaw_mode()
		_has_saved_yaw_mode = true

	var ok := _player.set_gameplay_mode(mode)
	if not ok:
		return false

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
		_:
			pass
	overlay_action_handled.emit(action)


func _on_action_intent(action: int) -> void:
	if _player != null:
		_player.request_action(action)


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
