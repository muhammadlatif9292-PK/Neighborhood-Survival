# Gemini Response (RESPONSE_04_GEMINI_BATCH_D)
- URL: https://gemini.google.com/app/eeea81c99cb6834d?pli=1
- Blocks: 4

## Game/scripts/perf_logger.gd
Heading: `Game/scripts/perf_logger.gd`
```GDScript
class_name PerfLogger
extends Node

const CSV_PATH := "user://perf.csv"
const SUMMARY_PATH := "user://perf_summary.txt"
const ROLLING_WINDOW_MAX := 300
const BYTES_PER_MB := 1048576.0

signal session_started
signal session_stopped(summary_text: String)

var _logging: bool = false
var _has_session_data: bool = false
var _session_elapsed_s: float = 0.0
var _csv_accum_s: float = 0.0

var _frame_budget_ms: float = 33.3
var _test_duration_s: float = 600.0
var _hitch_ms: float = 50.0

var _rolling_frames_ms: PackedFloat64Array = PackedFloat64Array()
var _session_frames_ms: PackedFloat64Array = PackedFloat64Array()
var _session_sum_ms: float = 0.0
var _session_max_ms: float = 0.0
var _over_budget_count: int = 0
var _hitch_count: int = 0

var _csv_file: FileAccess = null
var _pending_mark: String = ""
var _marks: PackedStringArray = PackedStringArray()

var _mode_name: String = "EXPLORATION"
var _profile_name: String = "exploration"

var _reload_pending: bool = false
var _reload_baseline_mem_mb: float = 0.0
var _reload_baseline_orphans: int = 0
var _reload_count: int = 0
var _reload_last_delta_mem_mb: float = 0.0
var _reload_last_delta_orphans: int = 0


func _ready() -> void:
	_sync_from_tuning()
	var tuning := _get_tuning()
	if tuning != null and tuning.has_signal("reloaded"):
		if not tuning.is_connected("reloaded", Callable(self, "_on_tuning_reloaded")):
			tuning.connect("reloaded", Callable(self, "_on_tuning_reloaded"))


func _exit_tree() -> void:
	if _logging:
		stop_session()
	elif _csv_file != null:
		_csv_file.close()
		_csv_file = null


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var frame_ms := delta * 1000.0
	if _logging:
		_record_session_sample(frame_ms, delta)
	else:
		_record_rolling_sample(frame_ms)


func start_session() -> void:
	if _logging:
		stop_session()
	_sync_from_tuning()
	_session_frames_ms = PackedFloat64Array()
	_session_sum_ms = 0.0
	_session_max_ms = 0.0
	_over_budget_count = 0
	_hitch_count = 0
	_session_elapsed_s = 0.0
	_csv_accum_s = 0.0
	_pending_mark = ""
	_marks = PackedStringArray()
	_has_session_data = true
	_logging = true

	print("PERF_USERDIR=%s" % OS.get_user_data_dir())

	_csv_file = FileAccess.open(CSV_PATH, FileAccess.WRITE)
	if _csv_file != null:
		_csv_file.store_line("elapsed_s,fps,frame_ms,avg_ms,p95_ms,p99_ms,max_ms,static_mem_mb,draw_calls,node_count,orphan_nodes,sys_available_mb,refresh_hz,mode,profile,mark")
		_csv_file.flush()
	else:
		push_warning("PerfLogger: failed to open %s for writing" % CSV_PATH)

	session_started.emit()


func stop_session() -> void:
	if not _logging:
		return
	_logging = false

	if _csv_file != null:
		_csv_file.flush()
		_csv_file.close()
		_csv_file = null

	var summary := _build_summary_text()
	var sum_file := FileAccess.open(SUMMARY_PATH, FileAccess.WRITE)
	if sum_file != null:
		sum_file.store_string(summary)
		sum_file.flush()
		sum_file.close()

	print(summary)
	session_stopped.emit(summary)


func is_logging() -> bool:
	return _logging


func avg_ms() -> float:
	if _logging or _has_session_data:
		var n := _session_frames_ms.size()
		if n == 0:
			return 0.0
		return _session_sum_ms / float(n)
	var rn := _rolling_frames_ms.size()
	if rn == 0:
		return 0.0
	var s := 0.0
	for v in _rolling_frames_ms:
		s += v
	return s / float(rn)


func p95_ms() -> float:
	return _percentile_ms(0.95)


func p99_ms() -> float:
	return _percentile_ms(0.99)


func max_ms() -> float:
	if _logging or _has_session_data:
		return _session_max_ms
	var m := 0.0
	for v in _rolling_frames_ms:
		if v > m:
			m = v
	return m


func over_budget_fraction() -> float:
	if _logging or _has_session_data:
		var n := _session_frames_ms.size()
		if n == 0:
			return 0.0
		return float(_over_budget_count) / float(n)
	var rn := _rolling_frames_ms.size()
	if rn == 0:
		return 0.0
	var over := 0
	for v in _rolling_frames_ms:
		if v > _frame_budget_ms:
			over += 1
	return float(over) / float(rn)


func mark(label: String) -> void:
	var clean := label.replace(",", "_").replace("\n", " ").strip_edges()
	if clean.is_empty():
		return
	_marks.append("%.2f:%s" % [_session_elapsed_s, clean])
	if _pending_mark.is_empty():
		_pending_mark = clean
	else:
		_pending_mark += "|" + clean
	print("PERF_MARK elapsed=%.2f label=%s" % [_session_elapsed_s, clean])


func verdict() -> String:
	var samples := _active_samples()
	if samples.is_empty():
		return "NO_DATA"
	var p95 := p95_ms()
	var over_frac := over_budget_fraction()
	if p95 <= _frame_budget_ms and over_frac <= 0.05:
		return "PASS"
	if p95 <= _hitch_ms:
		return "WARN"
	return "FAIL"


func begin_reload_check() -> void:
	_reload_baseline_mem_mb = _get_static_mem_mb()
	_reload_baseline_orphans = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_reload_pending = true
	mark("reload_begin")
	print("PERF_RELOAD_BEGIN static_mem_mb=%.2f orphans=%d" % [_reload_baseline_mem_mb, _reload_baseline_orphans])


func finish_reload_check() -> void:
	if not _reload_pending:
		return
	var current_mem_mb := _get_static_mem_mb()
	var current_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_reload_last_delta_mem_mb = current_mem_mb - _reload_baseline_mem_mb
	_reload_last_delta_orphans = current_orphans - _reload_baseline_orphans
	_reload_count += 1
	_reload_pending = false
	mark("reload_finish")
	print(
		"PERF_RELOAD_FINISH count=%d delta_mem_mb=%.2f delta_orphans=%d static_mem_mb=%.2f orphans=%d"
		% [_reload_count, _reload_last_delta_mem_mb, _reload_last_delta_orphans, current_mem_mb, current_orphans]
	)


func set_context(mode_name: String, profile_name: String) -> void:
	_mode_name = mode_name
	_profile_name = profile_name


func is_reload_pending() -> bool:
	return _reload_pending


func get_reload_count() -> int:
	return _reload_count


func get_reload_last_delta_mem_mb() -> float:
	return _reload_last_delta_mem_mb


func _record_rolling_sample(frame_ms: float) -> void:
	_rolling_frames_ms.append(frame_ms)
	if _rolling_frames_ms.size() > ROLLING_WINDOW_MAX:
		_rolling_frames_ms.remove_at(0)


func _record_session_sample(frame_ms: float, delta: float) -> void:
	_session_frames_ms.append(frame_ms)
	_session_sum_ms += frame_ms
	if frame_ms > _session_max_ms:
		_session_max_ms = frame_ms
	if frame_ms > _frame_budget_ms:
		_over_budget_count += 1
	if frame_ms >= _hitch_ms:
		_hitch_count += 1

	_session_elapsed_s += delta
	_csv_accum_s += delta

	if _csv_accum_s >= 1.0:
		_csv_accum_s -= 1.0
		_write_csv_row(frame_ms)

	if _session_elapsed_s >= _test_duration_s:
		stop_session()


func _write_csv_row(frame_ms: float) -> void:
	if _csv_file == null:
		return
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	var static_mem_mb := _get_static_mem_mb()
	var draw_calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var node_count := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var orphan_nodes := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var sys_avail_mb := _get_sys_available_mb()
	var refresh_hz := _get_refresh_hz()
	var row := "%.2f,%.1f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%d,%d,%d,%.2f,%.1f,%s,%s,%s" % [
		_session_elapsed_s,
		fps,
		frame_ms,
		avg_ms(),
		p95_ms(),
		p99_ms(),
		max_ms(),
		static_mem_mb,
		draw_calls,
		node_count,
		orphan_nodes,
		sys_avail_mb,
		refresh_hz,
		_mode_name,
		_profile_name,
		_pending_mark,
	]
	_pending_mark = ""
	_csv_file.store_line(row)
	_csv_file.flush()


func _build_summary_text() -> String:
	return (
		"PERF_SUMMARY verdict=%s elapsed_s=%.2f frames=%d avg_ms=%.2f p95_ms=%.2f p99_ms=%.2f max_ms=%.2f "
		+ "over_budget_pct=%.2f hitches=%d static_mem_mb=%.2f sys_available_mb=%.2f reloads=%d reload_delta_mem_mb=%.2f"
	) % [
		verdict(),
		_session_elapsed_s,
		_session_frames_ms.size(),
		avg_ms(),
		p95_ms(),
		p99_ms(),
		max_ms(),
		over_budget_fraction() * 100.0,
		_hitch_count,
		_get_static_mem_mb(),
		_get_sys_available_mb(),
		_reload_count,
		_reload_last_delta_mem_mb,
	]


func _active_samples() -> PackedFloat64Array:
	if _logging or _has_session_data:
		return _session_frames_ms
	return _rolling_frames_ms


func _percentile_ms(q: float) -> float:
	var src := _active_samples()
	var n := src.size()
	if n == 0:
		return 0.0
	var sorted := src.duplicate()
	sorted.sort()
	var idx := clampi(int(ceil(float(n) * q)) - 1, 0, n - 1)
	return sorted[idx]


func _get_static_mem_mb() -> float:
	return Performance.get_monitor(Performance.MEMORY_STATIC) / BYTES_PER_MB


func _get_sys_available_mb() -> float:
	var mem_info: Variant = OS.get_memory_info()
	if mem_info is Dictionary:
		var d := mem_info as Dictionary
		if d.has("available"):
			var raw: Variant = d["available"]
			if (raw is int or raw is float) and float(raw) >= 0.0:
				return float(raw) / BYTES_PER_MB
	return -1.0


func _get_refresh_hz() -> float:
	var hz := DisplayServer.screen_get_refresh_rate()
	if hz <= 0.0:
		return -1.0
	return hz


func _sync_from_tuning() -> void:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		_frame_budget_ms = float(tuning.call("get_float", "perf.frame_budget_ms", 33.3))
		_test_duration_s = float(tuning.call("get_float", "perf.test_duration_s", 600.0))
		_hitch_ms = float(tuning.call("get_float", "perf.hitch_ms", 50.0))


func _on_tuning_reloaded(_ok: bool) -> void:
	_sync_from_tuning()


func _get_tuning() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/Tuning")
```

