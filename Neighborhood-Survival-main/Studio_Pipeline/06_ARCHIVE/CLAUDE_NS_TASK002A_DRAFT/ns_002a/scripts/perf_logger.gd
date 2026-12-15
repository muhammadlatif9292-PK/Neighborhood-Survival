class_name PerfLogger
extends Node
## Frame-time logger for the 5 minute device test (acceptance numbers).
## user://perf.csv          one row per second
## user://perf_summary.txt  rewritten every 30 s, on stop, and when the app is paused or closed
## Frame times go into a 0.5 ms histogram, so nothing sorts or allocates while you play.
## Note: MEMORY_STATIC is Godot's own heap, not the app's total RAM or GPU memory.
## For total RAM use:  adb shell dumpsys meminfo <package>

const WARMUP_S := 3.0
const BIN_MS := 0.5
const BINS := 400                      # 0 to 200 ms
const SUMMARY_EVERY_S := 30.0
const CSV_PATH := "user://perf.csv"
const SUMMARY_PATH := "user://perf_summary.txt"

var running := false
var frames := 0
var total_s := 0.0
var max_ms := 0.0
var hitches_over_50ms := 0
var elapsed := 0.0

var _hist := PackedInt32Array()
var _file: FileAccess
var _sec_acc := 0.0
var _sec_frames := 0
var _sec_max := 0.0
var _since_summary := 0.0


func start() -> void:
	_hist.resize(BINS)
	_hist.fill(0)
	frames = 0
	total_s = 0.0
	max_ms = 0.0
	hitches_over_50ms = 0
	elapsed = 0.0
	_sec_acc = 0.0
	_sec_frames = 0
	_sec_max = 0.0
	_since_summary = 0.0
	_file = FileAccess.open(CSV_PATH, FileAccess.WRITE)
	if _file != null:
		_file.store_line("t_s,fps,avg_ms,max_ms,process_ms,physics_ms,static_mb,peak_static_mb,draw_calls,objects,max_fps,viewport_h")
	running = true


func stop() -> void:
	if not running:
		return
	running = false
	write_summary()
	if _file != null:
		_file.flush()
		_file = null


func _process(delta: float) -> void:
	if not running:
		return
	elapsed += delta
	if elapsed < WARMUP_S:
		return
	var ms := delta * 1000.0
	frames += 1
	total_s += delta
	max_ms = maxf(max_ms, ms)
	if ms > 50.0:
		hitches_over_50ms += 1
	_hist[mini(int(ms / BIN_MS), BINS - 1)] += 1
	_sec_acc += delta
	_sec_frames += 1
	_sec_max = maxf(_sec_max, ms)
	if _sec_acc >= 1.0:
		_write_row()
		_sec_acc = 0.0
		_sec_frames = 0
		_sec_max = 0.0
	_since_summary += delta
	if _since_summary >= SUMMARY_EVERY_S:
		_since_summary = 0.0
		write_summary()


func percentile_ms(p: float) -> float:
	if frames == 0:
		return 0.0
	var target := int(ceil(frames * p))
	var acc := 0
	for i in BINS:
		acc += _hist[i]
		if acc >= target:
			return (i + 1) * BIN_MS
	return BINS * BIN_MS


func avg_fps() -> float:
	return frames / total_s if total_s > 0.0 else 0.0


func summary_text() -> String:
	var p99 := percentile_ms(0.99)
	return "frames=%d seconds=%.1f avg_fps=%.1f p95_ms=%.1f p99_ms=%.1f (1%%_low_fps=%.1f) max_ms=%.1f hitches_over_50ms=%d peak_static_mb=%.1f max_fps_setting=%d viewport_h=%d tuning_loaded=%s" % [
		frames, total_s, avg_fps(), percentile_ms(0.95), p99, (1000.0 / p99) if p99 > 0.0 else 0.0,
		max_ms, hitches_over_50ms, OS.get_static_memory_peak_usage() / 1048576.0,
		Engine.max_fps, int(get_viewport().get_visible_rect().size.y), str(Tuning.loaded)]


func write_summary() -> void:
	var text := summary_text()
	print("PERF_SUMMARY ", text)                # also visible in: adb logcat -s godot
	var f := FileAccess.open(SUMMARY_PATH, FileAccess.WRITE)
	if f != null:
		f.store_line(text)


func _write_row() -> void:
	if _file == null:
		return
	var avg_ms := _sec_acc * 1000.0 / maxi(_sec_frames, 1)
	var row := PackedStringArray([
		"%.1f" % elapsed,
		str(int(Engine.get_frames_per_second())),
		"%.2f" % avg_ms,
		"%.1f" % _sec_max,
		"%.2f" % (Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0),
		"%.2f" % (Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0),
		"%.1f" % (Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0),
		"%.1f" % (OS.get_static_memory_peak_usage() / 1048576.0),
		str(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))),
		str(int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))),
		str(Engine.max_fps),
		str(int(get_viewport().get_visible_rect().size.y)),
	])
	_file.store_line(",".join(row))
	_file.flush()


func _exit_tree() -> void:
	if running:
		write_summary()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if running:
			write_summary()
			if _file != null:
				_file.flush()
