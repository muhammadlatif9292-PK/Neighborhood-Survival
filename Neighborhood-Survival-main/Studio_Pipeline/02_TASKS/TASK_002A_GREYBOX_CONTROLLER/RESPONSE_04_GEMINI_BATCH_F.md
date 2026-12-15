# Gemini Response (RESPONSE_04_GEMINI_BATCH_F)
- URL: https://gemini.google.com/app/eeea81c99cb6834d?pli=1
- Blocks: 2

## Game/tests/tuning_schema_test.gd
Heading: `Game/tests/tuning_schema_test.gd`
```GDScript
extends SceneTree

const TuningScript := preload("res://scripts/tuning.gd")

const REQUIRED_PLAYER_KEYS := [
	"player.run_speed",
	"player.sprint_speed",
	"player.accel",
	"player.decel",
	"player.air_accel",
	"player.turn_rate",
	"player.jump_velocity",
	"player.gravity",
	"player.coyote_time",
	"player.jump_buffer_time",
	"player.slide_speed",
	"player.slide_duration",
	"player.slide_cooldown",
	"player.slide_min_speed",
	"player.dodge_speed",
	"player.dodge_duration",
	"player.dodge_cooldown",
	"player.stagger_default",
	"player.stagger_drag",
	"player.idle_speed_threshold",
	"player.sprint_enter_intent",
	"player.sprint_exit_intent",
]

const REQUIRED_TOUCH_KEYS := [
	"touch.deadzone_px",
	"touch.max_radius_px",
	"touch.swipe_min_distance_px",
	"touch.swipe_max_duration_s",
	"touch.swipe_max_angle_deg",
	"touch.swipe_cooldown_s",
	"touch.look_channel_enabled",
]

const CAMERA_PROFILES := ["exploration", "escape", "combat", "horror"]

const CAMERA_PROFILE_FIELDS := [
	"distance",
	"height",
	"shoulder_offset",
	"pitch_deg",
	"pitch_min_deg",
	"pitch_max_deg",
	"fov",
	"follow_rate",
	"yaw_rate",
	"yaw_mode",
	"look_ahead_distance",
	"look_ahead_speed_ref",
	"look_ahead_rate",
	"blend_time",
]

const MODE_NAMES := ["exploration", "escape", "combat", "horror"]

const MODE_FIELDS := [
	"speed_mult",
	"sprint_enabled",
	"jump_enabled",
	"slide_enabled",
	"dodge_enabled",
]

const REQUIRED_OTHER_KEYS := [
	"camera.debug_look_enabled",
	"escape.forward_speed",
	"escape.lateral_speed",
	"escape.half_width",
	"ui.min_touch_dp",
	"ui.cutout_margin_dp",
	"ui.fallback_dpi",
	"ui.watermark_alpha",
	"perf.frame_budget_ms",
	"perf.test_duration_s",
	"perf.hitch_ms",
	"system.default_res_height",
]

var _passed: int = 0
var _failed: int = 0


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


func _run_tests() -> void:
	await process_frame

	var tuning: Node = root.get_node_or_null("Tuning")
	_check(tuning != null, "autoload_tuning_present")
	if tuning == null:
		_finish()
		return

	var is_loaded: bool = bool(tuning.get("loaded"))
	var schema_ver: int = int(tuning.get("schema_version"))
	var sha_str: String = str(tuning.get("last_sha256"))
	var issues: PackedStringArray = tuning.call("validate")

	_check(is_loaded, "tuning_loaded_from_file", "loaded=%s issues=%s" % [str(is_loaded), str(issues)])
	_check(schema_ver == 2, "tuning_schema_version_is_2", "got=%d" % schema_ver)
	_check(issues.is_empty(), "tuning_validate_zero_issues", "issues=%s" % str(issues))
	_check(sha_str.length() == 64, "tuning_sha256_recorded", "len=%d" % sha_str.length())

	var all_keys: Array[String] = []
	for k in REQUIRED_PLAYER_KEYS:
		all_keys.append(k)
	for k in REQUIRED_TOUCH_KEYS:
		all_keys.append(k)
	for k in REQUIRED_OTHER_KEYS:
		all_keys.append(k)
	for prof in CAMERA_PROFILES:
		for field in CAMERA_PROFILE_FIELDS:
			all_keys.append("camera.profiles.%s.%s" % [prof, field])
	for m in MODE_NAMES:
		for field in MODE_FIELDS:
			all_keys.append("modes.%s.%s" % [m, field])

	var missing_keys: PackedStringArray = PackedStringArray()
	var missing_sources: PackedStringArray = PackedStringArray()
	var missing_units: PackedStringArray = PackedStringArray()

	for key in all_keys:
		var exists: bool = bool(tuning.call("has_key", key))
		if not exists:
			missing_keys.append(key)
			continue
		var src: String = str(tuning.call("source_of", key)).strip_edges()
		var unit: String = str(tuning.call("unit_of", key)).strip_edges()
		if src.is_empty():
			missing_sources.append(key)
		if unit.is_empty():
			missing_units.append(key)

	_check(missing_keys.is_empty(), "all_required_schema_keys_present", "missing=%s" % str(missing_keys))
	_check(missing_sources.is_empty(), "all_required_keys_have_non_empty_source", "missing=%s" % str(missing_sources))
	_check(missing_units.is_empty(), "all_required_keys_have_non_empty_unit", "missing=%s" % str(missing_units))

	var snap: Dictionary = tuning.call("snapshot")
	_check(snap.size() >= all_keys.size(), "snapshot_contains_all_flattened_keys", "snap=%d expected>=%d" % [snap.size(), all_keys.size()])

	_check(is_equal_approx(float(tuning.call("get_float", "player.run_speed", 0.0)), 5.5), "value_player_run_speed_5_5")
	_check(is_equal_approx(float(tuning.call("get_float", "escape.half_width", 0.0)), 7.0), "value_escape_half_width_7_0")
	_check(int(tuning.call("get_int", "system.default_res_height", 0)) == 576, "value_system_default_res_height_576")
	_check(not bool(tuning.call("get_bool", "modes.horror.sprint_enabled", true)), "value_horror_sprint_disabled")
	_check(str(tuning.call("get_str", "camera.profiles.escape.yaw_mode", "")) == "FIXED", "value_escape_yaw_mode_fixed")
	_check(is_equal_approx(float(tuning.call("get_float", "camera.profiles.escape.look_ahead_distance", 0.0)), 4.0), "value_escape_look_ahead_4_0")
	_check(not bool(tuning.call("get_bool", "touch.look_channel_enabled", true)), "value_touch_look_channel_false")
	_check(not bool(tuning.call("get_bool", "camera.debug_look_enabled", true)), "value_camera_debug_look_false")

	var esc_dict: Dictionary = tuning.call("get_dict", "camera.profiles.escape", {})
	_check(esc_dict.has("fov") and is_equal_approx(float(esc_dict["fov"]), 75.0), "get_dict_camera_profile_escape_fov_75")

	_test_legacy_and_recovery_on_temp_instance()
	_finish()


func _test_legacy_and_recovery_on_temp_instance() -> void:
	var temp: Node = TuningScript.new()
	_check(not bool(temp.get("loaded")), "temp_tuning_starts_unloaded_with_defaults")
	_check(is_equal_approx(float(temp.call("get_float", "player.run_speed", -1.0)), 5.5), "temp_tuning_defaults_run_speed_5_5")
	_check(int(temp.call("get_int", "system.default_res_height", -1)) == 576, "temp_tuning_defaults_res_576")

	var legacy_dist: float = float(temp.call("get_float", "camera.exploration.distance", -1.0))
	_check(is_equal_approx(legacy_dist, 5.0), "legacy_flat_camera_key_fallback_reads_profile", "got=%.2f" % legacy_dist)
	var legacy_has: bool = bool(temp.call("has_key", "camera.escape.fov"))
	_check(legacy_has, "legacy_flat_camera_has_key_true")

	var legacy_root := {
		"schema_version": 2,
		"camera": {
			"exploration": {
				"distance": {
					"value": 6.5,
					"min": 1.0,
					"max": 15.0,
					"unit": "m",
					"source": "LEGACY_TEST",
					"status": "TEST",
				}
			}
		}
	}
	var out_vals: Dictionary = {}
	var out_meta: Dictionary = {}
	var flat_issues := PackedStringArray()
	temp.call("_flatten_root", legacy_root, out_vals, out_meta, flat_issues)
	_check(
		out_vals.has("camera.profiles.exploration.distance") and is_equal_approx(float(out_vals["camera.profiles.exploration.distance"]), 6.5),
		"legacy_flat_camera_section_flattens_to_profiles"
	)

	var invalid_vals: Dictionary = {
		"player.run_speed": -10.0,
		"player.sprint_enter_intent": 0.6,
		"player.sprint_exit_intent": 0.8,
		"camera.profiles.escape.yaw_mode": "INVALID_MODE",
		"touch.look_channel_enabled": "not_a_bool",
	}
	var invalid_meta: Dictionary = {}
	var val_issues := PackedStringArray()
	temp.call("_validate_parsed", invalid_vals, invalid_meta, val_issues)
	_check(val_issues.size() >= 4, "invalid_values_rejected_by_validator", "issues=%s" % str(val_issues))

	var sim_issues := PackedStringArray(["json_parse_error:line_1:unexpected_token"])
	var ok_after_err: bool = bool(temp.call("_finalize_reload", sim_issues))
	_check(not ok_after_err and not bool(temp.get("loaded")), "invalid_json_recovery_marks_unloaded")
	_check(is_equal_approx(float(temp.call("get_float", "player.jump_velocity", -1.0)), 6.2), "invalid_json_recovery_preserves_in_code_defaults")
	temp.free()


func _finish() -> void:
	var total := _passed + _failed
	print("TUNING_SCHEMA_TEST SUMMARY: %d/%d passed (%d failed)" % [_passed, total, _failed])
	quit(0 if _failed == 0 else 1)
```

