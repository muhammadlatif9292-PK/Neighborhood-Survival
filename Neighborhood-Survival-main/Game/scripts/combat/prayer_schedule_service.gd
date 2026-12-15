class_name PrayerScheduleService
extends Node

enum Refusal {
	PERIOD_NOT_ACTIVE,
	ALREADY_COMPLETED,
	NOT_IN_SAFE_POCKET,
	ALERTED_ENEMY_IN_RANGE,
	IN_PROGRESS,
}

const SAVE_SCHEMA_VERSION: int = 1
const DEFAULT_SAFE_RADIUS_M: float = 30.0
const PERIOD_COUNT: int = 5

signal period_activated(period_id: int)
signal prayer_started(period_id: int, purification: int)
signal prayer_completed(period_id: int)
signal prayer_cancelled(period_id: int)
signal prayer_refused(period_id: int, reasons: PackedStringArray)
signal period_missed(period_id: int)
signal day_advanced(day_index: int)
signal save_point_requested(period_id: int)

var _schedule: PrayerSchedule = null
var _initialized: bool = false
var _day_index: int = 0
var _active_period: int = -1
var _in_progress: bool = false
var _pending_purification: int = -1
var _statuses: Array[int] = [
	PrayerSchedule.PeriodStatus.UPCOMING,
	PrayerSchedule.PeriodStatus.UPCOMING,
	PrayerSchedule.PeriodStatus.UPCOMING,
	PrayerSchedule.PeriodStatus.UPCOMING,
	PrayerSchedule.PeriodStatus.UPCOMING,
]
var _purifications: Array[int] = [-1, -1, -1, -1, -1]


func setup(schedule: PrayerSchedule) -> bool:
	if schedule == null:
		return false
	if not schedule.validate().is_empty():
		return false

	_schedule = schedule
	_initialized = true
	_day_index = 0
	_active_period = -1
	_in_progress = false
	_pending_purification = -1
	for i in range(PERIOD_COUNT):
		_statuses[i] = PrayerSchedule.PeriodStatus.UPCOMING
		_purifications[i] = -1
	return true


func resolve_purification(has_water: bool) -> int:
	if has_water:
		return PrayerSchedule.PurificationMode.WUDU
	return PrayerSchedule.PurificationMode.TAYAMMUM


func evaluate_prayer(ctx: PrayerContext) -> PackedStringArray:
	var reasons := PackedStringArray()

	if _in_progress:
		reasons.append("IN_PROGRESS")

	if _active_period < 0 or _active_period >= PERIOD_COUNT:
		reasons.append("PERIOD_NOT_ACTIVE")
	elif _statuses[_active_period] == PrayerSchedule.PeriodStatus.COMPLETED:
		reasons.append("ALREADY_COMPLETED")
	elif _statuses[_active_period] != PrayerSchedule.PeriodStatus.ACTIVE:
		reasons.append("PERIOD_NOT_ACTIVE")

	if ctx == null or not ctx.in_safe_pocket:
		reasons.append("NOT_IN_SAFE_POCKET")

	var radius: float = DEFAULT_SAFE_RADIUS_M
	if ctx != null and ctx.safe_radius_m >= 0.0:
		radius = ctx.safe_radius_m
	else:
		radius = _get_tuning_float("prayer.safe_pocket_radius_m", DEFAULT_SAFE_RADIUS_M)

	if ctx != null and (not is_nan(ctx.alerted_enemy_distance_m)) and ctx.alerted_enemy_distance_m <= radius:
		reasons.append("ALERTED_ENEMY_IN_RANGE")

	return reasons


func activate_period(id: int) -> bool:
	if not _initialized or _in_progress:
		return false
	if id < 0 or id >= PERIOD_COUNT:
		return false
	if _statuses[id] != PrayerSchedule.PeriodStatus.UPCOMING:
		return false

	if _active_period >= 0 and _statuses[_active_period] == PrayerSchedule.PeriodStatus.ACTIVE:
		var prev_id: int = _active_period
		_statuses[prev_id] = PrayerSchedule.PeriodStatus.MISSED
		period_missed.emit(prev_id)

	_active_period = id
	_statuses[id] = PrayerSchedule.PeriodStatus.ACTIVE
	period_activated.emit(id)
	return true


func begin_prayer(ctx: PrayerContext) -> bool:
	var reasons: PackedStringArray = evaluate_prayer(ctx)
	if not reasons.is_empty():
		prayer_refused.emit(_active_period, reasons)
		return false

	_in_progress = true
	var pur: int = resolve_purification(ctx.has_water)
	_pending_purification = pur
	prayer_started.emit(_active_period, pur)
	return true


func complete_prayer() -> bool:
	if not _in_progress or _active_period < 0 or _active_period >= PERIOD_COUNT:
		return false

	var completed_id: int = _active_period
	var used_pur: int = _pending_purification
	_in_progress = false
	_pending_purification = -1
	_statuses[completed_id] = PrayerSchedule.PeriodStatus.COMPLETED
	_purifications[completed_id] = used_pur

	prayer_completed.emit(completed_id)
	save_point_requested.emit(completed_id)
	return true


func cancel_prayer() -> bool:
	if not _in_progress:
		return false

	var cancelled_id: int = _active_period
	_in_progress = false
	_pending_purification = -1
	prayer_cancelled.emit(cancelled_id)
	return true


func advance_day() -> void:
	_day_index += 1
	_active_period = -1
	_in_progress = false
	_pending_purification = -1
	for i in range(PERIOD_COUNT):
		_statuses[i] = PrayerSchedule.PeriodStatus.UPCOMING
		_purifications[i] = -1
	day_advanced.emit(_day_index)


