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
