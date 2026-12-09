class_name CameraRig
extends Node3D

enum ProfileId { EXPLORATION, ESCAPE, COMBAT, HORROR }
enum YawMode { FOLLOW, FIXED, MANUAL }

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
		"yaw_mode": "MANUAL",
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
		"yaw_mode": "MANUAL",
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
		"yaw_mode": "MANUAL",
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
var _yaw_mode: int = YawMode.MANUAL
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
	match _yaw_mode:
		YawMode.MANUAL:
			_yaw_mode = YawMode.FOLLOW
		YawMode.FOLLOW:
			_yaw_mode = YawMode.FIXED
		_:
			_yaw_mode = YawMode.MANUAL
	return _yaw_mode


func set_yaw_mode(mode: int) -> void:
	if YawMode.values().has(mode):
		_yaw_mode = mode


func get_yaw_mode() -> int:
	return _yaw_mode


func yaw_mode_name() -> String:
	match _yaw_mode:
		YawMode.FIXED:
			return "FIXED"
		YawMode.MANUAL:
			return "MANUAL"
		_:
			return "FOLLOW"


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
	match mode_name.to_upper():
		"FIXED":
			return YawMode.FIXED
		"MANUAL":
			return YawMode.MANUAL
		_:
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
