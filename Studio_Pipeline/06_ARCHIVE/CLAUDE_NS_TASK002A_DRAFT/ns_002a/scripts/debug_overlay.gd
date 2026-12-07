class_name DebugOverlay
extends CanvasLayer
## On-screen stats plus five touch buttons: FPS cap, render resolution, camera yaw mode,
## swipe test, perf log. The buttons register their rectangles with TouchInput so touching
## them never starts a steer or a swipe.

const RES_HEIGHTS: Array[int] = [576, 432, 324]

var touch: TouchInput
var player: Player
var rig: CameraRig
var logger: PerfLogger
var swipe_test: SwipeTest

var _label: Label
var _btn_fps: Button
var _btn_res: Button
var _btn_cam: Button
var _btn_swipe: Button
var _btn_log: Button
var _res_idx := 0
var _t := 0.0
var _rect_t := 0.0


func _ready() -> void:
	layer = 20
	_label = Label.new()
	_label.position = Vector2(8, 4)
	_label.add_theme_font_size_override("font_size", 15)
	_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 5)
	add_child(_label)

	var bar := Control.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 70.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(row)
	_btn_fps = _make_button(row, _on_fps)
	_btn_res = _make_button(row, _on_res)
	_btn_cam = _make_button(row, _on_cam)
	_btn_swipe = _make_button(row, _on_swipe_test)
	_btn_log = _make_button(row, _on_log)
	_refresh_buttons()


func _make_button(parent: Control, handler: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(124, 64)     # 64 units is about 48 dp at 720p
	b.focus_mode = Control.FOCUS_NONE            # Space must not press a focused button
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(handler)
	parent.add_child(b)
	return b


func _process(delta: float) -> void:
	_t += delta
	_rect_t += delta
	if _rect_t >= 0.5:
		_rect_t = 0.0
		_register_rects()
	if _t >= 0.25:
		_t = 0.0
		_label.text = _stats_text()


func _register_rects() -> void:
	if touch == null:
		return
	var rects: Array[Rect2] = []
	for b in [_btn_fps, _btn_res, _btn_cam, _btn_swipe, _btn_log]:
		rects.append((b as Button).get_global_rect().grow(6.0))
	touch.ignore_rects = rects


func _stats_text() -> String:
	var vp := get_viewport().get_visible_rect().size
	var s := "fps %d   frame %.1f ms   proc %.1f   phys %.1f ms\n" % [
		int(Engine.get_frames_per_second()), get_process_delta_time() * 1000.0,
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0]
	s += "draw %d   objects %d   static %.0f MB (peak %.0f)\n" % [
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		OS.get_static_memory_peak_usage() / 1048576.0]
	s += "view %dx%d   cap %d   tuning %s\n" % [int(vp.x), int(vp.y), Engine.max_fps, "file" if Tuning.loaded else "DEFAULTS"]
	if player != null:
		s += "state %s   speed %.1f m/s   y %.2f\n" % [player.state_name(), player.speed_xz, player.global_position.y]
	if touch != null:
		var sv := touch.get_move_vector()
		s += "stick %.2f, %.2f   swipes %d   last %d ms\n" % [sv.x, sv.y, touch.swipes_emitted, touch.last_swipe_ms]
	if logger != null and logger.running:
		s += "LOG %.0f s   avg %.1f fps   p99 %.1f ms   max %.0f ms\n" % [logger.elapsed, logger.avg_fps(), logger.percentile_ms(0.99), logger.max_ms]
	if swipe_test != null and swipe_test.last_summary != "" and not swipe_test.active:
		s += swipe_test.last_summary
	return s


func _refresh_buttons() -> void:
	_btn_fps.text = "FPS %d" % Engine.max_fps
	_btn_res.text = "RES %d" % RES_HEIGHTS[_res_idx]
	_btn_cam.text = "CAM %s" % (rig.yaw_mode_name() if rig != null else "?")
	_btn_swipe.text = "SWIPE TEST"
	_btn_log.text = "LOG ON" if (logger != null and logger.running) else "LOG OFF"


func _on_fps() -> void:
	Engine.max_fps = 60 if Engine.max_fps == 30 else 30
	_refresh_buttons()


## Lowers the render resolution by shrinking the content-scale viewport (viewport stretch
## mode), which works in the Compatibility renderer. The UI is rendered at that size too.
func _on_res() -> void:
	_res_idx = (_res_idx + 1) % RES_HEIGHTS.size()
	var h := RES_HEIGHTS[_res_idx]
	var ws := Vector2(DisplayServer.window_get_size())
	var aspect := ws.x / ws.y if (ws.x >= 1.0 and ws.y >= 1.0) else 1280.0 / 576.0
	get_window().content_scale_size = Vector2i(roundi(h * aspect), h)
	_refresh_buttons()


func _on_cam() -> void:
	if rig != null:
		rig.toggle_yaw_mode()
	_refresh_buttons()


func _on_swipe_test() -> void:
	if swipe_test == null:
		return
	if swipe_test.active:
		swipe_test.stop()
	else:
		swipe_test.start()


func _on_log() -> void:
	if logger == null:
		return
	if logger.running:
		logger.stop()
	else:
		logger.start()
	_refresh_buttons()
