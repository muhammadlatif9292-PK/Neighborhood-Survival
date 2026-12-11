extends SceneTree

const ACT1_WORLD_LAB := preload("res://scenes/act1_world_lab.tscn")

var _failed: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, label: String, detail: String = "") -> void:
	if condition:
		print("PASS: %s" % label)
	else:
		_failed += 1
		push_error("FAIL: %s %s" % [label, detail])


func _run() -> void:
	var lab := ACT1_WORLD_LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	await process_frame
	await physics_frame

	var player := lab.get_node_or_null("Player") as CharacterBody3D
	var player_visual := lab.get_node_or_null("Player/PlayerVisual") as Node3D
	var camera := lab.get_node_or_null("CameraRig") as CameraRig
	var touch := lab.get_node_or_null("TouchInput") as TouchInput
	var router := lab.get_node_or_null("GameplayRouter") as GameplayRouter
	var hamad_model := lab.get_node_or_null("Player/PlayerVisual/HamadModel") as Node3D
	_check(
		player != null and player_visual != null and camera != null and touch != null and router != null,
		"act1_lab_has_bound_player_camera_and_touch_router"
	)
	_check(hamad_model != null, "hamad_model_is_instanced_in_player_visual_slot")
	if player == null or player_visual == null or camera == null or touch == null or router == null or hamad_model == null:
		_finish()
		return

	var skeleton := hamad_model.find_child("Skeleton3D", true, false) as Skeleton3D
	var animation_player := hamad_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_check(skeleton != null and skeleton.get_bone_count() >= 50, "hamad_humanoid_skeleton_loaded")
	_check(
		animation_player != null and animation_player.has_animation("Hero/Run"),
		"hamad_run_animation_is_exposed_by_role"
	)
	var placeholder_body := player_visual.get_node_or_null("BodyMesh") as MeshInstance3D
	_check(placeholder_body != null and not placeholder_body.visible, "greybox_player_visual_hidden")

	var viewport_size := root.get_visible_rect().size
	var left_origin := Vector2(viewport_size.x * 0.25, viewport_size.y * 0.5)
	var left_press := InputEventScreenTouch.new()
	left_press.index = 0
	left_press.position = left_origin
	left_press.pressed = true
	touch.inject_event(left_press)

	var left_drag := InputEventScreenDrag.new()
	left_drag.index = 0
	left_drag.position = left_origin + Vector2(0.0, -100.0)
	left_drag.relative = Vector2(0.0, -100.0)
	touch.inject_event(left_drag)

	var start_position := player.global_position
	for _i in range(36):
		await physics_frame
	_check(
		player.global_position.distance_to(start_position) > 0.1,
		"left_touch_drag_moves_act1_player",
		"start=%s end=%s" % [str(start_position), str(player.global_position)]
	)
	await process_frame
	_check(
		animation_player != null and animation_player.current_animation == "Hero/Run",
		"hamad_run_animation_plays_during_player_movement"
	)
	var hips_index := skeleton.find_bone("Hips") if skeleton != null else -1
	var hips_before := skeleton.get_bone_pose_position(hips_index) if hips_index >= 0 else Vector3.ZERO
	for _i in range(30):
		await physics_frame
	var hips_after := skeleton.get_bone_pose_position(hips_index) if hips_index >= 0 else Vector3.ZERO
	_check(
		hips_index >= 0 and Vector2(hips_after.x - hips_before.x, hips_after.z - hips_before.z).length() < 0.05,
		"hamad_run_animation_root_motion_removed"
	)
	_check(hamad_model.global_position.is_equal_approx(player.global_position), "hamad_visual_follows_player_collision_body")

	var left_release := InputEventScreenTouch.new()
	left_release.index = 0
	left_release.position = left_drag.position
	left_release.pressed = false
	touch.inject_event(left_release)

	var yaw_before := camera.get_yaw()
	var right_origin := Vector2(viewport_size.x * 0.75, viewport_size.y * 0.5)
	var right_press := InputEventScreenTouch.new()
	right_press.index = 1
	right_press.position = right_origin
	right_press.pressed = true
	touch.inject_event(right_press)

	var right_drag := InputEventScreenDrag.new()
	right_drag.index = 1
	right_drag.position = right_origin + Vector2(90.0, 0.0)
	right_drag.relative = Vector2(90.0, 0.0)
	touch.inject_event(right_drag)
	_check(not is_equal_approx(camera.get_yaw(), yaw_before), "right_touch_drag_rotates_act1_camera")

	var right_release := InputEventScreenTouch.new()
	right_release.index = 1
	right_release.position = right_drag.position
	right_release.pressed = false
	touch.inject_event(right_release)

	_finish()


func _finish() -> void:
	if _failed == 0:
		print("Act 1 touch controls: all checks passed.")
	quit(1 if _failed > 0 else 0)