## Game/scripts/safe_area_layout.gd
Heading: `Game/scripts/safe_area_layout.gd`
```GDScript
class_name SafeAreaLayout
extends Node

signal layout_changed

const FALLBACK_CANVAS_SIZE := Vector2(1612.0, 720.0)
const FALLBACK_DPI_DEFAULT := 320.0
const CUTOUT_MARGIN_DP_DEFAULT := 8.0

var _dpi: float = FALLBACK_DPI_DEFAULT
var _scale: float = 2.0
var _safe_rect: Rect2 = Rect2(Vector2(16.0, 16.0), Vector2(1580.0, 688.0))
var _cutout_rects: Array[Rect2] = []


func _init() -> void:
	recompute()


func _ready() -> void:
	var win := get_window()
	if win != null and not win.size_changed.is_connected(Callable(self, "recompute")):
		win.size_changed.connect(Callable(self, "recompute"))
	var tuning := _get_tuning()
	if tuning != null and tuning.has_signal("reloaded"):
		if not tuning.is_connected("reloaded", Callable(self, "_on_tuning_reloaded")):
			tuning.connect("reloaded", Callable(self, "_on_tuning_reloaded"))
	recompute()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		recompute()


func recompute() -> void:
	var fallback_dpi := _get_ui_float("fallback_dpi", FALLBACK_DPI_DEFAULT)
	if fallback_dpi <= 0.0:
		fallback_dpi = FALLBACK_DPI_DEFAULT
	var reported_dpi := float(DisplayServer.screen_get_dpi())
	_dpi = maxf(reported_dpi, fallback_dpi)
	_scale = maxf(2.0, _dpi / 160.0)

	var canvas_size := _get_canvas_size()
	var full_rect := Rect2(Vector2.ZERO, canvas_size)

	var base_safe := full_rect
	var raw_safe: Rect2i = DisplayServer.get_display_safe_area()
	if raw_safe.size.x > 0 and raw_safe.size.y > 0:
		var candidate := Rect2(Vector2(raw_safe.position), Vector2(raw_safe.size))
		var clipped := full_rect.intersection(candidate)
		if clipped.size.x > 0.0 and clipped.size.y > 0.0:
			base_safe = clipped

	var margin_dp := _get_ui_float("cutout_margin_dp", CUTOUT_MARGIN_DP_DEFAULT)
	var margin_px := dp_to_px(maxf(0.0, margin_dp))
	var inset := base_safe.grow(-margin_px)
	if inset.size.x < 0.0:
		inset.size.x = 0.0
	if inset.size.y < 0.0:
		inset.size.y = 0.0
	_safe_rect = full_rect.intersection(inset)

	_cutout_rects.clear()
	var raw_cutouts := DisplayServer.get_display_cutouts()
	for c in raw_cutouts:
		var clipped_cutout := full_rect.intersection(c)
		if clipped_cutout.size.x > 0.0 and clipped_cutout.size.y > 0.0:
			_cutout_rects.append(clipped_cutout)

	layout_changed.emit()


func get_safe_rect() -> Rect2:
	return _safe_rect


func get_cutout_rects() -> Array[Rect2]:
	return _cutout_rects.duplicate()


func get_dpi() -> float:
	return _dpi


func get_scale() -> float:
	return _scale


func dp_to_px(dp: float) -> float:
	return dp * _scale


func _get_canvas_size() -> Vector2:
	if is_inside_tree():
		var vp := get_viewport()
		if vp != null:
			var sz := vp.get_visible_rect().size
			if sz.x > 0.0 and sz.y > 0.0:
				return sz
	var win_sz := DisplayServer.window_get_size()
	if win_sz.x > 0 and win_sz.y > 0:
		return Vector2(win_sz)
	return FALLBACK_CANVAS_SIZE


func _on_tuning_reloaded(_ok: bool) -> void:
	recompute()


func _get_tuning() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/Tuning")


func _get_ui_float(field: String, fallback: float) -> float:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", "ui." + field, fallback))
	return fallback
```

