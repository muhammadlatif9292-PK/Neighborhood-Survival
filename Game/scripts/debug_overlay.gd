class_name DebugOverlay
extends CanvasLayer

signal action_requested(action: StringName)
signal res_preset_changed(height: int)
signal fps_cap_changed(target_fps: int)

const IGNORE_RECT_OWNER: StringName = &"debug_overlay"
const RES_PRESETS := [720, 576, 432, 324]
const BUTTON_DEFS := [
	{ "key": "fps", "label": "FPS" },
	{ "key": "res", "label": "RES" },
	{ "key": "cam", "label": "CAM" },
	{ "key": "mode", "label": "MODE" },
	{ "key": "hit", "label": "HIT" },
	{ "key": "swipe", "label": "SWIPE" },
	{ "key": "log", "label": "LOG" },
	{ "key": "reload", "label": "RELOAD" },
	{ "key": "fight", "label": "FIGHT" },
]

var _safe_layout: SafeAreaLayout = null
var _owned_safe_layout: bool = false
var _touch_input: TouchInput = null
var _player: Player = null
var _camera: CameraRig = null
var _router: GameplayRouter = null
var _build_info: BuildInfo = null

var _stick_canvas: _StickRingCanvas = null
var _stick_was_active: bool = false
var _root_control: Control = null
var _grid: GridContainer = null
var _buttons: Dictionary = {}
var _button_order: Array[Button] = []

var _telemetry_panel: PanelContainer = null
var _lbl_perf_line: Label = null
var _lbl_p95: Label = null
var _lbl_tuning_line: Label = null
var _lbl_state_line: Label = null
var _lbl_layout_line: Label = null
var _watermark_label: Label = null

var _res_index: int = 1
var _target_fps: int = 30
var _last_btn_px: float = 96.0
var _last_gap_px: float = 16.0
var _telemetry_accum_s: float = 0.0


func _ready() -> void:
	layer = 10
	_build_info = BuildInfo.new()
	_sync_initial_presets()
	_ensure_safe_layout()
	_build_ui()
	_apply_layout()
	call_deferred("_sync_ignore_rects")

	var tuning := _get_tuning()
	if tuning != null and tuning.has_signal("reloaded"):
		if not tuning.is_connected("reloaded", Callable(self, "_on_tuning_reloaded")):
			tuning.connect("reloaded", Callable(self, "_on_tuning_reloaded"))
	if not visibility_changed.is_connected(Callable(self, "_sync_ignore_rects")):
		visibility_changed.connect(Callable(self, "_sync_ignore_rects"))


func _exit_tree() -> void:
	if _touch_input != null and is_instance_valid(_touch_input):
		_touch_input.unregister_ignore_rects(IGNORE_RECT_OWNER)


func _process(delta: float) -> void:
	_update_stick_indicator()
	_telemetry_accum_s += delta
	if _telemetry_accum_s >= 0.2:
		_telemetry_accum_s = 0.0
		_refresh_telemetry()


func _update_stick_indicator() -> void:
	if _stick_canvas == null or _touch_input == null:
		return
	var st: Dictionary = _touch_input.get_left_stick_state()
	var active := bool(st.get("active", false))
	if not active and not _stick_was_active:
		return
	_stick_was_active = active
	_stick_canvas.active = active
	_stick_canvas.origin = st.get("origin", Vector2.ZERO)
	_stick_canvas.current = st.get("current", Vector2.ZERO)
	var tuning := _get_tuning()
	var radius_dp := 90.0
	if tuning != null and tuning.has_method("get_float"):
		radius_dp = float(tuning.call("get_float", "touch.max_radius_px", 90.0))
	var dpi_scale := _safe_layout.get_scale() if _safe_layout != null else 1.0
	_stick_canvas.max_radius = maxf(30.0, radius_dp * maxf(dpi_scale, 0.5))
	_stick_canvas.queue_redraw()


func bind(p_safe_layout: SafeAreaLayout, p_touch_input: TouchInput, p_player: Player, p_camera: CameraRig) -> void:
	if _safe_layout != null and _safe_layout.layout_changed.is_connected(Callable(self, "_on_layout_changed")):
		_safe_layout.layout_changed.disconnect(Callable(self, "_on_layout_changed"))
	if _owned_safe_layout and _safe_layout != null and is_instance_valid(_safe_layout):
		_safe_layout.queue_free()
		_owned_safe_layout = false

	if _touch_input != null and is_instance_valid(_touch_input) and _touch_input != p_touch_input:
		_touch_input.unregister_ignore_rects(IGNORE_RECT_OWNER)

	_safe_layout = p_safe_layout
	_touch_input = p_touch_input
	_player = p_player
	_camera = p_camera

	_ensure_safe_layout()
	if _root_control != null:
		_apply_layout()
		call_deferred("_sync_ignore_rects")
		_refresh_telemetry()


