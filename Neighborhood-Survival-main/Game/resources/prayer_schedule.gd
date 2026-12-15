class_name PrayerSchedule
extends Resource

enum PeriodId { FAJR, ZUHR, ASR, MAGHRIB, ISHA }
enum UnitKind { FARZ, SUNNAH, WITR }
enum PurificationMode { WUDU, TAYAMMUM }
enum PeriodStatus { UPCOMING, ACTIVE, COMPLETED, MISSED }

const REQUIRED_SCHEMA_VERSION: int = 1
const REQUIRED_STATUS: String = "OWNER_CONFIRMED"
const EXPECTED_DAILY_TOTAL: int = 32
const EXPECTED_TOTALS: Dictionary = {
	PeriodId.FAJR: 4,
	PeriodId.ZUHR: 10,
	PeriodId.ASR: 4,
	PeriodId.MAGHRIB: 5,
	PeriodId.ISHA: 9,
}

const _ROOT_KEYS: Array[String] = [
	"schema_version",
	"status",
	"source",
	"posture_clip_roles",
	"periods",
]
const _PERIOD_KEYS: Array[String] = ["id", "units"]
const _UNIT_KEYS: Array[String] = ["kind", "rakahs"]

@export var schema_version: int = 1
@export var status: String = ""
@export var source: String = ""
@export var periods: Array[Dictionary] = []
@export var posture_clip_roles: Array[StringName] = []


static func period_name(id: int) -> String:
	var keys: Array = PeriodId.keys()
	if id >= 0 and id < keys.size():
		return str(keys[id])
	return ""


static func period_id_from_name(p_name: String) -> int:
	var keys: Array = PeriodId.keys()
	for i in range(keys.size()):
		if str(keys[i]) == p_name:
			return i
	return -1


static func status_name(st: int) -> String:
	var keys: Array = PeriodStatus.keys()
	if st >= 0 and st < keys.size():
		return str(keys[st])
	return ""


static func status_from_name(s_name: String) -> int:
	var keys: Array = PeriodStatus.keys()
	for i in range(keys.size()):
		if str(keys[i]) == s_name:
			return i
	return -1


static func purification_name(pur: int) -> String:
	var keys: Array = PurificationMode.keys()
	if pur >= 0 and pur < keys.size():
		return str(keys[pur])
	return ""


static func purification_from_name(p_name: String) -> int:
	var keys: Array = PurificationMode.keys()
	for i in range(keys.size()):
		if str(keys[i]) == p_name:
			return i
	return -1


static func unit_kind_name(k: int) -> String:
	var keys: Array = UnitKind.keys()
	if k >= 0 and k < keys.size():
		return str(keys[k])
	return ""


static func unit_kind_from_name(k_name: String) -> int:
	var keys: Array = UnitKind.keys()
	for i in range(keys.size()):
		if str(keys[i]) == k_name:
			return i
	return -1


static func _is_int_value(v: Variant) -> bool:
	var t: int = typeof(v)
	if t == TYPE_INT:
		return true
	if t == TYPE_FLOAT:
		var f: float = float(v)
		return (not is_nan(f)) and (not is_inf(f)) and is_equal_approx(f, floor(f))
	return false


static func _has_exact_keys(d: Dictionary, expected: Array[String]) -> bool:
	if d.size() != expected.size():
		return false
	for k in expected:
		if not d.has(k):
			return false
	return true


func units_of(id: int) -> Array:
	var target_name: String = period_name(id)
	if target_name.is_empty():
		return []
	for p in periods:
		if str(p.get("id", "")) == target_name:
			var raw_units: Variant = p.get("units", [])
			if raw_units is Array:
				return (raw_units as Array).duplicate(true)
			return []
	return []


func total_rakahs(id: int) -> int:
	var units: Array = units_of(id)
	var sum: int = 0
	for u_raw in units:
		if u_raw is Dictionary:
			var u: Dictionary = u_raw as Dictionary
			var r_raw: Variant = u.get("rakahs", 0)
			if _is_int_value(r_raw):
				sum += int(r_raw)
	return sum


func total_daily_rakahs() -> int:
	var total: int = 0
	for i in range(PeriodId.keys().size()):
		total += total_rakahs(i)
	return total