## Game/scripts/build_info.gd
Heading: `Game/scripts/build_info.gd`
```GDScript
class_name BuildInfo
extends RefCounted

const PATH := "res://configuration/build_info.json"

var profile: String = ""
var sha7: String = "local"
var run_id: String = "0"
var build_date: String = ""


func _init() -> void:
	reload()


func reload() -> Dictionary:
	profile = _default_profile()
	sha7 = "local"
	run_id = "0"
	build_date = Time.get_date_string_from_system()

	if FileAccess.file_exists(PATH):
		var file := FileAccess.open(PATH, FileAccess.READ)
		if file != null:
			var raw := file.get_as_text()
			file.close()
			var json := JSON.new()
			if json.parse(raw) == OK and json.data is Dictionary:
				var d := json.data as Dictionary
				if d.has("profile") and not str(d["profile"]).strip_edges().is_empty():
					profile = str(d["profile"]).strip_edges()
				if d.has("sha7") and not str(d["sha7"]).strip_edges().is_empty():
					sha7 = str(d["sha7"]).strip_edges()
				if d.has("run_id") and not str(d["run_id"]).strip_edges().is_empty():
					run_id = str(d["run_id"]).strip_edges()
				if d.has("build_date") and not str(d["build_date"]).strip_edges().is_empty():
					build_date = str(d["build_date"]).strip_edges()

	return as_dict()


func as_dict() -> Dictionary:
	return {
		"profile": profile,
		"sha7": sha7,
		"run_id": run_id,
		"build_date": build_date,
	}


static func load_dict() -> Dictionary:
	var info := BuildInfo.new()
	return info.as_dict()


func should_show_watermark() -> bool:
	var p := profile.to_upper()
	if p == "SHARE" or p == "CLEARED" or p == "RELEASE":
		return false
	return true


func watermark_text() -> String:
	return "%s | %s | %s" % [profile, sha7, build_date]


func _default_profile() -> String:
	if OS.has_feature("editor") or OS.has_feature("private_dev"):
		return "PRIVATE_DEV"
	return "LOCAL_DEV"
```