func get_status(id: int) -> int:
	if id < 0 or id >= PERIOD_COUNT:
		return PrayerSchedule.PeriodStatus.UPCOMING
	return _statuses[id]


func get_active_period() -> int:
	return _active_period


func get_day_index() -> int:
	return _day_index


func get_missed_count() -> int:
	var count: int = 0
	for i in range(PERIOD_COUNT):
		if _statuses[i] == PrayerSchedule.PeriodStatus.MISSED:
			count += 1
	return count


func get_purification_used(id: int) -> int:
	if id < 0 or id >= PERIOD_COUNT:
		return -1
	return _purifications[id]


func to_save_dict() -> Dictionary:
	var periods_arr: Array[Dictionary] = []
	for i in range(PERIOD_COUNT):
		var pur_str: String = PrayerSchedule.purification_name(_purifications[i]) if _purifications[i] >= 0 else ""
		var entry: Dictionary = {}
		entry["id"] = PrayerSchedule.period_name(i)
		entry["status"] = PrayerSchedule.status_name(_statuses[i])
		entry["purification"] = pur_str
		periods_arr.append(entry)

	var active_str: String = PrayerSchedule.period_name(_active_period) if _active_period >= 0 else ""
	var out: Dictionary = {}
	out["schema_version"] = SAVE_SCHEMA_VERSION
	out["day_index"] = _day_index
	out["active_period"] = active_str
	out["periods"] = periods_arr
	return out


func from_save_dict(d: Variant) -> bool:
	if not (d is Dictionary):
		return false
	var root_dict: Dictionary = d as Dictionary
	if root_dict.size() != 4:
		return false
	if (
		not root_dict.has("schema_version")
		or not root_dict.has("day_index")
		or not root_dict.has("active_period")
		or not root_dict.has("periods")
	):
		return false

	var sv_raw: Variant = root_dict["schema_version"]
	if not _is_int_value(sv_raw) or int(sv_raw) != SAVE_SCHEMA_VERSION:
		return false

	var day_raw: Variant = root_dict["day_index"]
	if not _is_int_value(day_raw) or int(day_raw) < 0:
		return false
	var parsed_day: int = int(day_raw)

	var active_raw: Variant = root_dict["active_period"]
	if typeof(active_raw) != TYPE_STRING:
		return false
	var active_str: String = str(active_raw)
	var parsed_active: int = -1
	if not active_str.is_empty():
		parsed_active = PrayerSchedule.period_id_from_name(active_str)
		if parsed_active < 0:
			return false

	var periods_raw: Variant = root_dict["periods"]
	if not (periods_raw is Array):
		return false
	var periods_arr: Array = periods_raw as Array
	if periods_arr.size() != PERIOD_COUNT:
		return false

	var parsed_statuses: Array[int] = [0, 0, 0, 0, 0]
	var parsed_purifications: Array[int] = [-1, -1, -1, -1, -1]
	var active_status_idx: int = -1

	for i in range(PERIOD_COUNT):
		var item_raw: Variant = periods_arr[i]
		if not (item_raw is Dictionary):
			return false
		var item: Dictionary = item_raw as Dictionary
		if item.size() != 3 or not item.has("id") or not item.has("status") or not item.has("purification"):
			return false

		var id_raw: Variant = item["id"]
		var st_raw: Variant = item["status"]
		var pur_raw: Variant = item["purification"]
		if typeof(id_raw) != TYPE_STRING or typeof(st_raw) != TYPE_STRING or typeof(pur_raw) != TYPE_STRING:
			return false

		if str(id_raw) != PrayerSchedule.period_name(i):
			return false

		var st_val: int = PrayerSchedule.status_from_name(str(st_raw))
		if st_val < 0:
			return false

		var pur_str: String = str(pur_raw)
		var pur_val: int = -1
		if not pur_str.is_empty():
			pur_val = PrayerSchedule.purification_from_name(pur_str)
			if pur_val < 0:
				return false

		if st_val == PrayerSchedule.PeriodStatus.COMPLETED:
			if pur_val < 0:
				return false
		else:
			if pur_val >= 0:
				return false

		if st_val == PrayerSchedule.PeriodStatus.ACTIVE:
			if active_status_idx >= 0:
				return false
			active_status_idx = i

		parsed_statuses[i] = st_val
		parsed_purifications[i] = pur_val

	if active_status_idx >= 0:
		if parsed_active != active_status_idx:
			return false
	elif parsed_active >= 0:
		if parsed_statuses[parsed_active] != PrayerSchedule.PeriodStatus.COMPLETED:
			return false

	_day_index = parsed_day
	_active_period = parsed_active
	_in_progress = false
	_pending_purification = -1
	for i in range(PERIOD_COUNT):
		_statuses[i] = parsed_statuses[i]
		_purifications[i] = parsed_purifications[i]
	return true


func _is_int_value(v: Variant) -> bool:
	var t: int = typeof(v)
	if t == TYPE_INT:
		return true
	if t == TYPE_FLOAT:
		var f: float = float(v)
		return (not is_nan(f)) and (not is_inf(f)) and is_equal_approx(f, floor(f))
	return false


func _get_tuning() -> Node:
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree:
		var tree: SceneTree = loop as SceneTree
		if tree.root != null:
			return tree.root.get_node_or_null("Tuning")
	return null


func _get_tuning_float(key: String, fallback: float) -> float:
	var tuning: Node = _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", key, fallback))
	return fallback