## Game/tests/headless_test.gd
Heading: `Game/tests/headless_test.gd`
```GDScript
extends SceneTree

const PlayerScript := preload("res://scripts/player.gd")
const CameraRigScript := preload("res://scripts/camera_rig.gd")
const TouchInputScript := preload("res://scripts/touch_input.gd")
const RouterScript := preload("res://scripts/gameplay_router.gd")
const ConstraintScript := preload("res://resources/movement_constraint.gd")
const BuildInfoScript := preload("res://scripts/build_info.gd")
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

	# 4. camera_look suppressed when look_channel_enabled == false, emits on slow right drag when true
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
	touch_input.set("look_channel_enabled", false)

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
	player.call("teleport", Vector3(0.0, 0.1, 14.0), 0.0)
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

	# SLIDING preempts SPRINTING
	var slide_ok: bool = bool(player.call("request_action", PlayerScript.ActionIntent.SLIDE))
	await _pump_physics(2)
	_check(slide_ok and int(player.call("get_locomotion_state")) == PlayerScript.LocomotionState.SLIDING, "23_player_state_sliding_preempts_sprint")
	await _pump_physics(40)

	# DODGING preempts MOVING/SPRINTING
	player.call("teleport", Vector3(0.0, 0.1, 14.0), 0.0)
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

	player.call("teleport", Vector3(0.0, 0.1, 14.0), 0.0)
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
	camera.call("set_profile", CameraRigScript.ProfileId.EXPLORATION, 0.0)
	camera.call("set_yaw_mode", CameraRigScript.YawMode.FOLLOW)
	await _pump_physics(6)

	var half_w: float = float(tuning.call("get_float", "escape.half_width", 7.0))
	router.call("set_mode", PlayerScript.GameplayMode.ESCAPE)
	_check(int(camera.call("get_yaw_mode")) == CameraRigScript.YawMode.FIXED, "34_escape_enforces_fixed_yaw_mode")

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

	var yaw_before: float = float(camera.call("get_yaw"))
	var pitch_before: float = float(camera.call("get_pitch_deg"))
	camera.call("apply_look_delta", Vector2(25.0, 10.0))
	_check(
		is_equal_approx(float(camera.call("get_yaw")), yaw_before)
		and is_equal_approx(float(camera.call("get_pitch_deg")), pitch_before),
		"43_camera_apply_look_delta_ignored_when_debug_look_disabled"
	)

	# 9. SafeAreaLayout & DebugOverlay: 8 buttons >= 96x96, non-overlapping in safe rect, RES presets, watermark
	await _pump_process(2)
	var btns: Array[Button] = overlay.call("get_buttons")
	var safe_rect: Rect2 = safe_layout.call("get_safe_rect")
	_check(btns.size() == 8, "44_debug_overlay_has_8_buttons", "count=%d" % btns.size())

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
	_check(ov_ignore_rects.size() >= 8, "47_overlay_ignore_rects_populated", "count=%d" % ov_ignore_rects.size())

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

	# SwipeTest 50-swipe harness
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
```
