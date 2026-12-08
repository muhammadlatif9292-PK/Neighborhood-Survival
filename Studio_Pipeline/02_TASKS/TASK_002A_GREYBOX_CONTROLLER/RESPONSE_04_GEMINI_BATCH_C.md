# Gemini Response (RESPONSE_04_GEMINI_BATCH_C)
- URL: https://gemini.google.com/app/eeea81c99cb6834d?pli=1
- Blocks: 3

## Game/scripts/camera_rig.gd
Heading: `Game/scripts/camera_rig.gd`
```GDScript
class_name CameraRig
extends Node3D

enum ProfileId { EXPLORATION, ESCAPE, COMBAT, HORROR }
enum YawMode { FOLLOW, FIXED }

signal profile_changed(old_id: int, new_id: int)

const _PROFILE_NAMES := {
	ProfileId.EXPLORATION: "exploration",
	ProfileId.ESCAPE: "escape",
	ProfileId.COMBAT: "combat",
	ProfileId.HORROR: "horror",
}

const _DEFAULT_PROFILES := {
	ProfileId.EXPLORATION: {
		"distance": 5.0,
		"height": 1.5,
		"shoulder_offset": 0.0,
		"pitch_deg": -14.0,
		"pitch_min_deg": -60.0,
		"pitch_max_deg": 15.0,
		"fov": 70.0,
		"follow_rate": 8.0,
		"yaw_rate": 5.0,
		"yaw_mode": "FOLLOW",
		"look_ahead_distance": 0.0,
		"look_ahead_speed_ref": 6.0,
		"look_ahead_rate": 4.0,
		"blend_time": 0.35,
	},
	ProfileId.ESCAPE: {
		"distance": 6.0,
		"height": 1.8,
		"shoulder_offset": 0.0,
		"pitch_deg": -10.0,
		"pitch_min_deg": -30.0,
		"pitch_max_deg": 5.0,
		"fov": 75.0,
		"follow_rate": 10.0,
		"yaw_rate": 6.0,
		"yaw_mode": "FIXED",
		"look_ahead_distance": 4.0,
		"look_ahead_speed_ref": 6.0,
		"look_ahead_rate": 4.0,
		"blend_time": 0.35,
	},
	ProfileId.COMBAT: {
		"distance": 3.8,
		"height": 1.6,
		"shoulder_offset": 0.0,
		"pitch_deg": -8.0,
		"pitch_min_deg": -60.0,
		"pitch_max_deg": 15.0,
		"fov": 62.0,
		"follow_rate": 10.0,
		"yaw_rate": 8.0,
		"yaw_mode": "FOLLOW",
		"look_ahead_distance": 0.0,
		"look_ahead_speed_ref": 6.0,
		"look_ahead_rate": 4.0,
		"blend_time": 0.25,
	},
	ProfileId.HORROR: {
		"distance": 3.2,
		"height": 1.4,
		"shoulder_offset": 0.0,
		"pitch_deg": -6.0,
		"pitch_min_deg": -60.0,
		"pitch_max_deg": 15.0,
		"fov": 58.0,
		"follow_rate": 6.0,
		"yaw_rate": 4.0,
		"yaw_mode": "FOLLOW",
		"look_ahead_distance": 0.0,
		"look_ahead_speed_ref": 6.0,
		"look_ahead_rate": 4.0,
		"blend_time": 0.50,
	},
}

var _target: Node3D = null
var _target_velocity: Vector3 = Vector3.ZERO
var _target_intent: Vector2 = Vector2.ZERO

var _profile_id: int = ProfileId.EXPLORATION
var _yaw_mode: int = YawMode.FOLLOW
var _yaw: float = 0.0
var _pitch_deg: float = -14.0

var _current: CameraProfile = null
var _blend_from: CameraProfile = null
var _blend_to: CameraProfile = null
var _blend_elapsed: float = 0.0
var _blend_duration: float = 0.0
var _blending: bool = false

var _follow_pos: Vector3 = Vector3.ZERO
var _follow_initialized: bool = false
var _last_heading: Vector3 = Vector3.FORWARD
var _look_ahead_offset: Vector3 = Vector3.ZERO

var _spring_arm: SpringArm3D = null
var _camera: Camera3D = null


func _init() -> void:
	_current = _load_profile(ProfileId.EXPLORATION)
	_blend_from = _copy_profile(_current)
	_blend_to = _copy_profile(_current)
	_pitch_deg = clampf(_current.pitch_deg, _current.pitch_min_deg, _current.pitch_max_deg)
	_yaw_mode = _parse_yaw_mode(_current.yaw_mode)


func _ready() -> void:
	_ensure_camera_nodes()
	var loaded := _load_profile(_profile_id)
	if not _blending:
		_current = loaded
		_blend_from = _copy_profile(loaded)
		_blend_to = _copy_profile(loaded)
		_pitch_deg = clampf(_current.pitch_deg, _current.pitch_min_deg, _current.pitch_max_deg)
	else:
		_blend_to = loaded
	var tuning := _get_tuning()
	if tuning != null and tuning.has_signal("reloaded"):
		if not tuning.is_connected("reloaded", Callable(self, "_on_tuning_reloaded")):
			tuning.connect("reloaded", Callable(self, "_on_tuning_reloaded"))
	_apply_camera_transform()


func set_target(target: Node3D) -> void:
	_target = target
	if _target != null:
		_follow_pos = _target.global_position if _target.is_inside_tree() else _target.position
		_follow_initialized = true
		_apply_camera_transform()
	else:
		_follow_initialized = false


func set_target_motion(velocity: Vector3, intent: Vector2) -> void:
	_target_velocity = velocity
	_target_intent = intent.limit_length(1.0)


func set_profile(id: int, blend_time: float = -1.0) -> void:
	if not ProfileId.values().has(id):
		return
	var old_id := _profile_id
	_profile_id = id
	var next_profile := _load_profile(id)
	_blend_from = _copy_profile(_current)
	_blend_from.pitch_deg = _pitch_deg
	_blend_to = next_profile

	var duration := blend_time if blend_time >= 0.0 else next_profile.blend_time
	_blend_duration = maxf(0.0, duration)
	_blend_elapsed = 0.0

	if _blend_duration <= 0.0:
		_blending = false
		_current = _copy_profile(_blend_to)
		_pitch_deg = clampf(_current.pitch_deg, _current.pitch_min_deg, _current.pitch_max_deg)
	else:
		_blending = true

	_yaw_mode = _parse_yaw_mode(next_profile.yaw_mode)
	_apply_camera_transform()
	if old_id != _profile_id:
		profile_changed.emit(old_id, _profile_id)


func get_profile_id() -> int:
	return _profile_id


func get_yaw() -> float:
	return _yaw


func get_pitch_deg() -> float:
	return _pitch_deg


func set_pitch_deg(v: float) -> void:
	_pitch_deg = clampf(v, _current.pitch_min_deg, _current.pitch_max_deg)
	_current.pitch_deg = _pitch_deg
	_blend_from.pitch_deg = _pitch_deg
	_blend_to.pitch_deg = _pitch_deg
	_apply_camera_transform()


func apply_look_delta(delta_deg: Vector2) -> void:
	if not _is_debug_look_enabled():
		return
	if _yaw_mode != YawMode.FIXED:
		_yaw = wrapf(_yaw - deg_to_rad(delta_deg.x), -PI, PI)
	set_pitch_deg(_pitch_deg + delta_deg.y)


func get_look_ray(max_distance: float = 50.0) -> Dictionary:
	var cam := get_camera()
	var origin: Vector3
	var direction: Vector3
	if cam.is_inside_tree():
		origin = cam.global_position
		direction = (-cam.global_transform.basis.z).normalized()
	else:
		var world_xform := transform
		if _spring_arm != null and cam.get_parent() == _spring_arm:
			world_xform = transform * _spring_arm.transform * cam.transform
		else:
			world_xform = transform * cam.transform
		origin = world_xform.origin
		direction = (-world_xform.basis.z).normalized()
	return {
		"origin": origin,
		"direction": direction,
		"end": origin + direction * max_distance,
	}


func get_look_ahead_offset() -> Vector3:
	return _look_ahead_offset


func toggle_yaw_mode() -> int:
	if _yaw_mode == YawMode.FOLLOW:
		_yaw_mode = YawMode.FIXED
	else:
		_yaw_mode = YawMode.FOLLOW
	return _yaw_mode


func set_yaw_mode(mode: int) -> void:
	if YawMode.values().has(mode):
		_yaw_mode = mode


func get_yaw_mode() -> int:
	return _yaw_mode


func yaw_mode_name() -> String:
	return "FIXED" if _yaw_mode == YawMode.FIXED else "FOLLOW"


func get_camera() -> Camera3D:
	_ensure_camera_nodes()
	return _camera


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	_step_blend(delta)
	_step_yaw(delta)
	_step_follow_and_look_ahead(delta)
	_apply_camera_transform()


func _step_blend(delta: float) -> void:
	if not _blending:
		return
	_blend_elapsed += delta
	var t := clampf(_blend_elapsed / maxf(_blend_duration, 0.0001), 0.0, 1.0)
	_current.distance = lerpf(_blend_from.distance, _blend_to.distance, t)
	_current.height = lerpf(_blend_from.height, _blend_to.height, t)
	_current.shoulder_offset = lerpf(_blend_from.shoulder_offset, _blend_to.shoulder_offset, t)
	_current.pitch_min_deg = lerpf(_blend_from.pitch_min_deg, _blend_to.pitch_min_deg, t)
	_current.pitch_max_deg = lerpf(_blend_from.pitch_max_deg, _blend_to.pitch_max_deg, t)
	_current.pitch_deg = lerpf(_blend_from.pitch_deg, _blend_to.pitch_deg, t)
	_current.fov = lerpf(_blend_from.fov, _blend_to.fov, t)
	_current.follow_rate = lerpf(_blend_from.follow_rate, _blend_to.follow_rate, t)
	_current.yaw_rate = lerpf(_blend_from.yaw_rate, _blend_to.yaw_rate, t)
	_current.look_ahead_distance = lerpf(_blend_from.look_ahead_distance, _blend_to.look_ahead_distance, t)
	_current.look_ahead_speed_ref = lerpf(_blend_from.look_ahead_speed_ref, _blend_to.look_ahead_speed_ref, t)
	_current.look_ahead_rate = lerpf(_blend_from.look_ahead_rate, _blend_to.look_ahead_rate, t)
	_current.blend_time = _blend_to.blend_time
	_current.profile_name = _blend_to.profile_name
	_current.yaw_mode = _blend_to.yaw_mode
	_pitch_deg = clampf(_current.pitch_deg, _current.pitch_min_deg, _current.pitch_max_deg)
	if t >= 1.0:
		_blending = false


func _step_yaw(delta: float) -> void:
	if _yaw_mode != YawMode.FOLLOW:
		return

	var horiz_vel := Vector3(_target_velocity.x, 0.0, _target_velocity.z)
	var speed := horiz_vel.length()
	var has_intent := _target_intent.length_squared() > 0.001
	var should_turn := false
	var desired_dir := Vector3.ZERO

	if has_intent:
		if -_target_intent.y > 0.15:
			should_turn = true
			if speed > 0.2:
				desired_dir = horiz_vel.normalized()
			else:
				var local_dir := Vector3(_target_intent.x, 0.0, _target_intent.y).normalized()
				desired_dir = (Basis(Vector3.UP, _yaw) * local_dir).normalized()
	elif speed > 0.5:
		var cam_fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
		if horiz_vel.dot(cam_fwd) > speed * 0.5:
			should_turn = true
			desired_dir = horiz_vel.normalized()

	if should_turn and desired_dir.length_squared() > 0.0001:
		var desired_yaw := atan2(-desired_dir.x, -desired_dir.z)
		var alpha := 1.0 - exp(-maxf(_current.yaw_rate, 0.01) * delta)
		_yaw = lerp_angle(_yaw, desired_yaw, clampf(alpha, 0.0, 1.0))


func _step_follow_and_look_ahead(delta: float) -> void:
	if _target != null:
		var target_pos := _target.global_position if _target.is_inside_tree() else _target.position
		if not _follow_initialized:
			_follow_pos = target_pos
			_follow_initialized = true
		else:
			var follow_alpha := 1.0 - exp(-maxf(_current.follow_rate, 0.01) * delta)
			_follow_pos = _follow_pos.lerp(target_pos, clampf(follow_alpha, 0.0, 1.0))

	var horiz_vel := Vector3(_target_velocity.x, 0.0, _target_velocity.z)
	var speed := horiz_vel.length()
	if speed >= 0.5:
		_last_heading = horiz_vel / speed

	var speed_ref := maxf(_current.look_ahead_speed_ref, 0.01)
	var speed_ratio := clampf(speed / speed_ref, 0.0, 1.0)
	var desired_look_ahead := _last_heading * (_current.look_ahead_distance * speed_ratio)
	var la_alpha := 1.0 - exp(-maxf(_current.look_ahead_rate, 0.01) * delta)
	_look_ahead_offset = _look_ahead_offset.lerp(desired_look_ahead, clampf(la_alpha, 0.0, 1.0))


func _apply_camera_transform() -> void:
	_ensure_camera_nodes()
	var yaw_basis := Basis(Vector3.UP, _yaw)
	var rig_basis := yaw_basis * Basis(Vector3.RIGHT, deg_to_rad(_pitch_deg))
	var focus := _follow_pos + Vector3.UP * _current.height + _look_ahead_offset + yaw_basis.x * _current.shoulder_offset

	if is_inside_tree():
		global_transform = Transform3D(rig_basis, focus)
	else:
		transform = Transform3D(rig_basis, focus)

	if _spring_arm != null:
		_spring_arm.transform = Transform3D.IDENTITY
		_spring_arm.spring_length = _current.distance
		if _camera != null and _camera.get_parent() == _spring_arm:
			if not is_inside_tree():
				_camera.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, _current.distance))
			else:
				_camera.rotation = Vector3.ZERO
	elif _camera != null:
		_camera.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, _current.distance))

	if _camera != null:
		_camera.fov = _current.fov


func _ensure_camera_nodes() -> void:
	if _camera != null and is_instance_valid(_camera):
		return
	var arm := get_node_or_null("SpringArm3D")
	if arm is SpringArm3D:
		_spring_arm = arm as SpringArm3D
		var arm_cam := _spring_arm.get_node_or_null("Camera3D")
		if arm_cam is Camera3D:
			_camera = arm_cam as Camera3D
			return
	var direct_cam := get_node_or_null("Camera3D")
	if direct_cam is Camera3D:
		_camera = direct_cam as Camera3D
		return

	_camera = Camera3D.new()
	_camera.name = "Camera3D"
	_camera.fov = _current.fov
	if _spring_arm != null:
		_spring_arm.add_child(_camera)
	else:
		add_child(_camera)


func _on_tuning_reloaded(_ok: bool) -> void:
	var updated := _load_profile(_profile_id)
	if _blending:
		_blend_to = updated
	else:
		_current = updated
		_blend_from = _copy_profile(updated)
		_blend_to = _copy_profile(updated)
		_pitch_deg = clampf(_pitch_deg, _current.pitch_min_deg, _current.pitch_max_deg)
	_apply_camera_transform()


func _load_profile(id: int) -> CameraProfile:
	var name_key := str(_PROFILE_NAMES.get(id, "exploration"))
	var base_dict: Dictionary = (_DEFAULT_PROFILES.get(id, _DEFAULT_PROFILES[ProfileId.EXPLORATION]) as Dictionary).duplicate(true)
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_dict"):
		var tuned := tuning.call("get_dict", "camera.profiles." + name_key, {}) as Dictionary
		for k in tuned.keys():
			base_dict[k] = tuned[k]
	return CameraProfile.from_dict(name_key, base_dict)


func _copy_profile(src: CameraProfile) -> CameraProfile:
	var dst := CameraProfile.new()
	dst.profile_name = src.profile_name
	dst.distance = src.distance
	dst.height = src.height
	dst.shoulder_offset = src.shoulder_offset
	dst.pitch_deg = src.pitch_deg
	dst.pitch_min_deg = src.pitch_min_deg
	dst.pitch_max_deg = src.pitch_max_deg
	dst.fov = src.fov
	dst.follow_rate = src.follow_rate
	dst.yaw_rate = src.yaw_rate
	dst.yaw_mode = src.yaw_mode
	dst.look_ahead_distance = src.look_ahead_distance
	dst.look_ahead_speed_ref = src.look_ahead_speed_ref
	dst.look_ahead_rate = src.look_ahead_rate
	dst.blend_time = src.blend_time
	return dst


func _parse_yaw_mode(mode_name: String) -> int:
	if mode_name.to_upper() == "FIXED":
		return YawMode.FIXED
	return YawMode.FOLLOW


func _is_debug_look_enabled() -> bool:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_bool"):
		return bool(tuning.call("get_bool", "camera.debug_look_enabled", false))
	return false


func _get_tuning() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/Tuning")
```

