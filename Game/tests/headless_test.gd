extends SceneTree

const PlayerScript := preload("res://scripts/player.gd")
const CameraRigScript := preload("res://scripts/camera_rig.gd")
const TouchInputScript := preload("res://scripts/touch_input.gd")
const RouterScript := preload("res://scripts/gameplay_router.gd")
const ConstraintScript := preload("res://resources/movement_constraint.gd")
const BuildInfoScript := preload("res://scripts/build_info.gd")
const CombatDebugPanelScript := preload("res://scripts/combat/combat_debug_panel.gd")
const MainScene := preload("res://scenes/main.tscn")

var _passed: int = 0
var _failed: int = 0
var _sim_ms: int = 10000


func _initialize() -> void:
	call_deferred("_run_tests")


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("PASS: %s" % label)
	else:
		_failed += 1
		if detail.is_empty():
			print("FAIL: %s" % label)
		else:
			print("FAIL: %s (%s)" % [label, detail])


func _next_ms(step_ms: int = 300) -> int:
	var wall := Time.get_ticks_msec()
	if _sim_ms < wall:
		_sim_ms = wall
	_sim_ms += step_ms
	return _sim_ms


func _pump_physics(ticks: int) -> void:
	for _i in range(ticks):
		await physics_frame


func _pump_process(frames: int) -> void:
	for _i in range(frames):
		await process_frame