## Game/scripts/debug_overlay.gd
Heading: `Game/scripts/debug_overlay.gd`
```GDScript
class_name DebugOverlay
extends CanvasLayer

signal action_requested(action: StringName)
signal res_preset_changed(height: int)
signal fps_cap_changed(target_fps: int)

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
]

var _safe_layout: SafeAreaLayout = null
var _owned_safe_layout: bool = false
var _touch_input: TouchInput = null
var _player: Player = null
var _camera: CameraRig = null
var _build_info: BuildInfo = null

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


func _process(delta: float) -> void:
	_telemetry_accum_s += delta
	if _telemetry_accum_s >= 0.2:
		_telemetry_accum_s = 0.0
		_refresh_telemetry()


func bind(p_safe_layout: SafeAreaLayout, p_touch_input: TouchInput, p_player: Player, p_camera: CameraRig) -> void:
	if _safe_layout != null and _safe_layout.layout_changed.is_connected(Callable(self, "_on_layout_changed")):
		_safe_layout.layout_changed.disconnect(Callable(self, "_on_layout_changed"))
	if _owned_safe_layout and _safe_layout != null and is_instance_valid(_safe_layout):
		_safe_layout.queue_free()
		_owned_safe_layout = false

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
			var col := i % 4
			var row := int(i / 4)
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

	_root_control = Control.new()
	_root_control.name = "SafeRoot"
	_root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root_control)

	_grid = GridContainer.new()
	_grid.name = "ButtonGrid"
	_grid.columns = 4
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
	var grid_w := 4.0 * btn_px + 3.0 * gap_px
	var grid_h := 2.0 * btn_px + gap_px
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
	_touch_input.set_ignore_rects(get_ignore_rects())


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
	_lbl_state_line.text = "Mode %s | State %s | Cam %s | LA (%.1f,%.1f)" % [mode_str, state_str, cam_str, la.x, la.z]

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
```
