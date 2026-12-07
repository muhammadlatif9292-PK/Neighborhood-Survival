extends SceneTree
## Headless checks for Task 002a. Run from the project folder:
##   godot --headless --path . --import          (once, builds the class cache)
##   godot --headless --path . --fixed-fps 60 -s res://tests/headless_test.gd
## It injects real InputEventScreenTouch / InputEventScreenDrag events and measures what
## the player and TouchInput do. It does NOT measure rendering, frame rate or feel: that
## is what the phone run is for.

var _fails := 0
var _checks := 0
var _jumped := 0
var _slid := 0
var _dodges: Array[int] = []
var _swipes: Array[Vector2i] = []
# Untyped on purpose: when a "-s" script is compiled, autoloads do not exist yet, so naming the
# game's class_name types here would compile those scripts too early and fail on "Tuning".
var main
var player
var touch
var sub


func _initialize() -> void:
	# The headless window is 64x64. The game runs inside a 1280x576 SubViewport (the phone's
	# landscape layout) and events are pushed straight into it, which also makes them
	# synchronous, so OS.delay_msec() really delays between touch-down and drag.
	Engine.max_fps = 0
	create_timer(240.0).timeout.connect(func() -> void:
		print("TIMEOUT: test did not finish")
		quit(2))
	sub = SubViewport.new()
	sub.size = Vector2i(1280, 576)
	sub.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(sub)
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	sub.add_child(main)
	await _run()