func validate() -> PackedStringArray:
	var issues := PackedStringArray()

	if schema_version != REQUIRED_SCHEMA_VERSION:
		issues.append("SCHEMA_VERSION_MISMATCH")

	if status != REQUIRED_STATUS:
		issues.append("STATUS_NOT_OWNER_CONFIRMED")

	var expected_count: int = PeriodId.keys().size()
	if periods.size() != expected_count:
		issues.append("PERIOD_COUNT_MISMATCH")

	var seen_ids: Dictionary = {}
	var order_mismatch: bool = false
	var daily_sum: int = 0

	for idx in range(periods.size()):
		var p: Dictionary = periods[idx]
		var id_raw: Variant = p.get("id", "")
		if typeof(id_raw) != TYPE_STRING:
			issues.append("PERIOD_ID_INVALID:%d" % idx)
			continue
		var id_str: String = str(id_raw)
		var pid: int = period_id_from_name(id_str)
		if pid < 0:
			issues.append("UNKNOWN_PERIOD_ID:%s" % id_str)
			continue
		if seen_ids.has(pid):
			issues.append("DUPLICATE_PERIOD_ID:%s" % id_str)
		else:
			seen_ids[pid] = true
		if pid != idx:
			order_mismatch = true

		var units_raw: Variant = p.get("units", null)
		if not (units_raw is Array):
			issues.append("UNITS_NOT_ARRAY:%s" % id_str)
			continue
		var units_arr: Array = units_raw as Array
		if units_arr.is_empty():
			issues.append("UNITS_EMPTY:%s" % id_str)
			continue

		var p_sum: int = 0
		for u_idx in range(units_arr.size()):
			var u_entry: Variant = units_arr[u_idx]
			if not (u_entry is Dictionary):
				issues.append("UNIT_NOT_DICT:%s:%d" % [id_str, u_idx])
				continue
			var u: Dictionary = u_entry as Dictionary
			var kind_raw: Variant = u.get("kind", "")
			if typeof(kind_raw) != TYPE_STRING or unit_kind_from_name(str(kind_raw)) < 0:
				issues.append("UNKNOWN_UNIT_KIND:%s:%s" % [id_str, str(kind_raw)])
			var rak_raw: Variant = u.get("rakahs", null)
			if not _is_int_value(rak_raw) or int(rak_raw) <= 0:
				issues.append("INVALID_RAKAHS:%s:%d" % [id_str, u_idx])
			else:
				p_sum += int(rak_raw)

		var expected_total: int = int(EXPECTED_TOTALS.get(pid, -1))
		if p_sum != expected_total:
			issues.append("PERIOD_TOTAL_MISMATCH:%s:%d!=%d" % [id_str, p_sum, expected_total])
		daily_sum += p_sum

	for pid_req in range(expected_count):
		if not seen_ids.has(pid_req):
			issues.append("MISSING_PERIOD:%s" % period_name(pid_req))

	if order_mismatch:
		issues.append("PERIOD_ORDER_MISMATCH")

	if daily_sum != EXPECTED_DAILY_TOTAL:
		issues.append("DAILY_TOTAL_MISMATCH:%d!=%d" % [daily_sum, EXPECTED_DAILY_TOTAL])

	return issues


func to_dict() -> Dictionary:
	var roles_out: Array[String] = []
	for role in posture_clip_roles:
		roles_out.append(String(role))

	var periods_out: Array[Dictionary] = []
	for p in periods:
		var units_out: Array[Dictionary] = []
		var raw_units: Variant = p.get("units", [])
		if raw_units is Array:
			for u_raw in (raw_units as Array):
				if u_raw is Dictionary:
					var u: Dictionary = u_raw as Dictionary
					units_out.append({
						"kind": str(u.get("kind", "")),
						"rakahs": int(u.get("rakahs", 0)),
					})
		periods_out.append({
			"id": str(p.get("id", "")),
			"units": units_out,
		})

	return {
		"schema_version": schema_version,
		"status": status,
		"source": source,
		"posture_clip_roles": roles_out,
		"periods": periods_out,
	}


static func from_dict(d: Variant) -> PrayerSchedule:
	if not (d is Dictionary):
		return null
	var root_dict: Dictionary = d as Dictionary
	if not _has_exact_keys(root_dict, _ROOT_KEYS):
		return null

	var sv_raw: Variant = root_dict["schema_version"]
	var st_raw: Variant = root_dict["status"]
	var src_raw: Variant = root_dict["source"]
	var roles_raw: Variant = root_dict["posture_clip_roles"]
	var periods_raw: Variant = root_dict["periods"]

	if not _is_int_value(sv_raw):
		return null
	if typeof(st_raw) != TYPE_STRING or typeof(src_raw) != TYPE_STRING:
		return null
	if not (roles_raw is Array) or not (periods_raw is Array):
		return null

	var parsed_roles: Array[StringName] = []
	for role_item in (roles_raw as Array):
		var rt: int = typeof(role_item)
		if rt != TYPE_STRING and rt != TYPE_STRING_NAME:
			return null
		var role_str: String = str(role_item).strip_edges()
		if role_str.is_empty():
			return null
		parsed_roles.append(StringName(role_str))

	var parsed_periods: Array[Dictionary] = []
	for p_item in (periods_raw as Array):
		if not (p_item is Dictionary):
			return null
		var p_dict: Dictionary = p_item as Dictionary
		if not _has_exact_keys(p_dict, _PERIOD_KEYS):
			return null
		var pid_raw: Variant = p_dict["id"]
		var u_arr_raw: Variant = p_dict["units"]
		if typeof(pid_raw) != TYPE_STRING or not (u_arr_raw is Array):
			return null

		var parsed_units: Array[Dictionary] = []
		for u_item in (u_arr_raw as Array):
			if not (u_item is Dictionary):
				return null
			var u_dict: Dictionary = u_item as Dictionary
			if not _has_exact_keys(u_dict, _UNIT_KEYS):
				return null
			var kind_raw: Variant = u_dict["kind"]
			var rak_raw: Variant = u_dict["rakahs"]
			if typeof(kind_raw) != TYPE_STRING or not _is_int_value(rak_raw):
				return null
			parsed_units.append({
				"kind": str(kind_raw),
				"rakahs": int(rak_raw),
			})

		parsed_periods.append({
			"id": str(pid_raw),
			"units": parsed_units,
		})

	var sched: PrayerSchedule = PrayerSchedule.new()
	sched.schema_version = int(sv_raw)
	sched.status = str(st_raw)
	sched.source = str(src_raw)
	sched.posture_clip_roles = parsed_roles
	sched.periods = parsed_periods
	return sched


static func from_json(path: String) -> PrayerSchedule:
	if path.strip_edges().is_empty() or not FileAccess.file_exists(path):
		return null
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var raw_text: String = f.get_as_text()
	f.close()

	var json := JSON.new()
	if json.parse(raw_text) != OK:
		return null
	var sched: PrayerSchedule = from_dict(json.data)
	if sched == null:
		return null
	if not sched.validate().is_empty():
		return null
	return sched