## Game/scripts/touch_input.gd
Heading: `Game/scripts/touch_input.gd`
```GDScript
class_name TouchInput
extends Node

signal move_changed(intent: Vector2)
signal swipe(direction: Vector2i)
signal action_intent(action: int)
signal camera_look(delta: Vector2)
signal touches_cleared

const _DEFAULT_VIEWPORT_WIDTH := 1612.0
const _FALLBACK_DPI_DEFAULT := 320.0

var look_channel_enabled: bool = false

var _ignore_rects: Array[Rect2] = []
var _ignored_touch_ids: Dictionary = {}

var _left_id: int = -1
var _left_origin: Vector2 = Vector2.ZERO
var _left_current: Vector2 = Vector2.ZERO

var _right_id: int = -1
var _right_start: Vector2 = Vector2.ZERO
var _right_last: Vector2 = Vector2.ZERO
var _right_start_ms: int = 0
var _right_consumed: bool = false
var _right_is_look: bool = false
var _last_swipe_ms: int = -1

var _touch_intent: Vector2 = Vector2.ZERO
var _kb_keys: Dictionary = {}
var _kb_intent: Vector2 = Vector2.ZERO
var _combined_intent: Vector2 = Vector2.ZERO


func _ready() -> void:
	_sync_from_tuning()
	var tuning := _get_tuning()
	if tuning != null and tuning.has_signal("reloaded"):
		if not tuning.is_connected("reloaded", Callable(self, "_on_tuning_reloaded")):
			tuning.connect("reloaded", Callable(self, "_on_tuning_reloaded"))
	var win := get_window()
	if win != null and not win.size_changed.is_connected(Callable(self, "clear_all_touches")):
		win.size_changed.connect(Callable(self, "clear_all_touches"))


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			clear_all_touches()


func _input(event: InputEvent) -> void:
	inject_event(event, -1)


func get_move_intent() -> Vector2:
	return _combined_intent


func clear_all_touches() -> void:
	_left_id = -1
	_left_origin = Vector2.ZERO
	_left_current = Vector2.ZERO
	_right_id = -1
	_right_start = Vector2.ZERO
	_right_last = Vector2.ZERO
	_right_start_ms = 0
	_right_consumed = false
	_right_is_look = false
	_ignored_touch_ids.clear()
	_kb_keys.clear()
	_touch_intent = Vector2.ZERO
	_kb_intent = Vector2.ZERO
	_combined_intent = Vector2.ZERO
	touches_cleared.emit()


func set_ignore_rects(rects: Array[Rect2]) -> void:
	_ignore_rects = rects.duplicate()


func clear_ignore_rects() -> void:
	_ignore_rects.clear()


func inject_event(event: InputEvent, now_ms: int = -1) -> void:
	if event == null:
		return
	var t_ms := now_ms if now_ms >= 0 else Time.get_ticks_msec()
	if event is InputEventScreenTouch:
		_handle_screen_touch(event as InputEventScreenTouch, t_ms)
	elif event is InputEventScreenDrag:
		_handle_screen_drag(event as InputEventScreenDrag, t_ms)
	elif event is InputEventKey:
		_handle_key(event as InputEventKey)


func _handle_screen_touch(ev: InputEventScreenTouch, t_ms: int) -> void:
	var idx := ev.index
	var pos := ev.position

	if ev.pressed:
		if _point_in_ignore_rects(pos):
			_ignored_touch_ids[idx] = true
			return
		_ignored_touch_ids.erase(idx)

		var half_w := _get_half_width()
		if pos.x < half_w:
			if _left_id == -1:
				_left_id = idx
				_left_origin = pos
				_left_current = pos
				_touch_intent = Vector2.ZERO
				_refresh_move_intent()
		else:
			if _right_id == -1:
				_right_id = idx
				_right_start = pos
				_right_last = pos
				_right_start_ms = t_ms
				_right_consumed = false
				_right_is_look = false
	else:
		if _ignored_touch_ids.has(idx):
			_ignored_touch_ids.erase(idx)
			return
		if idx == _left_id:
			_left_id = -1
			_touch_intent = Vector2.ZERO
			_refresh_move_intent()
		elif idx == _right_id:
			if not _right_consumed and not _right_is_look:
				_try_evaluate_swipe(pos - _right_start, t_ms)
			_right_id = -1
			_right_consumed = false
			_right_is_look = false


func _handle_screen_drag(ev: InputEventScreenDrag, t_ms: int) -> void:
	var idx := ev.index
	if _ignored_touch_ids.has(idx):
		return
	var pos := ev.position

	if idx == _left_id:
		_left_current = pos
		_update_left_stick()
	elif idx == _right_id:
		var step_delta := pos - _right_last
		_right_last = pos
		if _right_consumed:
			return
		if _right_is_look:
			if look_channel_enabled and step_delta.length_squared() > 0.0:
				camera_look.emit(step_delta)
			return

		var max_dur_ms := int(round(_get_touch_float("swipe_max_duration_s", 0.35) * 1000.0))
		var elapsed_ms := t_ms - _right_start_ms
		if elapsed_ms > max_dur_ms:
			_right_is_look = true
			if look_channel_enabled and step_delta.length_squared() > 0.0:
				camera_look.emit(step_delta)
			return

		_try_evaluate_swipe(pos - _right_start, t_ms)


func _update_left_stick() -> void:
	var scale := _get_dpi_scale()
	var deadzone := _get_touch_float("deadzone_px", 12.0) * scale
	var max_radius := maxf(_get_touch_float("max_radius_px", 110.0) * scale, deadzone + 1.0)
	var delta := _left_current - _left_origin
	var dist := delta.length()
	if dist <= deadzone:
		_touch_intent = Vector2.ZERO
	else:
		var mag := clampf((dist - deadzone) / (max_radius - deadzone), 0.0, 1.0)
		_touch_intent = (delta / dist) * mag
	_refresh_move_intent()


func _try_evaluate_swipe(total: Vector2, t_ms: int) -> bool:
	var scale := _get_dpi_scale()
	var min_dist := _get_touch_float("swipe_min_distance_px", 52.0) * scale
	var max_dur_ms := int(round(_get_touch_float("swipe_max_duration_s", 0.35) * 1000.0))
	var max_angle_deg := _get_touch_float("swipe_max_angle_deg", 32.0)
	var cooldown_ms := int(round(_get_touch_float("swipe_cooldown_s", 0.18) * 1000.0))

	if (t_ms - _right_start_ms) > max_dur_ms:
		return false
	var dist := total.length()
	if dist < min_dist:
		return false

	var dir := total / dist
	var cardinal := Vector2i.ZERO
	var angle_deg := 90.0
	if absf(dir.x) >= absf(dir.y):
		cardinal = Vector2i(1, 0) if dir.x > 0.0 else Vector2i(-1, 0)
		angle_deg = rad_to_deg(acos(clampf(absf(dir.x), 0.0, 1.0)))
	else:
		cardinal = Vector2i(0, 1) if dir.y > 0.0 else Vector2i(0, -1)
		angle_deg = rad_to_deg(acos(clampf(absf(dir.y), 0.0, 1.0)))

	if angle_deg > max_angle_deg:
		return false

	_right_consumed = true
	if _last_swipe_ms >= 0 and (t_ms - _last_swipe_ms) < cooldown_ms:
		return false

	_last_swipe_ms = t_ms
	swipe.emit(cardinal)
	action_intent.emit(_cardinal_to_action(cardinal))
	return true


func _cardinal_to_action(cardinal: Vector2i) -> int:
	if cardinal == Vector2i(0, -1):
		return Player.ActionIntent.JUMP
	if cardinal == Vector2i(0, 1):
		return Player.ActionIntent.SLIDE
	if cardinal == Vector2i(-1, 0):
		return Player.ActionIntent.DODGE_LEFT
	return Player.ActionIntent.DODGE_RIGHT


func _handle_key(ev: InputEventKey) -> void:
	var code := ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
	var pressed := ev.pressed

	match code:
		KEY_W, KEY_UP, KEY_S, KEY_DOWN, KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT:
			if pressed:
				_kb_keys[code] = true
			else:
				_kb_keys.erase(code)
			_recompute_keyboard_intent()
			return
		_:
			pass

	if pressed and not ev.echo:
		match code:
			KEY_SPACE:
				action_intent.emit(Player.ActionIntent.JUMP)
			KEY_C:
				action_intent.emit(Player.ActionIntent.SLIDE)
			KEY_Q:
				action_intent.emit(Player.ActionIntent.DODGE_LEFT)
			KEY_E:
				action_intent.emit(Player.ActionIntent.DODGE_RIGHT)


func _recompute_keyboard_intent() -> void:
	var x := 0.0
	var y := 0.0
	if _kb_keys.has(KEY_A) or _kb_keys.has(KEY_LEFT):
		x -= 1.0
	if _kb_keys.has(KEY_D) or _kb_keys.has(KEY_RIGHT):
		x += 1.0
	if _kb_keys.has(KEY_W) or _kb_keys.has(KEY_UP):
		y -= 1.0
	if _kb_keys.has(KEY_S) or _kb_keys.has(KEY_DOWN):
		y += 1.0
	_kb_intent = Vector2(x, y).limit_length(1.0)
	_refresh_move_intent()


func _refresh_move_intent() -> void:
	var next := _touch_intent if _left_id != -1 else _kb_intent
	if not next.is_equal_approx(_combined_intent):
		_combined_intent = next
		move_changed.emit(_combined_intent)


func _point_in_ignore_rects(pos: Vector2) -> bool:
	for rect in _ignore_rects:
		if rect.has_point(pos):
			return true
	return false


func _get_half_width() -> float:
	if is_inside_tree():
		var vp := get_viewport()
		if vp != null:
			var w := vp.get_visible_rect().size.x
			if w > 0.0:
				return w * 0.5
	return _DEFAULT_VIEWPORT_WIDTH * 0.5


func _get_dpi_scale() -> float:
	var fallback_dpi := _get_ui_float("fallback_dpi", _FALLBACK_DPI_DEFAULT)
	if fallback_dpi <= 0.0:
		fallback_dpi = _FALLBACK_DPI_DEFAULT
	var dpi := fallback_dpi
	if OS.has_feature("mobile") or OS.has_feature("android"):
		var reported := DisplayServer.screen_get_dpi()
		if reported > 0:
			dpi = float(reported)
	return clampf(dpi / fallback_dpi, 0.5, 2.5)


func _sync_from_tuning() -> void:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_bool"):
		look_channel_enabled = bool(tuning.call("get_bool", "touch.look_channel_enabled", false))


func _on_tuning_reloaded(_ok: bool) -> void:
	_sync_from_tuning()


func _get_tuning() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/Tuning")


func _get_touch_float(field: String, fallback: float) -> float:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", "touch." + field, fallback))
	return fallback


func _get_ui_float(field: String, fallback: float) -> float:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", "ui." + field, fallback))
	return fallback
```

## Game/scripts/gameplay_router.gd
Heading: `Game/scripts/gameplay_router.gd`
```GDScript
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

	mode_routed.emit(mode)
	return true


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
```