func notify_res_updated() -> void:
	if _safe_layout != null:
		_safe_layout.recompute()


func set_router(p_router: GameplayRouter) -> void:
	_router = p_router
	_update_button_labels()


func get_safe_layout() -> SafeAreaLayout:
	_ensure_safe_layout()
	return _safe_layout


func get_buttons() -> Array[Button]:
	return _button_order.duplicate()


func get_button(key: String) -> Button:
	if _buttons.has(key):
		return _buttons[key] as Button
	return null


func get_watermark_label() -> Label:
	return _watermark_label


func get_current_res_height() -> int:
	return int(RES_PRESETS[_res_index])


func get_target_fps() -> int:
	return _target_fps


func get_ignore_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var safe_rect := _safe_layout.get_safe_rect() if _safe_layout != null else Rect2(Vector2(16.0, 16.0), Vector2(1580.0, 688.0))

	for i in range(_button_order.size()):
		var btn := _button_order[i]
		if btn == null or not btn.visible:
			continue
		var r := btn.get_global_rect()
		if r.size.x < _last_btn_px or r.size.y < _last_btn_px:
			var cols := maxi(1, _grid.columns if _grid != null else 5)
			var col := i % cols
			var row := int(i / cols)
			var pos := safe_rect.position + Vector2(float(col) * (_last_btn_px + _last_gap_px), float(row) * (_last_btn_px + _last_gap_px))
			r = Rect2(pos, Vector2(_last_btn_px, _last_btn_px))
		rects.append(r)

	if _safe_layout != null:
		for c_rect in _safe_layout.get_cutout_rects():
			rects.append(c_rect)

	if _watermark_label != null and _watermark_label.visible:
		var wm_rect := _watermark_label.get_global_rect()
		if wm_rect.size.x > 0.0 and wm_rect.size.y > 0.0:
			rects.append(wm_rect)

	return rects


func _ensure_safe_layout() -> void:
	if _safe_layout == null:
		_safe_layout = SafeAreaLayout.new()
		_safe_layout.name = "SafeAreaLayout"
		add_child(_safe_layout)
		_owned_safe_layout = true
	if not _safe_layout.layout_changed.is_connected(Callable(self, "_on_layout_changed")):
		_safe_layout.layout_changed.connect(Callable(self, "_on_layout_changed"))


func _sync_initial_presets() -> void:
	var default_h := 576
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_int"):
		default_h = int(tuning.call("get_int", "system.default_res_height", 576))
	var found := RES_PRESETS.find(default_h)
	_res_index = found if found >= 0 else 1
	_target_fps = 30
	Engine.set_max_fps(_target_fps)


func _build_ui() -> void:
	if _root_control != null:
		return

	_stick_canvas = _StickRingCanvas.new()
	_stick_canvas.name = "LeftStickIndicator"
	_stick_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_stick_canvas)

	_root_control = Control.new()
	_root_control.name = "SafeRoot"
	_root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root_control)

	_grid = GridContainer.new()
	_grid.name = "ButtonGrid"
	_grid.columns = 5
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_control.add_child(_grid)

	_buttons.clear()
	_button_order.clear()
	for def in BUTTON_DEFS:
		var key := str(def["key"])
		var btn := Button.new()
		btn.name = "Btn_" + key.to_upper()
		btn.text = str(def["label"])
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(96.0, 96.0)
		btn.pressed.connect(Callable(self, "_on_button_pressed").bind(key))
		_grid.add_child(btn)
		_buttons[key] = btn
		_button_order.append(btn)

	_telemetry_panel = PanelContainer.new()
	_telemetry_panel.name = "TelemetryPanel"
	_telemetry_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_control.add_child(_telemetry_panel)

	var vbox := VBoxContainer.new()
	vbox.name = "TelemetryBox"
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_telemetry_panel.add_child(vbox)

	_lbl_perf_line = _make_telemetry_label("PerfLine")
	_lbl_p95 = _make_telemetry_label("P95Line")
	_lbl_tuning_line = _make_telemetry_label("TuningLine")
	_lbl_state_line = _make_telemetry_label("StateLine")
	_lbl_layout_line = _make_telemetry_label("LayoutLine")
	vbox.add_child(_lbl_perf_line)
	vbox.add_child(_lbl_p95)
	vbox.add_child(_lbl_tuning_line)
	vbox.add_child(_lbl_state_line)
	vbox.add_child(_lbl_layout_line)

	_watermark_label = Label.new()
	_watermark_label.name = "WatermarkLabel"
	_watermark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_watermark_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_watermark_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_control.add_child(_watermark_label)

	_update_button_labels()
	_update_watermark()