func _make_touch(index: int, pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos
	ev.pressed = pressed
	return ev


func _make_drag(index: int, pos: Vector2, rel: Vector2 = Vector2.ZERO) -> InputEventScreenDrag:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = pos
	ev.relative = rel
	return ev


func _inject_swipe(touch_input: Node, start_pos: Vector2, dir_angle_rad: float, dist_px: float, duration_ms: int, index: int = 1) -> void:
	var t0 := _next_ms(300)
	var end_pos := start_pos + Vector2(cos(dir_angle_rad), sin(dir_angle_rad)) * dist_px
	touch_input.call("inject_event", _make_touch(index, start_pos, true), t0)
	touch_input.call("inject_event", _make_drag(index, end_pos, end_pos - start_pos), t0 + duration_ms)
	touch_input.call("inject_event", _make_touch(index, end_pos, false), t0 + duration_ms + 20)


func _run_tests() -> void:
	await _pump_process(2)
	_sim_ms = Time.get_ticks_msec() + 1000

	# 1. Autoloads present and Tuning loaded
	var tuning: Node = root.get_node_or_null("Tuning")
	var perf: Node = root.get_node_or_null("Perf")
	_check(tuning != null and bool(tuning.get("loaded")), "01_autoload_tuning_loaded")
	_check(perf != null, "02_autoload_perf_present")
	if tuning == null or perf == null:
		_finish()
		return

	# 2. Instantiate main.tscn into root as current_scene
	var main_node: Node = MainScene.instantiate()
	root.add_child(main_node)
	current_scene = main_node
	await _pump_process(3)
	await _pump_physics(15)

	var player: Node = main_node.call("get_player")
	var camera: Node = main_node.call("get_camera_rig")
	var touch_input: Node = main_node.call("get_touch_input")
	var router: Node = main_node.call("get_router")
	var safe_layout: Node = main_node.call("get_safe_layout")
	var overlay: Node = main_node.call("get_debug_overlay")
	var swipe_test: Node = main_node.call("get_swipe_test")
	var subvp: SubViewport = main_node.call("get_subviewport")

	_check(
		player != null and camera != null and touch_input != null and router != null and safe_layout != null and overlay != null and swipe_test != null and subvp != null,
		"03_main_scene_systems_instantiated"
	)
	if player == null or camera == null or touch_input == null or router == null or safe_layout == null or overlay == null or swipe_test == null or subvp == null:
		_finish()
		return

	# 3. TouchInput two-thumb isolation, 100/100 swipes with +/-20 deg jitter, slow/diagonal/ignore rect rules
	var vp_size: Vector2 = root.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		vp_size = Vector2(1612.0, 720.0)
	var half_x := vp_size.x * 0.5
	var left_origin := Vector2(half_x * 0.4, vp_size.y * 0.72)
	var right_origin := Vector2(half_x * 1.5, vp_size.y * 0.72)

	var captured_swipes: Array[Vector2i] = []
	var captured_actions: Array[int] = []
	var captured_looks: Array[Vector2] = []
	var touches_cleared_count: Array[int] = [0]
	var move_events_count: Array[int] = [0]

	var on_swipe := func(d: Vector2i) -> void:
		captured_swipes.append(d)
	var on_action := func(a: int) -> void:
		captured_actions.append(a)
	var on_look := func(delta: Vector2) -> void:
		captured_looks.append(delta)
	var on_cleared := func() -> void:
		touches_cleared_count[0] += 1
	var on_move := func(_v: Vector2) -> void:
		move_events_count[0] += 1

	touch_input.connect("swipe", on_swipe)
	touch_input.connect("action_intent", on_action)
	touch_input.connect("camera_look", on_look)
	touch_input.connect("touches_cleared", on_cleared)
	touch_input.connect("move_changed", on_move)

	# Pause router during raw TouchInput tests so player does not move into walls
	router.set_physics_process(false)

	var t_left := _next_ms(300)
	touch_input.call("inject_event", _make_touch(0, left_origin, true), t_left)
	touch_input.call("inject_event", _make_drag(0, left_origin + Vector2(0.0, -90.0), Vector2(0.0, -90.0)), t_left + 10)
	var steer_intent: Vector2 = touch_input.call("get_move_intent")
	_check(steer_intent.y < -0.5 and absf(steer_intent.x) < 0.05, "04_touch_left_relative_stick_steers", "intent=%s" % str(steer_intent))

	# Free-mode default: right drag orbits camera immediately with ZERO swipes and non-inverted Y
	captured_swipes.clear()
	captured_looks.clear()
	touch_input.call("set_escape_swipes_enabled", false)
	touch_input.set("look_channel_enabled", true)
	var t_free_lk := _next_ms(300)
	touch_input.call("inject_event", _make_touch(1, right_origin, true), t_free_lk)
	touch_input.call("inject_event", _make_drag(1, right_origin + Vector2(30.0, -40.0), Vector2(30.0, -40.0)), t_free_lk + 40)
	touch_input.call("inject_event", _make_touch(1, right_origin + Vector2(30.0, -40.0), false), t_free_lk + 70)
	_check(
		captured_swipes.is_empty() and captured_looks.size() >= 1 and captured_looks[0].x > 0.0 and captured_looks[0].y > 0.0,
		"58_free_mode_right_drag_orbits_without_swipes",
		"swipes=%d looks=%s" % [captured_swipes.size(), str(captured_looks)]
	)

	# Enable escape swipes specifically for Escape swipe recognition & jitter calibration tests
	touch_input.call("set_escape_swipes_enabled", true)

	var cardinal_angles := [-PI * 0.5, PI * 0.5, PI, 0.0]
	var cardinal_vecs: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242002
	var swipe_hits := 0
	for i in range(100):
		var c_idx := i % 4
		var jitter := deg_to_rad(rng.randf_range(-20.0, 20.0))
		captured_swipes.clear()
		_inject_swipe(touch_input, right_origin, cardinal_angles[c_idx] + jitter, 96.0, 60, 1)
		if captured_swipes.size() == 1 and captured_swipes[0] == cardinal_vecs[c_idx]:
			swipe_hits += 1
	_check(swipe_hits == 100, "05_touch_two_thumb_100_of_100_swipes_with_jitter", "hits=%d/100" % swipe_hits)

	var left_still_active: Vector2 = touch_input.call("get_move_intent")
	_check(left_still_active.y < -0.5, "06_touch_left_thumb_unaffected_by_right_swipes", "intent=%s" % str(left_still_active))
	touch_input.call("inject_event", _make_touch(0, left_origin + Vector2(0.0, -90.0), false), _next_ms(300))

	# Slow drag (> 350ms) rejected as swipe
	captured_swipes.clear()
	_inject_swipe(touch_input, right_origin, 0.0, 110.0, 480, 1)
	_check(captured_swipes.is_empty(), "07_touch_slow_drag_rejected_as_swipe")

	# Diagonal drag (45 deg > 32 deg max angle) rejected as swipe
	captured_swipes.clear()
	_inject_swipe(touch_input, right_origin, deg_to_rad(45.0), 110.0, 60, 1)
	_check(captured_swipes.is_empty(), "08_touch_diagonal_drag_rejected_as_swipe")

	# Ignore rects: touch starting inside rejected; touch starting outside and dragging across continues
	var saved_ignore_rects: Array[Rect2] = overlay.call("get_ignore_rects")
	var test_ignore := Rect2(Vector2(right_origin.x - 40.0, right_origin.y - 40.0), Vector2(80.0, 80.0))
	var cutout_ignore := Rect2(Vector2(left_origin.x - 30.0, left_origin.y - 30.0), Vector2(60.0, 60.0))
	var custom_rects: Array[Rect2] = [test_ignore, cutout_ignore]
	touch_input.call("set_ignore_rects", custom_rects)

	captured_swipes.clear()
	_inject_swipe(touch_input, right_origin, 0.0, 110.0, 60, 1)
	_check(captured_swipes.is_empty(), "09_touch_start_inside_ignore_rect_rejected")

	var t_cut := _next_ms(300)
	touch_input.call("inject_event", _make_touch(0, left_origin, true), t_cut)
	touch_input.call("inject_event", _make_drag(0, left_origin + Vector2(80.0, 0.0), Vector2(80.0, 0.0)), t_cut + 20)
	_check((touch_input.call("get_move_intent") as Vector2).is_equal_approx(Vector2.ZERO), "10_touch_start_inside_cutout_rect_rejected")
	touch_input.call("inject_event", _make_touch(0, left_origin + Vector2(80.0, 0.0), false), t_cut + 40)

	# Touch starting OUTSIDE ignore rect and dragging ACROSS it continues uninterrupted
	var outside_left := left_origin + Vector2(-90.0, 0.0)
	var t_cross := _next_ms(300)
	touch_input.call("inject_event", _make_touch(0, outside_left, true), t_cross)
	touch_input.call("inject_event", _make_drag(0, left_origin, Vector2(90.0, 0.0)), t_cross + 20)
	var cross_intent: Vector2 = touch_input.call("get_move_intent")
	_check(cross_intent.x > 0.5, "11_touch_drag_across_ignore_rect_continues", "intent=%s" % str(cross_intent))
	touch_input.call("inject_event", _make_touch(0, left_origin, false), t_cross + 40)

	touch_input.call("set_ignore_rects", saved_ignore_rects)
	touch_input.call("set_escape_swipes_enabled", false)

	# 4. camera_look suppressed when look_channel_enabled == false, emits on right drag when true
	touch_input.set("look_channel_enabled", false)
	captured_looks.clear()
	var t_lk1 := _next_ms(300)
	touch_input.call("inject_event", _make_touch(1, right_origin, true), t_lk1)
	touch_input.call("inject_event", _make_drag(1, right_origin + Vector2(12.0, 4.0), Vector2(12.0, 4.0)), t_lk1 + 420)
	touch_input.call("inject_event", _make_drag(1, right_origin + Vector2(28.0, 6.0), Vector2(16.0, 2.0)), t_lk1 + 460)
	touch_input.call("inject_event", _make_touch(1, right_origin + Vector2(28.0, 6.0), false), t_lk1 + 500)
	_check(captured_looks.is_empty(), "12_touch_camera_look_suppressed_when_disabled")

	touch_input.set("look_channel_enabled", true)
	captured_looks.clear()
	var t_lk2 := _next_ms(300)
	touch_input.call("inject_event", _make_touch(1, right_origin, true), t_lk2)
	touch_input.call("inject_event", _make_drag(1, right_origin + Vector2(12.0, 4.0), Vector2(12.0, 4.0)), t_lk2 + 420)
	touch_input.call("inject_event", _make_drag(1, right_origin + Vector2(28.0, 6.0), Vector2(16.0, 2.0)), t_lk2 + 460)
	touch_input.call("inject_event", _make_touch(1, right_origin + Vector2(28.0, 6.0), false), t_lk2 + 500)
	_check(captured_looks.size() >= 1, "13_touch_camera_look_emits_when_enabled", "count=%d" % captured_looks.size())
	touch_input.set("look_channel_enabled", true)

	# 5. clear_all_touches() + NOTIFICATION_APPLICATION_FOCUS_OUT
	var t_clr := _next_ms(300)
	touch_input.call("inject_event", _make_touch(0, left_origin, true), t_clr)
	touch_input.call("inject_event", _make_drag(0, left_origin + Vector2(80.0, 0.0), Vector2(80.0, 0.0)), t_clr + 20)
	touch_input.call("inject_event", _make_touch(1, right_origin, true), t_clr + 25)

	touches_cleared_count[0] = 0
	move_events_count[0] = 0
	captured_actions.clear()
	captured_swipes.clear()
	touch_input.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)

	_check((touch_input.call("get_move_intent") as Vector2).is_equal_approx(Vector2.ZERO), "14_focus_out_resets_move_intent_zero")
	_check(touches_cleared_count[0] == 1, "15_focus_out_emits_touches_cleared_once", "count=%d" % touches_cleared_count[0])
	_check(move_events_count[0] == 0 and captured_actions.is_empty() and captured_swipes.is_empty(), "16_focus_out_emits_no_move_or_action_events")

	# Stale releases after clear_all_touches must be ignored cleanly
	touch_input.call("inject_event", _make_touch(0, left_origin + Vector2(80.0, 0.0), false), _next_ms(100))
	touch_input.call("inject_event", _make_touch(1, right_origin + Vector2(120.0, 0.0), false), _next_ms(100))
	_check(captured_swipes.is_empty() and captured_actions.is_empty() and move_events_count[0] == 0, "17_stale_releases_ignored_after_clear")

	# Disconnect temporary touch spies before gameplay tests
	touch_input.disconnect("swipe", on_swipe)
	touch_input.disconnect("action_intent", on_action)
	touch_input.disconnect("camera_look", on_look)
	touch_input.disconnect("touches_cleared", on_cleared)
	touch_input.disconnect("move_changed", on_move)

	# 6. Player LocomotionState priority, try_vault(), stagger preemption & recovery, modes & action_rejected
	var rejected_reasons: Array[StringName] = []
	var on_rejected := func(_act: int, reason: StringName) -> void:
		rejected_reasons.append(reason)
	player.connect("action_rejected", on_rejected)

	player.call("clear_movement_constraint")
	player.call("set_gameplay_mode", PlayerScript.GameplayMode.EXPLORATION)
	player.call("teleport", Vector3(0.0, 0.1, 3.0), 0.0)
	player.call("set_move_intent", Vector2.ZERO, 0.0)
	await _pump_physics(12)

	_check(bool(player.call("is_grounded")), "18_player_grounded_on_floor")
	_check(int(player.call("get_locomotion_state")) == PlayerScript.LocomotionState.IDLE, "19_player_state_idle_when_stopped")
	_check(not bool(player.call("try_vault")), "20_player_try_vault_returns_false_in_002a")

	# MOVING (below sprint_enter_intent 0.85)
	player.call("set_move_intent", Vector2(0.0, -0.5), 0.0)
	await _pump_physics(25)
	_check(int(player.call("get_locomotion_state")) == PlayerScript.LocomotionState.MOVING, "21_player_state_moving_at_half_intent")

	# SPRINTING (intent >= 0.85)
	player.call("set_move_intent", Vector2(0.0, -1.0), 0.0)
	await _pump_physics(30)
	_check(int(player.call("get_locomotion_state")) == PlayerScript.LocomotionState.SPRINTING, "22_player_state_sprinting_at_full_intent")

	# SLIDING preempts SPRINTING + visibly squashes & tilts PlayerVisual
	var slide_ok: bool = bool(player.call("request_action", PlayerScript.ActionIntent.SLIDE))
	await _pump_physics(2)
	_check(slide_ok and int(player.call("get_locomotion_state")) == PlayerScript.LocomotionState.SLIDING, "23_player_state_sliding_preempts_sprint")
	await _pump_physics(8)
	var p_vis: Node3D = player.get_node_or_null("PlayerVisual") as Node3D
	_check(
		p_vis != null and p_vis.scale.y < 0.72 and p_vis.rotation.x > 0.25,
		"59_player_visual_squashes_and_tilts_on_slide",
		"scale=%s rot=%s" % [str(p_vis.scale if p_vis else Vector3.ZERO), str(p_vis.rotation if p_vis else Vector3.ZERO)]
	)
	await _pump_physics(34)

	# DODGING preempts MOVING/SPRINTING
	player.call("teleport", Vector3(0.0, 0.1, 3.0), 0.0)
	await _pump_physics(6)
	var dodge_ok: bool = bool(player.call("request_action", PlayerScript.ActionIntent.DODGE_LEFT))
	await _pump_physics(2)
	_check(dodge_ok and int(player.call("get_locomotion_state")) == PlayerScript.LocomotionState.DODGING, "24_player_state_dodging")

	# STAGGERED preempts DODGING and rejects actions
	rejected_reasons.clear()
	var stag_ok: bool = bool(player.call("apply_stagger", 0.30, Vector3.ZERO))
	await _pump_physics(2)
	_check(stag_ok and bool(player.call("is_staggered")), "25_player_stagger_active")
	_check(int(player.call("get_locomotion_state")) == PlayerScript.LocomotionState.STAGGERED, "26_player_stagger_preempts_dodge")
	var jump_while_staggered: bool = bool(player.call("request_action", PlayerScript.ActionIntent.JUMP))
	_check(not jump_while_staggered and rejected_reasons.has(&"staggered"), "27_player_action_rejected_while_staggered")
	await _pump_physics(26)
	_check(not bool(player.call("is_staggered")), "28_player_stagger_recovers")

	# AIRBORNE via JUMP
	player.call("set_move_intent", Vector2.ZERO, 0.0)
	await _pump_physics(8)
	var jump_ok: bool = bool(player.call("request_action", PlayerScript.ActionIntent.JUMP))
	await _pump_physics(3)
	_check(jump_ok and int(player.call("get_locomotion_state")) == PlayerScript.LocomotionState.AIRBORNE, "29_player_state_airborne_on_jump")
	await _pump_physics(50)

	# Mode switching across all 4 modes + HORROR disables sprint + mode_disabled action_rejected
	var modes_ok := (
		bool(player.call("set_gameplay_mode", PlayerScript.GameplayMode.COMBAT))
		and bool(player.call("set_gameplay_mode", PlayerScript.GameplayMode.HORROR))
	)
	_check(modes_ok and int(player.call("get_gameplay_mode")) == PlayerScript.GameplayMode.HORROR, "30_player_mode_switch_combat_and_horror")

	player.call("teleport", Vector3(0.0, 0.1, 3.0), 0.0)
	player.call("set_move_intent", Vector2(0.0, -1.0), 0.0)
	await _pump_physics(35)
	_check(int(player.call("get_locomotion_state")) == PlayerScript.LocomotionState.MOVING, "31_horror_mode_disables_sprint")

	# Verify mode_disabled emits action_rejected when a mode flag disables an action
	var tuning_vals: Dictionary = tuning.get("_values")
	var orig_horror_slide: bool = bool(tuning_vals.get("modes.horror.slide_enabled", true))
	tuning_vals["modes.horror.slide_enabled"] = false
	rejected_reasons.clear()
	var horror_slide_ok: bool = bool(player.call("request_action", PlayerScript.ActionIntent.SLIDE))
	tuning_vals["modes.horror.slide_enabled"] = orig_horror_slide
	_check(not horror_slide_ok and rejected_reasons.has(&"mode_disabled"), "32_mode_disabled_action_emits_action_rejected")

	player.disconnect("action_rejected", on_rejected)
	player.call("set_move_intent", Vector2.ZERO, 0.0)
	player.call("set_gameplay_mode", PlayerScript.GameplayMode.EXPLORATION)

	# 7. Dynamic MovementConstraint + GameplayRouter ESCAPE enter/exit
	var default_c := ConstraintScript.new()
	_check(not default_c.use_lateral_bounds and not default_c.lock_heading, "33_movement_constraint_unbounded_by_default")

	router.set_physics_process(true)
	touch_input.call("clear_all_touches")
	player.call("teleport", Vector3(0.0, 0.1, -18.0), 0.0)
	camera.set("_yaw", 0.0)
	camera.call("set_profile", CameraRigScript.ProfileId.EXPLORATION, 0.0)
	_check(int(camera.call("get_yaw_mode")) == CameraRigScript.YawMode.MANUAL, "60_exploration_defaults_to_manual_yaw_mode")

	# Verify left-stick diagonal steering in MANUAL never rotates camera yaw
	var yaw_manual_before: float = float(camera.call("get_yaw"))
	var t_man_l := _next_ms(300)
	touch_input.call("inject_event", _make_touch(0, left_origin, true), t_man_l)
	touch_input.call("inject_event", _make_drag(0, left_origin + Vector2(90.0, -90.0), Vector2(90.0, -90.0)), t_man_l + 10)
	await _pump_physics(20)
	touch_input.call("clear_all_touches")
	_check(
		absf(float(camera.call("get_yaw")) - yaw_manual_before) < 0.001,
		"61_left_stick_never_rotates_camera_in_manual_mode",
		"before=%.4f after=%.4f" % [yaw_manual_before, float(camera.call("get_yaw"))]
	)

	camera.call("set_yaw_mode", CameraRigScript.YawMode.FOLLOW)
	await _pump_physics(6)

	var half_w: float = float(tuning.call("get_float", "escape.half_width", 7.0))
	router.call("set_mode", PlayerScript.GameplayMode.ESCAPE)
	_check(int(camera.call("get_yaw_mode")) == CameraRigScript.YawMode.FIXED, "34_escape_enforces_fixed_yaw_mode")
	_check(bool(touch_input.get("escape_swipes_enabled")) and not bool(touch_input.get("look_channel_enabled")), "62_escape_mode_enables_swipes_and_disables_look")

	# Steer full right during ESCAPE auto-run along clear corridor (-Z)
	var t_esc_r := _next_ms(300)
	touch_input.call("inject_event", _make_touch(0, left_origin, true), t_esc_r)
	touch_input.call("inject_event", _make_drag(0, left_origin + Vector2(120.0, 0.0), Vector2(120.0, 0.0)), t_esc_r + 10)
	await _pump_physics(110)

	var pos_right: Vector3 = (player as Node3D).global_position
	var la_escape: Vector3 = camera.call("get_look_ahead_offset")
	_check(pos_right.z < -25.0, "35_escape_auto_runs_forward", "z=%.2f" % pos_right.z)
	_check(pos_right.x <= half_w + 0.05 and pos_right.x > 5.0, "36_escape_clamps_positive_lateral_bound", "x=%.2f half_w=%.2f" % [pos_right.x, half_w])
	_check(la_escape.length() > 2.5 and la_escape.z < -2.5, "37_escape_look_ahead_moves_toward_4m", "la=%s" % str(la_escape))

	# Steer full left to check negative lateral bound
	touch_input.call("inject_event", _make_drag(0, left_origin + Vector2(-120.0, 0.0), Vector2(-240.0, 0.0)), _next_ms(100))
	await _pump_physics(190)
	var pos_left: Vector3 = (player as Node3D).global_position
	_check(pos_left.x >= -half_w - 0.05 and pos_left.x < -5.0, "38_escape_clamps_negative_lateral_bound", "x=%.2f half_w=%.2f" % [pos_left.x, half_w])
	touch_input.call("clear_all_touches")

	# Leave ESCAPE -> clears constraint & restores prior YawMode (FOLLOW)
	router.call("set_mode", PlayerScript.GameplayMode.EXPLORATION)
	_check(int(camera.call("get_yaw_mode")) == CameraRigScript.YawMode.FOLLOW, "39_leaving_escape_restores_prior_yaw_mode")

	# Verify constraint cleared: in wide south plaza (z = 15), steering right passes +half_width
	player.call("teleport", Vector3(0.0, 0.1, 15.0), 0.0)
	await _pump_physics(5)
	var t_free := _next_ms(300)
	touch_input.call("inject_event", _make_touch(0, left_origin, true), t_free)
	touch_input.call("inject_event", _make_drag(0, left_origin + Vector2(120.0, 0.0), Vector2(120.0, 0.0)), t_free + 10)
	await _pump_physics(110)
	var pos_free: Vector3 = (player as Node3D).global_position
	touch_input.call("clear_all_touches")
	_check(pos_free.x > half_w + 0.5, "40_leaving_escape_clears_lateral_constraint", "x=%.2f" % pos_free.x)

	# 8. CameraRig smooth blending, look ray, debug_look guard
	var cam3d: Camera3D = camera.call("get_camera")
	camera.call("set_profile", CameraRigScript.ProfileId.EXPLORATION, 0.0)
	await _pump_physics(2)
	var fov_start := cam3d.fov
	camera.call("set_profile", CameraRigScript.ProfileId.HORROR, 0.5)
	await _pump_physics(2)
	var fov_mid := cam3d.fov
	await _pump_physics(38)
	var fov_end := cam3d.fov
	_check(
		is_equal_approx(fov_start, 70.0) and fov_mid < 69.9 and fov_mid > 58.1 and absf(fov_end - 58.0) < 0.2,
		"41_camera_profile_blends_smoothly_without_snapping",
		"start=%.2f mid=%.2f end=%.2f" % [fov_start, fov_mid, fov_end]
	)

	var look_ray: Dictionary = camera.call("get_look_ray", 50.0)
	var ray_dir: Vector3 = look_ray.get("direction", Vector3.ZERO)
	var ray_origin: Vector3 = look_ray.get("origin", Vector3.ZERO)
	var ray_end: Vector3 = look_ray.get("end", Vector3.ZERO)
	_check(
		look_ray.has("origin") and look_ray.has("direction") and look_ray.has("end")
		and absf(ray_dir.length() - 1.0) < 0.001
		and absf(ray_origin.distance_to(ray_end) - 50.0) < 0.05,
		"42_camera_get_look_ray_normalized_and_50m"
	)

	var yaw_enabled_before: float = float(camera.call("get_yaw"))
	var pitch_enabled_before: float = float(camera.call("get_pitch_deg"))
	camera.call("apply_look_delta", Vector2(25.0, 10.0))
	var yaw_enabled_after: float = float(camera.call("get_yaw"))
	var pitch_enabled_after: float = float(camera.call("get_pitch_deg"))
	_check(
		absf(yaw_enabled_after - yaw_enabled_before) > 0.1 and pitch_enabled_after > pitch_enabled_before,
		"63_camera_apply_look_delta_rotates_yaw_and_pitch_when_enabled",
		"yaw=%.2f->%.2f pitch=%.2f->%.2f" % [yaw_enabled_before, yaw_enabled_after, pitch_enabled_before, pitch_enabled_after]
	)

	var orig_debug_look: bool = bool(tuning_vals.get("camera.debug_look_enabled", true))
	tuning_vals["camera.debug_look_enabled"] = false
	var yaw_before: float = float(camera.call("get_yaw"))
	var pitch_before: float = float(camera.call("get_pitch_deg"))
	camera.call("apply_look_delta", Vector2(25.0, 10.0))
	_check(
		is_equal_approx(float(camera.call("get_yaw")), yaw_before)
		and is_equal_approx(float(camera.call("get_pitch_deg")), pitch_before),
		"43_camera_apply_look_delta_ignored_when_debug_look_disabled"
	)
	tuning_vals["camera.debug_look_enabled"] = orig_debug_look

	# 9. SafeAreaLayout & DebugOverlay: 9 buttons >= 96x96, non-overlapping in safe rect, RES presets, watermark
	await _pump_process(2)
	var btns: Array[Button] = overlay.call("get_buttons")
	var safe_rect: Rect2 = safe_layout.call("get_safe_rect")
	_check(btns.size() == 9, "44_debug_overlay_has_9_buttons", "count=%d" % btns.size())

	var all_min_96 := true
	var all_inside_safe := true
	var any_overlap := false
	var btn_rects: Array[Rect2] = []
	for b in btns:
		var r := b.get_global_rect()
		btn_rects.append(r)
		if b.custom_minimum_size.x < 96.0 or b.custom_minimum_size.y < 96.0 or r.size.x < 96.0 or r.size.y < 96.0:
			all_min_96 = false
		var padded_safe := safe_rect.grow(1.0)
		if not padded_safe.encloses(r):
			all_inside_safe = false
	for i in range(btn_rects.size()):
		for j in range(i + 1, btn_rects.size()):
			if btn_rects[i].intersects(btn_rects[j]):
				any_overlap = true

	_check(all_min_96, "45_overlay_all_buttons_at_least_96x96")
	_check(all_inside_safe and not any_overlap, "46_overlay_buttons_non_overlapping_inside_safe_rect")

	var ov_ignore_rects: Array[Rect2] = overlay.call("get_ignore_rects")
	_check(ov_ignore_rects.size() >= 9, "47_overlay_ignore_rects_populated", "count=%d" % ov_ignore_rects.size())

	var fight_btn: Button = overlay.call("get_button", "fight")
	router.call("set_mode", PlayerScript.GameplayMode.EXPLORATION)
	var locked_label: String = fight_btn.text if fight_btn != null else ""
	router.call("set_mode", PlayerScript.GameplayMode.ESCAPE)
	overlay.call("_update_button_labels")
	var ready_label: String = fight_btn.text if fight_btn != null else ""
	var fight_actions: Array[StringName] = []
	var on_fight_req := func(act: StringName) -> void:
		fight_actions.append(act)
	overlay.connect("action_requested", on_fight_req)
	if fight_btn != null:
		fight_btn.pressed.emit()
	overlay.disconnect("action_requested", on_fight_req)
	router.call("set_mode", PlayerScript.GameplayMode.EXPLORATION)
	_check(
		fight_btn != null and locked_label.contains("LOCKED") and ready_label.contains("READY") and fight_actions.has(&"fight"),
		"65_debug_overlay_fight_button_status_and_action",
		"locked=%s ready=%s actions=%s" % [locked_label, ready_label, str(fight_actions)]
	)

	# Cycle RES preset button through all 4 heights [576 -> 432 -> 324 -> 720 -> 576]
	var res_btn: Button = overlay.call("get_button", "res")
	var seen_heights: Array[int] = [subvp.size.y]
	var overlay_btns_stable := true
	for _step in range(4):
		res_btn.pressed.emit()
		await _pump_process(2)
		seen_heights.append(subvp.size.y)
		for b in btns:
			if b.get_global_rect().size.x < 96.0 or b.get_global_rect().size.y < 96.0:
				overlay_btns_stable = false
	var all_res_seen := seen_heights.has(720) and seen_heights.has(576) and seen_heights.has(432) and seen_heights.has(324)
	_check(all_res_seen, "48_res_cycling_updates_subviewport_across_4_presets", "seen=%s" % str(seen_heights))
	_check(overlay_btns_stable, "49_res_cycling_does_not_shrink_native_overlay_buttons")

	var build_info: RefCounted = BuildInfoScript.new()
	var wm_label: Label = overlay.call("get_watermark_label")
	_check(
		bool(build_info.call("should_show_watermark")) and wm_label != null and wm_label.visible and not wm_label.text.is_empty(),
		"50_build_info_watermark_visible_on_private_dev"
	)

	# 9B. Batch 005A-2 Mode-switch touch clearing & Batch 005A-3 Multi-owner HUD ignore-rect registry
	router.set_physics_process(true)
	router.call("set_mode", PlayerScript.GameplayMode.EXPLORATION)
	touch_input.call("unregister_ignore_rects", &"default")
	touch_input.call("clear_all_touches")

	var ms_cleared: Array[int] = [0]
	var ms_looks: Array[Vector2] = []
	var ms_swipes: Array[Vector2i] = []
	var ms_actions: Array[int] = []
	var on_ms_cleared := func() -> void:
		ms_cleared[0] += 1
	var on_ms_look := func(delta: Vector2) -> void:
		ms_looks.append(delta)
	var on_ms_swipe := func(d: Vector2i) -> void:
		ms_swipes.append(d)
	var on_ms_action := func(a: int) -> void:
		ms_actions.append(a)

	touch_input.connect("touches_cleared", on_ms_cleared)
	touch_input.connect("camera_look", on_ms_look)
	touch_input.connect("swipe", on_ms_swipe)
	touch_input.connect("action_intent", on_ms_action)

	# Test 66: EXPLORATION -> ESCAPE clears active left+right touches & blocks stale drags/releases
	var t_m1 := _next_ms(300)
	touch_input.call("inject_event", _make_touch(0, left_origin, true), t_m1)
	touch_input.call("inject_event", _make_drag(0, left_origin + Vector2(0.0, -90.0), Vector2(0.0, -90.0)), t_m1 + 10)
	touch_input.call("inject_event", _make_touch(1, right_origin, true), t_m1 + 15)
	touch_input.call("inject_event", _make_drag(1, right_origin + Vector2(24.0, -16.0), Vector2(24.0, -16.0)), t_m1 + 25)
	var pre_m1_move: bool = (touch_input.call("get_move_intent") as Vector2).length() > 0.5
	var pre_m1_look: bool = ms_looks.size() >= 1

	ms_cleared[0] = 0
	ms_looks.clear()
	ms_swipes.clear()
	ms_actions.clear()
	router.call("set_mode", PlayerScript.GameplayMode.ESCAPE)
	var post_m1_zero: bool = (touch_input.call("get_move_intent") as Vector2).is_equal_approx(Vector2.ZERO)
	# Inject stale drags/releases for pre-switch indices 0 and 1
	touch_input.call("inject_event", _make_drag(0, left_origin + Vector2(95.0, -90.0), Vector2(95.0, 0.0)), t_m1 + 45)
	touch_input.call("inject_event", _make_touch(0, left_origin + Vector2(95.0, -90.0), false), t_m1 + 55)
	touch_input.call("inject_event", _make_drag(1, right_origin + Vector2(24.0, -130.0), Vector2(0.0, -114.0)), t_m1 + 60)
	touch_input.call("inject_event", _make_touch(1, right_origin + Vector2(24.0, -130.0), false), t_m1 + 70)
	_check(
		pre_m1_move and pre_m1_look and ms_cleared[0] == 1 and post_m1_zero
		and (touch_input.call("get_move_intent") as Vector2).is_equal_approx(Vector2.ZERO)
		and ms_looks.is_empty() and ms_swipes.is_empty() and ms_actions.is_empty(),
		"66_mode_switch_exploration_to_escape_clears_active_touches_and_blocks_stale_drags",
		"cleared=%d looks=%d swipes=%d actions=%d intent=%s" % [ms_cleared[0], ms_looks.size(), ms_swipes.size(), ms_actions.size(), str(touch_input.call("get_move_intent"))]
	)

	# Test 67: ESCAPE -> EXPLORATION clears in-flight swipe & left stick, restores Free look cleanly
	var t_m2 := _next_ms(300)
	touch_input.call("inject_event", _make_touch(0, left_origin, true), t_m2)
	touch_input.call("inject_event", _make_drag(0, left_origin + Vector2(90.0, 0.0), Vector2(90.0, 0.0)), t_m2 + 10)
	touch_input.call("inject_event", _make_touch(1, right_origin, true), t_m2 + 15)
	touch_input.call("inject_event", _make_drag(1, right_origin + Vector2(0.0, -20.0), Vector2(0.0, -20.0)), t_m2 + 25)
	var pre_m2_move: bool = (touch_input.call("get_move_intent") as Vector2).x > 0.5

	ms_cleared[0] = 0
	ms_looks.clear()
	ms_swipes.clear()
	ms_actions.clear()
	router.call("set_mode", PlayerScript.GameplayMode.EXPLORATION)
	touch_input.call("inject_event", _make_drag(1, right_origin + Vector2(0.0, -130.0), Vector2(0.0, -110.0)), t_m2 + 45)
	touch_input.call("inject_event", _make_touch(1, right_origin + Vector2(0.0, -130.0), false), t_m2 + 55)
	touch_input.call("inject_event", _make_drag(0, left_origin + Vector2(120.0, 0.0), Vector2(30.0, 0.0)), t_m2 + 60)
	touch_input.call("inject_event", _make_touch(0, left_origin + Vector2(120.0, 0.0), false), t_m2 + 70)
	_check(
		pre_m2_move and ms_cleared[0] == 1
		and (touch_input.call("get_move_intent") as Vector2).is_equal_approx(Vector2.ZERO)
		and ms_looks.is_empty() and ms_swipes.is_empty() and ms_actions.is_empty()
		and bool(touch_input.get("look_channel_enabled")) and not bool(touch_input.get("escape_swipes_enabled")),
		"67_mode_switch_escape_to_exploration_clears_inflight_swipe_and_restores_look",
		"cleared=%d looks=%d swipes=%d actions=%d" % [ms_cleared[0], ms_looks.size(), ms_swipes.size(), ms_actions.size()]
	)

	# Test 68: No-op set_mode(same_mode) preserves active left thumb without spurious clear
	var t_noop := _next_ms(300)
	touch_input.call("inject_event", _make_touch(0, left_origin, true), t_noop)
	touch_input.call("inject_event", _make_drag(0, left_origin + Vector2(0.0, -90.0), Vector2(0.0, -90.0)), t_noop + 10)
	ms_cleared[0] = 0
	router.call("set_mode", PlayerScript.GameplayMode.EXPLORATION)
	var noop_ok: bool = ms_cleared[0] == 0 and (touch_input.call("get_move_intent") as Vector2).y < -0.5
	touch_input.call("inject_event", _make_touch(0, left_origin + Vector2(0.0, -90.0), false), t_noop + 30)
	_check(noop_ok, "68_mode_switch_same_mode_noop_preserves_active_touch", "cleared=%d" % ms_cleared[0])

	# Test 69: Post-switch fresh inputs retain Free Mode look (0 swipes) and Escape Mode 4-way swipes (0 look)
	ms_looks.clear()
	ms_swipes.clear()
	var t_post_free := _next_ms(300)
	touch_input.call("inject_event", _make_touch(1, right_origin, true), t_post_free)
	touch_input.call("inject_event", _make_drag(1, right_origin + Vector2(40.0, -24.0), Vector2(40.0, -24.0)), t_post_free + 30)
	touch_input.call("inject_event", _make_touch(1, right_origin + Vector2(40.0, -24.0), false), t_post_free + 50)
	var post_free_ok: bool = ms_looks.size() >= 1 and ms_swipes.is_empty()

	router.call("set_mode", PlayerScript.GameplayMode.ESCAPE)
	ms_looks.clear()
	ms_swipes.clear()
	_inject_swipe(touch_input, right_origin, -PI * 0.5, 96.0, 60, 1)
	_inject_swipe(touch_input, right_origin, PI * 0.5, 96.0, 60, 1)
	_inject_swipe(touch_input, right_origin, PI, 96.0, 60, 1)
	_inject_swipe(touch_input, right_origin, 0.0, 96.0, 60, 1)
	var post_esc_ok: bool = ms_looks.is_empty() and ms_swipes.size() == 4
	router.call("set_mode", PlayerScript.GameplayMode.EXPLORATION)
	_check(post_free_ok and post_esc_ok, "69_post_mode_switch_controls_preserve_free_look_and_escape_swipes", "free=%s esc=%s swipes=%d" % [str(post_free_ok), str(post_esc_ok), ms_swipes.size()])

	# Test 70: Keyed multi-owner HUD ignore-rectangle registry independent register/update/unregister
	var reg_a1: Array[Rect2] = [Rect2(Vector2(20.0, 500.0), Vector2(60.0, 60.0))]
	var reg_a2: Array[Rect2] = [Rect2(Vector2(20.0, 500.0), Vector2(60.0, 60.0)), Rect2(Vector2(100.0, 500.0), Vector2(60.0, 60.0))]
	var reg_b1: Array[Rect2] = [Rect2(Vector2(1400.0, 500.0), Vector2(80.0, 80.0))]
	touch_input.call("register_ignore_rects", &"test_hud_a", reg_a1)
	touch_input.call("register_ignore_rects", &"test_hud_b", reg_b1)
	var reg_both_ok: bool = (
		bool(touch_input.call("has_ignore_rect_owner", &"debug_overlay"))
		and (touch_input.call("get_ignore_rects_for_owner", &"test_hud_a") as Array).size() == 1
		and (touch_input.call("get_ignore_rects_for_owner", &"test_hud_b") as Array).size() == 1
	)
	touch_input.call("register_ignore_rects", &"test_hud_a", reg_a2)
	var upd_a_ok: bool = (
		(touch_input.call("get_ignore_rects_for_owner", &"test_hud_a") as Array).size() == 2
		and (touch_input.call("get_ignore_rects_for_owner", &"test_hud_b") as Array).size() == 1
		and bool(touch_input.call("has_ignore_rect_owner", &"debug_overlay"))
	)
	touch_input.call("unregister_ignore_rects", &"test_hud_a")
	var unreg_a_ok: bool = (
		not bool(touch_input.call("has_ignore_rect_owner", &"test_hud_a"))
		and (touch_input.call("get_ignore_rects_for_owner", &"test_hud_b") as Array).size() == 1
		and bool(touch_input.call("has_ignore_rect_owner", &"debug_overlay"))
	)
	# Legacy default-owner API must not erase unrelated named owners (test_hud_b still registered here)
	var merged_before_legacy_70: int = (touch_input.call("get_all_ignore_rects") as Array).size()
	var legacy_rect := Rect2(Vector2(700.0, 500.0), Vector2(50.0, 50.0))
	var legacy_rects: Array[Rect2] = [legacy_rect]
	touch_input.call("set_ignore_rects", legacy_rects)
	var legacy_reg_ok: bool = (
		bool(touch_input.call("has_ignore_rect_owner", &"default"))
		and bool(touch_input.call("has_ignore_rect_owner", &"test_hud_b"))
		and bool(touch_input.call("has_ignore_rect_owner", &"debug_overlay"))
		and (touch_input.call("get_all_ignore_rects") as Array).has(legacy_rect)
		and (touch_input.call("get_all_ignore_rects") as Array).size() == merged_before_legacy_70 + 1
	)
	var overlay_rect_count_70: int = (touch_input.call("get_ignore_rects_for_owner", &"debug_overlay") as Array).size()
	touch_input.call("clear_ignore_rects")
	var merged_after_clear_70: Array = touch_input.call("get_all_ignore_rects")
	var legacy_clear_ok: bool = (
		not bool(touch_input.call("has_ignore_rect_owner", &"default"))
		and bool(touch_input.call("has_ignore_rect_owner", &"test_hud_b"))
		and bool(touch_input.call("has_ignore_rect_owner", &"debug_overlay"))
		and (touch_input.call("get_ignore_rects_for_owner", &"test_hud_b") as Array).size() == 1
		and (touch_input.call("get_ignore_rects_for_owner", &"debug_overlay") as Array).size() == overlay_rect_count_70
		and not merged_after_clear_70.has(legacy_rect)
		and merged_after_clear_70.size() == merged_before_legacy_70
	)
	touch_input.call("unregister_ignore_rects", &"test_hud_b")
	_check(
		reg_both_ok and upd_a_ok and unreg_a_ok and legacy_reg_ok and legacy_clear_ok,
		"70_multi_owner_registry_independent_register_update_unregister",
		"both=%s upd=%s unreg=%s legacy_reg=%s legacy_clear=%s" % [str(reg_both_ok), str(upd_a_ok), str(unreg_a_ok), str(legacy_reg_ok), str(legacy_clear_ok)]
	)

	# Test 71: DebugOverlay + CombatDebugPanel coexist without erasing each other
	var combat_layer := CanvasLayer.new()
	combat_layer.name = "TestCombatHudLayer"
	var combat_panel: Control = CombatDebugPanelScript.new()
	combat_panel.name = "TestCombatDebugPanel"
	combat_layer.add_child(combat_panel)
	main_node.add_child(combat_layer)
	await _pump_process(2)
	combat_panel.call("bind_touch_input", touch_input)
	await _pump_process(2)
	overlay.call("_sync_ignore_rects")
	var ov_count_71: int = (touch_input.call("get_ignore_rects_for_owner", &"debug_overlay") as Array).size()
	var cp_count_71: int = (touch_input.call("get_ignore_rects_for_owner", &"combat_debug_panel") as Array).size()
	_check(
		ov_count_71 >= 9 and cp_count_71 == 5,
		"71_debug_overlay_and_combat_panel_coexist_without_erasing_each_other",
		"overlay=%d combat_panel=%d" % [ov_count_71, cp_count_71]
	)

	# Test 72: CombatDebugPanel visibility & resize refresh registration cleanly
	combat_panel.visible = false
	await _pump_process(1)
	var hidden_ok: bool = (
		not bool(touch_input.call("has_ignore_rect_owner", &"combat_debug_panel"))
		and bool(touch_input.call("has_ignore_rect_owner", &"debug_overlay"))
	)
	combat_panel.visible = true
	combat_panel.notification(Control.NOTIFICATION_RESIZED)
	await _pump_process(2)
	var shown_ok: bool = (touch_input.call("get_ignore_rects_for_owner", &"combat_debug_panel") as Array).size() == 5
	_check(hidden_ok and shown_ok, "72_combat_panel_layout_and_visibility_refresh_registered_rects", "hidden=%s shown=%s" % [str(hidden_ok), str(shown_ok)])

	# Test 73: Contextual HUD button rects block movement & camera touch stealing without disturbing other HUDs
	var ctx_left_pt := Vector2(half_x * 0.45, vp_size.y * 0.52)
	var ctx_right_pt := Vector2(half_x * 1.45, vp_size.y * 0.52)
	var ctx_rects: Array[Rect2] = [
		Rect2(ctx_left_pt - Vector2(48.0, 48.0), Vector2(96.0, 96.0)),
		Rect2(ctx_right_pt - Vector2(48.0, 48.0), Vector2(96.0, 96.0)),
	]
	touch_input.call("register_ignore_rects", &"context_interact_hud", ctx_rects)
	ms_looks.clear()
	var t_ctx := _next_ms(300)
	touch_input.call("inject_event", _make_touch(0, ctx_left_pt, true), t_ctx)
	touch_input.call("inject_event", _make_drag(0, ctx_left_pt + Vector2(90.0, 0.0), Vector2(90.0, 0.0)), t_ctx + 20)
	var ctx_blocks_move: bool = (touch_input.call("get_move_intent") as Vector2).is_equal_approx(Vector2.ZERO)
	touch_input.call("inject_event", _make_touch(0, ctx_left_pt + Vector2(90.0, 0.0), false), t_ctx + 30)

	touch_input.call("inject_event", _make_touch(1, ctx_right_pt, true), t_ctx + 40)
	touch_input.call("inject_event", _make_drag(1, ctx_right_pt + Vector2(40.0, -20.0), Vector2(40.0, -20.0)), t_ctx + 60)
	var ctx_blocks_look: bool = ms_looks.is_empty()
	touch_input.call("inject_event", _make_touch(1, ctx_right_pt + Vector2(40.0, -20.0), false), t_ctx + 70)

	touch_input.call("unregister_ignore_rects", &"context_interact_hud")
	var t_after_ctx := _next_ms(300)
	touch_input.call("inject_event", _make_touch(1, ctx_right_pt, true), t_after_ctx)
	touch_input.call("inject_event", _make_drag(1, ctx_right_pt + Vector2(40.0, -20.0), Vector2(40.0, -20.0)), t_after_ctx + 20)
	touch_input.call("inject_event", _make_touch(1, ctx_right_pt + Vector2(40.0, -20.0), false), t_after_ctx + 30)
	var look_restored_after_unreg: bool = ms_looks.size() >= 1
	_check(
		ctx_blocks_move and ctx_blocks_look and look_restored_after_unreg
		and bool(touch_input.call("has_ignore_rect_owner", &"debug_overlay"))
		and bool(touch_input.call("has_ignore_rect_owner", &"combat_debug_panel")),
		"73_contextual_hud_rects_block_movement_and_camera_stealing"
	)

	# Test 74: CombatDebugPanel _exit_tree unregisters cleanly while preserving DebugOverlay
	main_node.remove_child(combat_layer)
	combat_layer.free()
	await _pump_process(1)
	_check(
		not bool(touch_input.call("has_ignore_rect_owner", &"combat_debug_panel"))
		and bool(touch_input.call("has_ignore_rect_owner", &"debug_overlay")),
		"74_combat_panel_exit_tree_unregisters_while_preserving_debug_overlay"
	)

	touch_input.disconnect("touches_cleared", on_ms_cleared)
	touch_input.disconnect("camera_look", on_ms_look)
	touch_input.disconnect("swipe", on_ms_swipe)
	touch_input.disconnect("action_intent", on_ms_action)
	touch_input.call("clear_all_touches")

	# 10. Perf session + SwipeTest 50-swipe harness + RELOAD autoload survival
	perf.call("start_session")
	_check(bool(perf.call("is_logging")), "51_perf_session_started")
	await _pump_process(5)
	perf.call("mark", "headless_checkpoint")
	var perf_avg: float = float(perf.call("avg_ms"))
	var perf_p95: float = float(perf.call("p95_ms"))
	var perf_over: float = float(perf.call("over_budget_fraction"))
	var perf_verdict: String = str(perf.call("verdict"))
	perf.call("stop_session")
	_check(
		not bool(perf.call("is_logging"))
		and perf_avg >= 0.0 and perf_p95 >= 0.0 and perf_over >= 0.0 and perf_over <= 1.0
		and (perf_verdict == "PASS" or perf_verdict == "WARN" or perf_verdict == "FAIL"),
		"52_perf_metrics_and_verdict_valid",
		"avg=%.2f p95=%.2f verdict=%s" % [perf_avg, perf_p95, perf_verdict]
	)

	# SwipeTest 50-swipe harness (must run cleanly even while in EXPLORATION mode via override)
	router.call("set_mode", PlayerScript.GameplayMode.EXPLORATION)
	swipe_test.call("start_test", 50)
	_check(bool(swipe_test.call("is_running")), "53_swipe_test_started")
	for _t in range(50):
		if not bool(swipe_test.call("is_running")):
			break
		var expected_dir: Vector2i = swipe_test.call("get_current_expected_direction")
		var ang := 0.0
		if expected_dir == Vector2i(0, -1):
			ang = -PI * 0.5
		elif expected_dir == Vector2i(0, 1):
			ang = PI * 0.5
		elif expected_dir == Vector2i(-1, 0):
			ang = PI
		_inject_swipe(touch_input, right_origin, ang, 96.0, 60, 1)
	var sw_summary: Dictionary = swipe_test.call("get_last_summary")
	var sw_passed: int = int(sw_summary.get("passed", 0))
	var sw_total: int = int(sw_summary.get("total", 0))
	_check(not bool(swipe_test.call("is_running")) and sw_total == 50 and sw_passed >= 47, "54_swipe_test_50_harness_passes_ge_47", "passed=%d/%d" % [sw_passed, sw_total])
	_check(not bool(touch_input.call("is_escape_swipes_active")), "64_swipe_test_finish_restores_free_mode_look")

	# RELOAD preserves /root/Perf autoload and completes reload check
	var reloads_before: int = int(perf.call("get_reload_count"))
	var reload_btn: Button = overlay.call("get_button", "reload")
	reload_btn.pressed.emit()
	await _pump_process(5)
	var perf_after: Node = root.get_node_or_null("Perf")
	var reloads_after: int = int(perf_after.call("get_reload_count")) if perf_after != null else -1
	_check(
		perf_after != null and perf_after == perf and reloads_after >= reloads_before + 1 and not bool(perf_after.call("is_reload_pending")),
		"55_reload_preserves_perf_autoload_and_completes_check",
		"before=%d after=%d" % [reloads_before, reloads_after]
	)

	# 11. Source grep verification of res://scripts/player.gd
	var player_src_file := FileAccess.open("res://scripts/player.gd", FileAccess.READ)
	var player_src := player_src_file.get_as_text() if player_src_file != null else ""
	if player_src_file != null:
		player_src_file.close()
	_check(not player_src.is_empty(), "56_player_gd_source_readable")

	var forbidden := [
		"TouchInput",
		"CameraRig",
		"Camera3D",
		"weapon",
		"chunk",
		"hitbox",
		"hurtbox",
		"damage",
		"enemy",
		"zombie",
		"inventory",
		"combat",
	]
	var found_forbidden: PackedStringArray = PackedStringArray()
	for token in forbidden:
		if player_src.contains(token):
			found_forbidden.append(token)
	_check(found_forbidden.is_empty(), "57_player_gd_zero_forbidden_identifiers", "found=%s" % str(found_forbidden))

	_finish()


func _finish() -> void:
	var total := _passed + _failed
	print("HEADLESS_TEST SUMMARY: %d/%d passed (%d failed)" % [_passed, total, _failed])
	quit(0 if _failed == 0 else 1)
