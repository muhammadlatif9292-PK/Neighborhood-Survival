class_name SwipeTest
extends Node

const CSV_PATH := "user://swipe_test.csv"
const DEFAULT_TRIALS := 50
const TARGET_RATIO := 0.94

const CARDINALS: Array[Vector2i] = [
	Vector2i(0, -1),
	Vector2i(0, 1),
	Vector2i(-1, 0),
	Vector2i(1, 0),
]

signal test_started(total_trials: int)
signal trial_recorded(trial: int, expected: String, actual: String, correct: bool, latency_ms: int)
signal test_finished(summary: Dictionary)

var _touch_input: TouchInput = null
var _safe_layout: SafeAreaLayout = null

var _running: bool = false
var _total_trials: int = DEFAULT_TRIALS
var _trials: Array[Vector2i] = []
var _trial_index: int = 0
var _passed_count: int = 0
var _trial_start_ms: int = 0
var _csv_file: FileAccess = null
var _last_summary: Dictionary = {}

var _canvas: CanvasLayer = null
var _panel: PanelContainer = null
var _prompt_label: Label = null
var _status_label: Label = null


func _ready() -> void:
	_ensure_ui()
	_update_layout()
	_set_ui_visible(false)


func _exit_tree() -> void:
	_disconnect_refs()
	_close_csv()


func bind(p_input: TouchInput, p_safe_layout: SafeAreaLayout) -> void:
	_disconnect_refs()
	_touch_input = p_input
	_safe_layout = p_safe_layout

	if _touch_input != null and not _touch_input.swipe.is_connected(Callable(self, "_on_swipe")):
		_touch_input.swipe.connect(Callable(self, "_on_swipe"))
	if _safe_layout != null and not _safe_layout.layout_changed.is_connected(Callable(self, "_update_layout")):
		_safe_layout.layout_changed.connect(Callable(self, "_update_layout"))

	_update_layout()


func start_or_stop() -> void:
	if _running:
		stop_test()
	else:
		start_test(DEFAULT_TRIALS)


func start_test(total_trials: int = DEFAULT_TRIALS) -> void:
	if _running:
		stop_test()

	_total_trials = maxi(1, total_trials)
	_trials = _build_balanced_trials(_total_trials)
	_trial_index = 0
	_passed_count = 0
	_running = true
	_trial_start_ms = Time.get_ticks_msec()
	_last_summary = {}
	if _touch_input != null and _touch_input.has_method("set_swipe_override"):
		_touch_input.set_swipe_override(true)

	_close_csv()
	_csv_file = FileAccess.open(CSV_PATH, FileAccess.WRITE)
	if _csv_file != null:
		_csv_file.store_line("trial,expected,actual,correct,latency_ms")
		_csv_file.flush()
	else:
		push_warning("SwipeTest: failed to open %s for writing" % CSV_PATH)

	_ensure_ui()
	_update_layout()
	_set_ui_visible(true)
	_refresh_prompt_ui()

	print("SWIPE_TEST_START trials=%d csv=%s" % [_total_trials, CSV_PATH])
	test_started.emit(_total_trials)


func stop_test() -> void:
	if not _running:
		return
	_finish_test(true)


func is_running() -> bool:
	return _running


func get_last_summary() -> Dictionary:
	return _last_summary.duplicate(true)


func get_current_expected_direction() -> Vector2i:
	if not _running or _trial_index < 0 or _trial_index >= _trials.size():
		return Vector2i.ZERO
	return _trials[_trial_index]


func _on_swipe(direction: Vector2i) -> void:
	if not _running or _trial_index >= _trials.size():
		return

	var now_ms := Time.get_ticks_msec()
	var latency_ms := maxi(0, now_ms - _trial_start_ms)
	var expected_vec := _trials[_trial_index]
	var expected_name := _dir_name(expected_vec)
	var actual_name := _dir_name(direction)
	var correct := (direction == expected_vec)
	if correct:
		_passed_count += 1

	var trial_num := _trial_index + 1
	if _csv_file != null:
		_csv_file.store_line("%d,%s,%s,%d,%d" % [
			trial_num,
			expected_name,
			actual_name,
			1 if correct else 0,
			latency_ms,
		])
		_csv_file.flush()

	trial_recorded.emit(trial_num, expected_name, actual_name, correct, latency_ms)

	_trial_index += 1
	_trial_start_ms = now_ms

	if _trial_index >= _trials.size():
		_finish_test(false)
	else:
		_refresh_prompt_ui()


func _finish_test(aborted: bool) -> void:
	_running = false
	if _touch_input != null and _touch_input.has_method("set_swipe_override"):
		_touch_input.set_swipe_override(false)
	_close_csv()

	var completed := _trial_index
	var target_pass := int(ceil(float(_total_trials) * TARGET_RATIO))
	var pass_rate := float(_passed_count) / float(_total_trials) if _total_trials > 0 else 0.0
	var verdict := "ABORTED" if aborted else ("PASS" if _passed_count >= target_pass else "FAIL")

	_last_summary = {
		"total": _total_trials,
		"completed": completed,
		"passed": _passed_count,
		"failed": completed - _passed_count,
		"target_pass": target_pass,
		"pass_rate": pass_rate,
		"verdict": verdict,
		"aborted": aborted,
		"csv_path": CSV_PATH,
		"summary_label": "%d / %d" % [_passed_count, _total_trials],
	}

	if _prompt_label != null and _status_label != null:
		_prompt_label.text = "SWIPE TEST %s" % verdict
		_status_label.text = "PASSED %d / %d (target >= %d)" % [_passed_count, _total_trials, target_pass]

	print(
		"SWIPE_TEST_SUMMARY passed=%d/%d completed=%d target=%d/%d verdict=%s"
		% [_passed_count, _total_trials, completed, target_pass, _total_trials, verdict]
	)
	test_finished.emit(_last_summary.duplicate(true))