func _run() -> void:
	await _frames(5)
	player = main.player
	touch = main.touch
	Engine.max_fps = 0
	player.jumped.connect(func() -> void: _jumped += 1)
	player.slide_started.connect(func() -> void: _slid += 1)
	player.dodge_started.connect(func(d: int) -> void: _dodges.append(d))
	touch.swipe.connect(func(d: Vector2i) -> void: _swipes.append(d))

	var vp: Vector2 = Vector2(sub.size)
	print("viewport: ", vp)

	_check("scene built: player, rig, touch, logger, overlay",
		player != null and main.rig != null and touch != null and main.logger != null and main.overlay != null)
	_check("tuning.json loaded from file", root.get_node("Tuning").loaded)
	_check("player placeholder visual is inside the PlayerVisual slot",
		player.get_node("PlayerVisual").get_child_count() >= 1)

	# Land on the floor first.
	await _frames(90)
	_check("player standing on the floor", player.is_on_floor())
	_check("player idle without input (speed < 0.1 m/s)", player.speed_xz < 0.1)

	# 1. Steering: left thumb, drag right, hold. Camera yaw is 0 so +x stick = +x world.
	var steer_origin := Vector2(200, 400)
	_touch(0, steer_origin, true)
	_drag(0, steer_origin + Vector2(vp.x * 0.075 * 0.6, 0))   # 60% of the radius
	await _frames(45)
	var mv: Vector2 = touch.get_move_vector()
	_check("steer vector points right (x > 0.3, |y| < 0.05), got %s" % mv, mv.x > 0.3 and absf(mv.y) < 0.05)
	_check("player moving right at run-ish speed (got %.2f m/s)" % player.speed_xz, player.speed_xz > 2.0 and player.velocity.x > 1.5)
	var x_before: float = player.global_position.x
	await _frames(30)
	_check("player position advanced along +x (%.2f -> %.2f)" % [x_before, player.global_position.x], player.global_position.x > x_before + 1.0)

	var yaw_sideways: float = main.rig.rotation.y
	_check("pure sideways steering does not turn the camera (yaw %.1f deg)" % rad_to_deg(yaw_sideways), absf(yaw_sideways) < 0.02)

	# 1b. Forward-plus-right steering turns the camera toward the heading (an arc).
	_drag(0, steer_origin + Vector2(vp.x * 0.075 * 0.5, -vp.x * 0.075 * 0.8))
	await _frames(90)
	var yaw_arc: float = main.rig.rotation.y
	_check("forward-right steering turns the camera right (yaw %.1f deg)" % rad_to_deg(yaw_arc), yaw_arc < -0.1)
	_drag(0, steer_origin + Vector2(vp.x * 0.075 * 0.6, 0))
	await _frames(10)

	# 2. Two thumbs: while steering, swipe up with the right thumb. Steering must survive it.
	var swipe_origin := Vector2(vp.x * 0.75, 400)
	_touch(1, swipe_origin, true)
	_drag(1, swipe_origin + Vector2(0, -(vp.x * 0.045 + 20)))
	await _frames(3)
	_touch(1, swipe_origin + Vector2(0, -(vp.x * 0.045 + 20)), false)
	await _frames(20)
	_check("swipe up read while steering (swipes so far: %s)" % [_swipes], _swipes.size() == 1 and _swipes[0] == Vector2i(0, -1))
	_check("jump fired", _jumped == 1)
	_check("steering survived the swipe (stick still active)", touch.is_steering() and touch.get_move_vector().x > 0.3)

	# 3. Slide, then dodges, while moving.
	await _frames(60)                       # land
	_swipe(1, swipe_origin, Vector2i(0, 1))
	await _frames(5)
	_check("swipe down starts slide while moving", _slid == 1 and player.state_name() == "SLIDE")
	await _frames(50)                       # 0.6 s slide + margin
	_check("slide ended, collider restored", player.state_name() == "MOVE")
	_swipe(1, swipe_origin, Vector2i(-1, 0))
	await _frames(5)
	_check("swipe left starts dodge -1", _dodges.size() == 1 and _dodges[0] == -1)
	await _frames(40)
	_swipe(1, swipe_origin, Vector2i(1, 0))
	await _frames(5)
	_check("swipe right starts dodge +1", _dodges.size() == 2 and _dodges[1] == 1)

	# 4. Release the steer thumb: stops.
	await _frames(40)
	_touch(0, steer_origin + Vector2(vp.x * 0.075 * 0.6, 0), false)
	await _frames(40)
	_check("released thumb stops the player (%.2f m/s)" % player.speed_xz, player.speed_xz < 0.2 and not touch.is_steering())

	# 5. Swipe classification table: 100 gestures, 25 per direction, with small angle jitter.
	_swipes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var correct := 0
	var total := 0
	for dir: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		for _n in 25:
			_swipes.clear()
			var jitter := rng.randf_range(-0.35, 0.35)   # radians, about +/- 20 degrees
			var v := Vector2(dir).rotated(jitter) * (vp.x * 0.045 + 30.0)
			_touch(2, swipe_origin, true)
			_drag(2, swipe_origin + v)
			_touch(2, swipe_origin + v, false)
			await _frames(1)
			total += 1
			if _swipes.size() == 1 and _swipes[0] == dir:
				correct += 1
	_check("swipe classification, +/-20 deg jitter: %d / %d read correctly" % [correct, total], correct == total)

	# 6. Diagonals and slow drags must NOT fire a swipe.
	_swipes.clear()
	var diag := Vector2(1, -1).normalized() * (vp.x * 0.045 + 30.0)
	_touch(2, swipe_origin, true)
	_drag(2, swipe_origin + diag)
	_touch(2, swipe_origin + diag, false)
	await _frames(2)
	_check("45 degree diagonal is rejected", _swipes.is_empty())
	_touch(2, swipe_origin, true)
	OS.delay_msec(touch.swipe_max_ms + 60)
	_drag(2, swipe_origin + Vector2(0, -(vp.x * 0.045 + 30.0)))
	_touch(2, swipe_origin + Vector2(0, -80), false)
	await _frames(2)
	_check("slow drag (over %d ms) is rejected" % touch.swipe_max_ms, _swipes.is_empty())

	# 7. A touch on a debug button rectangle must not start a swipe or a steer.
	var rects: Array[Rect2] = [Rect2(1000, 10, 120, 64)]
	touch.ignore_rects = rects
	_swipes.clear()
	_touch(3, Vector2(1010, 20), true)
	_drag(3, Vector2(1010, 20) + Vector2(0, 90))
	_touch(3, Vector2(1010, 110), false)
	await _frames(2)
	_check("touch inside an ignore rect is ignored", _swipes.is_empty())
	touch.ignore_rects.clear()

	# 8. Perf logger and swipe test plumbing.
	await _frames(400)
	main.logger.stop()
	var summary: String = main.logger.summary_text()
	print("perf summary (headless, dummy renderer, not a device number): ", summary)
	_check("perf logger counted frames", main.logger.frames > 100)
	_check("perf.csv and perf_summary.txt exist", FileAccess.file_exists("user://perf.csv") and FileAccess.file_exists("user://perf_summary.txt"))

	var st = main.swipe_test
	st.start()
	var answered := 0
	for n in 50:
		await _wait_prompt(st)
		var want: Vector2i = st._order[st._i]
		_swipe(1, swipe_origin, want)
		answered += 1
		await _frames(1)
	await _frames(60)
	_check("swipe test ran 50 prompts and wrote its csv (%s)" % st.last_summary,
		st.last_summary.begins_with("swipe test: 50 / 50") and FileAccess.file_exists("user://swipe_test.csv"))

	# 9. Debug buttons (called directly, the way a press would).
	var ov = main.overlay
	Engine.max_fps = 30
	ov._on_fps()
	var fps_a: int = Engine.max_fps
	ov._on_fps()
	_check("FPS button toggles 30 -> 60 -> 30 (%d, %d)" % [fps_a, Engine.max_fps], fps_a == 60 and Engine.max_fps == 30)
	var mode_before: String = main.rig.yaw_mode_name()
	ov._on_cam()
	_check("CAM button toggles yaw mode (%s -> %s)" % [mode_before, main.rig.yaw_mode_name()], mode_before != main.rig.yaw_mode_name())
	var cs_before: Vector2i = root.content_scale_size
	ov._on_res()
	_check("RES button changes the render size (%s -> %s)" % [cs_before, root.content_scale_size], root.content_scale_size != cs_before and root.content_scale_size.x > 0)
	ov._on_res()
	ov._on_res()

	print("")
	print("RESULT: %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)


func _wait_prompt(st) -> void:
	var guard := 0
	while not st._awaiting and guard < 600:
		await _frames(1)
		guard += 1


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	sub.push_input(e, true)


func _drag(index: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	sub.push_input(e, true)


func _swipe(index: int, from: Vector2, dir: Vector2i) -> void:
	var dist: float = sub.size.x * 0.045 + 30.0
	_touch(index, from, true)
	_drag(index, from + Vector2(dir) * dist)
	_touch(index, from + Vector2(dir) * dist, false)


func _check(label: String, ok: bool) -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print(("PASS  " if ok else "FAIL  ") + label)