func _make_telemetry_label(lbl_name: String) -> Label:
	var lbl := Label.new()
	lbl.name = lbl_name
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.95, 0.98, 1.0))
	return lbl


func _apply_layout() -> void:
	if _root_control == null or _safe_layout == null:
		return

	var safe_rect := _safe_layout.get_safe_rect()
	_root_control.position = safe_rect.position
	_root_control.size = safe_rect.size

	var min_dp := _get_ui_float("min_touch_dp", 48.0)
	var gap_dp := _get_ui_float("cutout_margin_dp", 8.0)
	var btn_px := maxf(96.0, _safe_layout.dp_to_px(maxf(48.0, min_dp)))
	var gap_px := maxf(16.0, _safe_layout.dp_to_px(maxf(8.0, gap_dp)))
	_last_btn_px = btn_px
	_last_gap_px = gap_px

	_grid.position = Vector2.ZERO
	_grid.add_theme_constant_override("h_separation", int(ceil(gap_px)))
	_grid.add_theme_constant_override("v_separation", int(ceil(gap_px)))
	for btn in _button_order:
		btn.custom_minimum_size = Vector2(btn_px, btn_px)
	var cols := 5
	var rows := maxi(1, int(ceil(float(_button_order.size()) / float(cols))))
	var grid_w := float(cols) * btn_px + float(cols - 1) * gap_px
	var grid_h := float(rows) * btn_px + float(rows - 1) * gap_px
	_grid.size = Vector2(grid_w, grid_h)

	var telemetry_w := maxf(320.0, minf(560.0, safe_rect.size.x - grid_w - gap_px))
	_telemetry_panel.size = Vector2(telemetry_w, 130.0)
	_telemetry_panel.position = Vector2(maxf(grid_w + gap_px, safe_rect.size.x - telemetry_w), 0.0)

	var wm_h := 32.0
	_watermark_label.size = Vector2(safe_rect.size.x, wm_h)
	_watermark_label.position = Vector2(0.0, maxf(0.0, safe_rect.size.y - wm_h))
	_update_watermark()


func _update_watermark() -> void:
	if _watermark_label == null or _build_info == null:
		return
	var alpha := clampf(_get_ui_float("watermark_alpha", 0.55), 0.1, 1.0)
	_watermark_label.visible = _build_info.should_show_watermark()
	_watermark_label.text = _build_info.watermark_text()
	_watermark_label.modulate = Color(1.0, 1.0, 1.0, alpha)


func _update_button_labels() -> void:
	if _buttons.has("fps"):
		(_buttons["fps"] as Button).text = "FPS\n%d" % _target_fps
	if _buttons.has("res"):
		(_buttons["res"] as Button).text = "RES\n%dp" % get_current_res_height()
	if _buttons.has("cam"):
		var ym := _camera.yaw_mode_name() if _camera != null else "FOLLOW"
		(_buttons["cam"] as Button).text = "CAM\n%s" % ym
	if _buttons.has("mode"):
		var mode_txt := _player_mode_name()
		(_buttons["mode"] as Button).text = "MODE\n%s" % mode_txt.substr(0, 4)
	if _buttons.has("log"):
		var perf := _get_perf()
		var active := perf != null and perf.has_method("is_logging") and bool(perf.call("is_logging"))
		(_buttons["log"] as Button).text = "LOG\n%s" % ("ON" if active else "OFF")
	if _buttons.has("fight"):
		var f_status := _get_fight_status_label()
		(_buttons["fight"] as Button).text = "FIGHT\n%s" % f_status


func _get_fight_status_label() -> String:
	if _router != null and _router.has_method("get_fight_debug_status"):
		return str(_router.call("get_fight_debug_status"))
	if _player != null and _player.get_gameplay_mode() == Player.GameplayMode.ESCAPE and not _player.is_vaulting() and not _player.is_staggered():
		return "READY"
	return "LOCKED"


func _on_button_pressed(key: String) -> void:
	match key:
		"fps":
			_target_fps = 60 if _target_fps == 30 else 30
			Engine.set_max_fps(_target_fps)
			_update_button_labels()
			fps_cap_changed.emit(_target_fps)
		"res":
			_res_index = (_res_index + 1) % RES_PRESETS.size()
			var h := get_current_res_height()
			_update_button_labels()
			res_preset_changed.emit(h)
			notify_res_updated()
		_:
			action_requested.emit(StringName(key))
			_update_button_labels()


func _on_layout_changed() -> void:
	_apply_layout()
	call_deferred("_sync_ignore_rects")
	_refresh_telemetry()


func _on_tuning_reloaded(_ok: bool) -> void:
	_update_watermark()
	_apply_layout()
	call_deferred("_sync_ignore_rects")
	_refresh_telemetry()