func _build_balanced_trials(count: int) -> Array[Vector2i]:
	var seq: Array[Vector2i] = []
	for i in range(count):
		seq.append(CARDINALS[i % CARDINALS.size()])

	var rng := RandomNumberGenerator.new()
	rng.seed = 2026002
	for i in range(seq.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := seq[i]
		seq[i] = seq[j]
		seq[j] = tmp
	return seq


func _dir_name(dir: Vector2i) -> String:
	if dir == Vector2i(0, -1):
		return "UP"
	if dir == Vector2i(0, 1):
		return "DOWN"
	if dir == Vector2i(-1, 0):
		return "LEFT"
	if dir == Vector2i(1, 0):
		return "RIGHT"
	return "UNKNOWN"


func _dir_arrow(dir: Vector2i) -> String:
	if dir == Vector2i(0, -1):
		return "^ UP ^"
	if dir == Vector2i(0, 1):
		return "v DOWN v"
	if dir == Vector2i(-1, 0):
		return "< LEFT <"
	if dir == Vector2i(1, 0):
		return "> RIGHT >"
	return "?"


func _ensure_ui() -> void:
	if _canvas != null:
		return

	_canvas = CanvasLayer.new()
	_canvas.name = "SwipeTestCanvas"
	_canvas.layer = 12
	add_child(_canvas)

	_panel = PanelContainer.new()
	_panel.name = "SwipePromptPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.name = "SwipePromptBox"
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(vbox)

	_prompt_label = Label.new()
	_prompt_label.name = "PromptLabel"
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_label.add_theme_font_size_override("font_size", 28)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.45, 1.0))
	vbox.add_child(_prompt_label)

	_status_label = Label.new()
	_status_label.name = "StatusLabel"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_label.add_theme_font_size_override("font_size", 18)
	_status_label.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0, 1.0))
	vbox.add_child(_status_label)


func _update_layout() -> void:
	if _panel == null:
		return

	var safe_rect := Rect2(Vector2(16.0, 16.0), Vector2(1580.0, 688.0))
	var cutouts: Array[Rect2] = []
	var btn_clear_y := 228.0
	if _safe_layout != null:
		safe_rect = _safe_layout.get_safe_rect()
		cutouts = _safe_layout.get_cutout_rects()
		var btn_px := maxf(96.0, _safe_layout.dp_to_px(48.0))
		var gap_px := maxf(16.0, _safe_layout.dp_to_px(8.0))
		btn_clear_y = 2.0 * btn_px + 2.0 * gap_px

	var panel_size := Vector2(minf(460.0, safe_rect.size.x * 0.5), 96.0)
	var candidate_pos := Vector2(
		safe_rect.position.x + (safe_rect.size.x - panel_size.x) * 0.5,
		safe_rect.position.y + minf(btn_clear_y, maxf(0.0, safe_rect.size.y - panel_size.y - 48.0))
	)
	var candidate_rect := Rect2(candidate_pos, panel_size)

	for c_rect in cutouts:
		if candidate_rect.intersects(c_rect):
			candidate_pos.y = maxf(candidate_pos.y, c_rect.end.y + 16.0)
			candidate_rect = Rect2(candidate_pos, panel_size)

	var max_y := safe_rect.end.y - panel_size.y - 40.0
	candidate_pos.y = clampf(candidate_pos.y, safe_rect.position.y, maxf(safe_rect.position.y, max_y))
	_panel.position = candidate_pos
	_panel.size = panel_size


func _refresh_prompt_ui() -> void:
	if _prompt_label == null or _status_label == null:
		return
	if _trial_index < _trials.size():
		var dir := _trials[_trial_index]
		_prompt_label.text = "SWIPE %s" % _dir_arrow(dir)
		_status_label.text = "Trial %d / %d | Passed %d" % [_trial_index + 1, _total_trials, _passed_count]


func _set_ui_visible(vis: bool) -> void:
	if _panel != null:
		_panel.visible = vis


func _close_csv() -> void:
	if _csv_file != null:
		_csv_file.flush()
		_csv_file.close()
		_csv_file = null


func _disconnect_refs() -> void:
	if _touch_input != null and is_instance_valid(_touch_input):
		if _touch_input.swipe.is_connected(Callable(self, "_on_swipe")):
			_touch_input.swipe.disconnect(Callable(self, "_on_swipe"))
	if _safe_layout != null and is_instance_valid(_safe_layout):
		if _safe_layout.layout_changed.is_connected(Callable(self, "_update_layout")):
			_safe_layout.layout_changed.disconnect(Callable(self, "_update_layout"))
