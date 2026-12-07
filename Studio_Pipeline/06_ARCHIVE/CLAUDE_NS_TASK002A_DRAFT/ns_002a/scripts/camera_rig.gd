class_name CameraRig
extends Node3D
## Chase camera. The rig follows the target position smoothly. In FOLLOW mode the yaw eases
## toward the heading, but only while the stick is pushed forward (up) and the player is
## moving fast enough. Pure sideways input never turns the camera, so strafing does not make
## you circle; forward-plus-sideways turns in an arc, which is what steering should do.
## FIXED keeps the yaw where it is. Which mode feels right is a decision for the phone test.

enum YawMode { FOLLOW, FIXED }

var target: Player
var yaw_mode: YawMode = YawMode.FOLLOW
var camera: Camera3D

var distance := 5.0
var height := 1.5
var pitch_deg := -14.0
var fov := 70.0
var far_plane := 140.0
var follow_rate := 9.0
var yaw_rate := 1.6
var yaw_min_speed := 2.0

var _arm: SpringArm3D


func _ready() -> void:
	distance = Tuning.f("camera.distance", distance)
	height = Tuning.f("camera.height", height)
	pitch_deg = Tuning.f("camera.pitch_deg", pitch_deg)
	fov = Tuning.f("camera.fov", fov)
	far_plane = Tuning.f("camera.far", far_plane)
	follow_rate = Tuning.f("camera.follow_rate", follow_rate)
	yaw_rate = Tuning.f("camera.yaw_rate", yaw_rate)
	yaw_min_speed = Tuning.f("camera.yaw_min_speed", yaw_min_speed)

	top_level = true
	_arm = SpringArm3D.new()
	_arm.spring_length = distance
	_arm.margin = 0.3
	_arm.collision_mask = 1                  # world only
	_arm.rotation_degrees.x = pitch_deg
	add_child(_arm)
	camera = Camera3D.new()
	camera.fov = fov
	camera.near = 0.1
	camera.far = far_plane
	_arm.add_child(camera)
	camera.make_current()
	if target != null:
		global_position = target.global_position + Vector3(0.0, height, 0.0)
		_arm.add_excluded_object(target.get_rid())


func _process(delta: float) -> void:
	if target == null:
		return
	var goal := target.global_position + Vector3(0.0, height, 0.0)
	global_position = global_position.lerp(goal, 1.0 - exp(-follow_rate * delta))
	if yaw_mode == YawMode.FOLLOW and target.move_input.y < -0.35:
		var hv := Vector2(target.velocity.x, target.velocity.z)
		if hv.length() >= yaw_min_speed:
			var heading := atan2(-hv.x, -hv.y)
			# Skip while momentum still carries the player toward the camera: swinging the
			# camera there would flip the stick direction under the thumb.
			var rel := absf(angle_difference(rotation.y, heading))
			if rel < deg_to_rad(120.0):
				rotation.y = lerp_angle(rotation.y, heading, 1.0 - exp(-yaw_rate * delta))


func toggle_yaw_mode() -> void:
	yaw_mode = YawMode.FIXED if yaw_mode == YawMode.FOLLOW else YawMode.FOLLOW


func yaw_mode_name() -> String:
	return YawMode.keys()[yaw_mode]