func _sync_ignore_rects() -> void:
	if _touch_input == null or not is_instance_valid(_touch_input):
		return
	if not visible:
		_touch_input.unregister_ignore_rects(IGNORE_RECT_OWNER)
		return
	_touch_input.register_ignore_rects(IGNORE_RECT_OWNER, get_ignore_rects())


func _refresh_telemetry() -> void:
	if _lbl_perf_line == null:
		return

	var fps := Performance.get_monitor(Performance.TIME_FPS)
	var avg_val := 0.0
	var p95_val := 0.0
	var p99_val := 0.0
	var max_val := 0.0
	var perf := _get_perf()
	if perf != null:
		if perf.has_method("avg_ms"):
			avg_val = float(perf.call("avg_ms"))
		if perf.has_method("p95_ms"):
			p95_val = float(perf.call("p95_ms"))
		if perf.has_method("p99_ms"):
			p99_val = float(perf.call("p99_ms"))
		if perf.has_method("max_ms"):
			max_val = float(perf.call("max_ms"))

	var budget_ms := 33.3
	var tuning := _get_tuning()
	var tuning_source := "DEFAULTS"
	if tuning != null:
		if tuning.has_method("get_float"):
			budget_ms = float(tuning.call("get_float", "perf.frame_budget_ms", 33.3))
		if bool(tuning.get("loaded")):
			tuning_source = "tuning file"

	_lbl_perf_line.text = "FPS %.0f | avg %.1fms | p99 %.1fms | max %.1fms" % [fps, avg_val, p99_val, max_val]
	_lbl_p95.text = "p95 %.1fms (budget %.1fms)" % [p95_val, budget_ms]
	if p95_val > budget_ms:
		_lbl_p95.add_theme_color_override("font_color", Color(1.0, 0.25, 0.25, 1.0))
	else:
		_lbl_p95.add_theme_color_override("font_color", Color(0.92, 0.95, 0.98, 1.0))

	_lbl_tuning_line.text = "Tuning: %s | RES %dp | Cap %d" % [tuning_source, get_current_res_height(), _target_fps]

	var mode_str := _player_mode_name()
	var state_str := _player_state_name()
	var cam_str := _camera_profile_name()
	var la := _camera.get_look_ahead_offset() if _camera != null else Vector3.ZERO
	_lbl_state_line.text = "Mode %s | State %s | Fight %s | Cam %s | LA (%.1f,%.1f)" % [mode_str, state_str, _get_fight_status_label(), cam_str, la.x, la.z]

	var dpi := _safe_layout.get_dpi() if _safe_layout != null else 320.0
	var sc := _safe_layout.get_scale() if _safe_layout != null else 2.0
	var sr := _safe_layout.get_safe_rect() if _safe_layout != null else Rect2()
	_lbl_layout_line.text = "DPI %.0f (%.1fx) | Safe (%d,%d %dx%d)" % [
		dpi,
		sc,
		int(sr.position.x),
		int(sr.position.y),
		int(sr.size.x),
		int(sr.size.y),
	]
	_update_button_labels()


func _player_mode_name() -> String:
	if _player == null:
		return "NONE"
	var keys := Player.GameplayMode.keys()
	var idx := _player.get_gameplay_mode()
	if idx >= 0 and idx < keys.size():
		return str(keys[idx])
	return "UNKNOWN"


func _player_state_name() -> String:
	if _player == null:
		return "NONE"
	var keys := Player.LocomotionState.keys()
	var idx := _player.get_locomotion_state()
	if idx >= 0 and idx < keys.size():
		return str(keys[idx])
	return "UNKNOWN"


func _camera_profile_name() -> String:
	if _camera == null:
		return "NONE"
	var keys := CameraRig.ProfileId.keys()
	var idx := _camera.get_profile_id()
	if idx >= 0 and idx < keys.size():
		return str(keys[idx])
	return "UNKNOWN"


func _get_tuning() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/Tuning")


func _get_perf() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/Perf")


func _get_ui_float(field: String, fallback: float) -> float:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", "ui." + field, fallback))
	return fallback


class _StickRingCanvas extends Control:
	var active: bool = false
	var origin: Vector2 = Vector2.ZERO
	var current: Vector2 = Vector2.ZERO
	var max_radius: float = 90.0

	func _draw() -> void:
		if not active:
			return
		draw_arc(origin, max_radius, 0.0, TAU, 32, Color(0.85, 0.92, 1.0, 0.35), 2.5)
		var delta := current - origin
		var clamped := origin + delta.limit_length(max_radius)
		draw_circle(clamped, 26.0, Color(0.85, 0.95, 1.0, 0.45))
