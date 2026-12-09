extends Node

const PATH := "res://configuration/tuning.json"
const REQUIRED_SCHEMA := 2
const LEGACY_CAMERA_PROFILES := ["exploration", "escape", "combat", "horror"]

signal reloaded(ok: bool)

var loaded: bool = false
var schema_version: int = 0
var last_issues: PackedStringArray = PackedStringArray()
var last_sha256: String = ""

var _defaults: Dictionary = {}
var _values: Dictionary = {}
var _meta: Dictionary = {}


func _init() -> void:
	_build_defaults()
	_reset_to_defaults()


func _ready() -> void:
	if get_tree() != null:
		reload()


func reload() -> bool:
	_reset_to_defaults()
	loaded = false
	schema_version = 0
	last_sha256 = ""
	var issues := PackedStringArray()

	if not FileAccess.file_exists(PATH):
		issues.append("missing_file:" + PATH)
		return _finalize_reload(issues)

	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		issues.append("open_failed:" + str(FileAccess.get_open_error()))
		return _finalize_reload(issues)

	var raw_text := file.get_as_text()
	file.close()
	last_sha256 = raw_text.sha256_text()

	var json := JSON.new()
	var parse_err := json.parse(raw_text)
	if parse_err != OK:
		issues.append("json_parse_error:line_%d:%s" % [json.get_error_line(), json.get_error_message()])
		return _finalize_reload(issues)

	var root_data: Variant = json.data
	if not (root_data is Dictionary):
		issues.append("root_not_dictionary")
		return _finalize_reload(issues)

	var root_dict := root_data as Dictionary
	if not root_dict.has("schema_version"):
		issues.append("missing_schema_version")
	else:
		schema_version = int(root_dict["schema_version"])
		if schema_version != REQUIRED_SCHEMA:
			issues.append("schema_mismatch:expected_%d_got_%d" % [REQUIRED_SCHEMA, schema_version])

	var parsed_values: Dictionary = {}
	var parsed_meta: Dictionary = {}
	_flatten_root(root_dict, parsed_values, parsed_meta, issues)

	for key in _defaults.keys():
		if not parsed_values.has(key):
			issues.append("missing_key:" + str(key))

	_validate_parsed(parsed_values, parsed_meta, issues)

	if issues.is_empty():
		for key in parsed_values.keys():
			_values[key] = parsed_values[key]
		for key in parsed_meta.keys():
			_meta[key] = parsed_meta[key]
		loaded = true
	else:
		_reset_to_defaults()
		loaded = false

	return _finalize_reload(issues)


func _finalize_reload(issues: PackedStringArray) -> bool:
	last_issues = issues
	if loaded:
		print("TUNING_OK schema=%d keys=%d sha256=%s" % [schema_version, _values.size(), last_sha256.substr(0, 12)])
	else:
		print("TUNING_INVALID " + "; ".join(last_issues))
	reloaded.emit(loaded)
	return loaded


func has_key(key: String) -> bool:
	var resolved := _resolve_key(key)
	if _values.has(resolved):
		return true
	var prefix := resolved + "."
	for k in _values.keys():
		if str(k).begins_with(prefix):
			return true
	return false


func get_value(key: String, default_val: Variant = null) -> Variant:
	var resolved := _resolve_key(key)
	if _values.has(resolved):
		return _values[resolved]
	if _defaults.has(resolved):
		return _defaults[resolved]["value"]
	return default_val


func get_float(key: String, default_val: float = 0.0) -> float:
	var val: Variant = get_value(key, default_val)
	if val is float or val is int:
		return float(val)
	return default_val


func get_bool(key: String, default_val: bool = false) -> bool:
	var val: Variant = get_value(key, default_val)
	if val is bool:
		return val
	return default_val


func get_int(key: String, default_val: int = 0) -> int:
	var val: Variant = get_value(key, default_val)
	if val is int or val is float:
		return int(val)
	return default_val


func get_str(key: String, default_val: String = "") -> String:
	var val: Variant = get_value(key, default_val)
	if val is String:
		return val
	if val != null:
		return str(val)
	return default_val


func get_dict(key: String, default_val: Dictionary = {}) -> Dictionary:
	var resolved := _resolve_key(key)
	if _values.has(resolved) and _values[resolved] is Dictionary:
		return (_values[resolved] as Dictionary).duplicate(true)

	var prefix := resolved + "."
	var result: Dictionary = {}
	for k in _values.keys():
		var full_key := str(k)
		if not full_key.begins_with(prefix):
			continue
		var rel := full_key.substr(prefix.length())
		var parts := rel.split(".")
		_assign_nested(result, parts, _values[k])

	if result.is_empty():
		return default_val.duplicate(true)
	return result


func source_of(key: String) -> String:
	var resolved := _resolve_key(key)
	if _meta.has(resolved):
		var m := _meta[resolved] as Dictionary
		return str(m.get("source", "DEFAULT"))
	if _defaults.has(resolved):
		var d := _defaults[resolved] as Dictionary
		return str(d.get("source", "DEFAULT"))
	return ""


func unit_of(key: String) -> String:
	var resolved := _resolve_key(key)
	if _meta.has(resolved):
		var m := _meta[resolved] as Dictionary
		return str(m.get("unit", ""))
	if _defaults.has(resolved):
		var d := _defaults[resolved] as Dictionary
		return str(d.get("unit", ""))
	return ""


func validate() -> PackedStringArray:
	var issues := PackedStringArray()
	if not last_issues.is_empty():
		for item in last_issues:
			issues.append(item)
		return issues
	if schema_version != REQUIRED_SCHEMA:
		issues.append("schema_mismatch:expected_%d_got_%d" % [REQUIRED_SCHEMA, schema_version])
	for key in _defaults.keys():
		if not _values.has(key):
			issues.append("missing_key:" + str(key))
	_validate_parsed(_values, _meta, issues)
	return issues


func snapshot() -> Dictionary:
	return _values.duplicate(true)


func _resolve_key(key: String) -> String:
	if key.begins_with("camera.") and not key.begins_with("camera.profiles.") and key != "camera.debug_look_enabled":
		var rest := key.substr("camera.".length())
		var head := rest.split(".")[0]
		if LEGACY_CAMERA_PROFILES.has(head):
			var migrated := "camera.profiles." + rest
			push_warning("Tuning: legacy key '%s' mapped to '%s'" % [key, migrated])
			return migrated
	return key


func _assign_nested(target: Dictionary, parts: PackedStringArray, value: Variant) -> void:
	var cursor: Dictionary = target
	for i in range(parts.size() - 1):
		var seg := parts[i]
		if not cursor.has(seg) or not (cursor[seg] is Dictionary):
			cursor[seg] = {}
		cursor = cursor[seg] as Dictionary
	cursor[parts[parts.size() - 1]] = value


func _flatten_root(root_dict: Dictionary, out_values: Dictionary, out_meta: Dictionary, issues: PackedStringArray) -> void:
	for top_key in root_dict.keys():
		var key_str := str(top_key)
		if key_str == "schema_version":
			continue
		var section: Variant = root_dict[top_key]
		if key_str == "camera" and section is Dictionary:
			_flatten_camera_section(section as Dictionary, out_values, out_meta, issues)
		elif section is Dictionary:
			_flatten_node(key_str, section as Dictionary, out_values, out_meta, issues)
		else:
			out_values[key_str] = section
			out_meta[key_str] = { "unit": "", "source": "RAW", "status": "TEST" }


func _flatten_camera_section(cam_dict: Dictionary, out_values: Dictionary, out_meta: Dictionary, issues: PackedStringArray) -> void:
	for k in cam_dict.keys():
		var k_str := str(k)
		var entry: Variant = cam_dict[k]
		if k_str == "profiles" and entry is Dictionary:
			_flatten_node("camera.profiles", entry as Dictionary, out_values, out_meta, issues)
		elif LEGACY_CAMERA_PROFILES.has(k_str) and entry is Dictionary:
			push_warning("Tuning: legacy flat camera.%s detected in tuning.json; mapping to camera.profiles.%s" % [k_str, k_str])
			_flatten_node("camera.profiles." + k_str, entry as Dictionary, out_values, out_meta, issues)
		elif entry is Dictionary:
			_flatten_node("camera." + k_str, entry as Dictionary, out_values, out_meta, issues)
		else:
			out_values["camera." + k_str] = entry
			out_meta["camera." + k_str] = { "unit": "", "source": "RAW", "status": "TEST" }


func _flatten_node(prefix: String, node: Dictionary, out_values: Dictionary, out_meta: Dictionary, issues: PackedStringArray) -> void:
	if _is_leaf_entry(node):
		out_values[prefix] = node["value"]
		var meta: Dictionary = {
			"unit": str(node.get("unit", "")),
			"source": str(node.get("source", "")),
			"status": str(node.get("status", "")),
		}
		if node.has("min"):
			meta["min"] = node["min"]
		if node.has("max"):
			meta["max"] = node["max"]
		if node.has("allowed"):
			meta["allowed"] = node["allowed"]
		out_meta[prefix] = meta
		return

	if node.is_empty():
		issues.append("empty_section:" + prefix)
		return

	for child_key in node.keys():
		var child_path := prefix + "." + str(child_key)
		var child_val: Variant = node[child_key]
		if child_val is Dictionary:
			_flatten_node(child_path, child_val as Dictionary, out_values, out_meta, issues)
		else:
			out_values[child_path] = child_val
			out_meta[child_path] = { "unit": "", "source": "RAW", "status": "TEST" }


func _is_leaf_entry(d: Dictionary) -> bool:
	return d.has("value") and (d.has("unit") or d.has("source") or d.has("status") or d.has("min") or d.has("max") or d.has("allowed"))


func _validate_parsed(vals: Dictionary, metas: Dictionary, issues: PackedStringArray) -> void:
	for k in vals.keys():
		var key := str(k)
		var val: Variant = vals[k]
		var meta: Dictionary = metas.get(key, {}) as Dictionary
		var def_entry: Dictionary = _defaults.get(key, {}) as Dictionary

		if not def_entry.is_empty():
			var def_val: Variant = def_entry["value"]
			if def_val is bool and not (val is bool):
				issues.append("type_mismatch_bool:" + key)
				continue
			if def_val is String and not (val is String):
				issues.append("type_mismatch_string:" + key)
				continue
			if (def_val is float or def_val is int) and not (val is float or val is int):
				issues.append("type_mismatch_number:" + key)
				continue

		var min_v: Variant = meta.get("min", def_entry.get("min", null))
		var max_v: Variant = meta.get("max", def_entry.get("max", null))
		if (val is float or val is int):
			var num := float(val)
			if is_nan(num) or is_inf(num):
				issues.append("non_finite:" + key)
			else:
				if min_v != null and num < float(min_v):
					issues.append("below_min:%s=%s<%s" % [key, str(val), str(min_v)])
				if max_v != null and num > float(max_v):
					issues.append("above_max:%s=%s>%s" % [key, str(val), str(max_v)])

		var allowed: Variant = meta.get("allowed", def_entry.get("allowed", null))
		if allowed is Array:
			if not (allowed as Array).has(val):
				issues.append("invalid_enum:%s=%s" % [key, str(val)])

	if vals.has("player.sprint_enter_intent") and vals.has("player.sprint_exit_intent"):
		if float(vals["player.sprint_exit_intent"]) > float(vals["player.sprint_enter_intent"]):
			issues.append("invalid_hysteresis:sprint_exit_gt_enter")


func _reset_to_defaults() -> void:
	_values.clear()
	_meta.clear()
	for k in _defaults.keys():
		var entry := _defaults[k] as Dictionary
		_values[k] = entry["value"]
		_meta[k] = entry.duplicate(true)


func _def(key: String, val: Variant, unit: String, source: String, min_v: Variant = null, max_v: Variant = null, allowed: Variant = null) -> void:
	var entry: Dictionary = {
		"value": val,
		"unit": unit,
		"source": source,
		"status": "TEST",
	}
	if min_v != null:
		entry["min"] = min_v
	if max_v != null:
		entry["max"] = max_v
	if allowed != null:
		entry["allowed"] = allowed
	_defaults[key] = entry


func _def_cam_profile(name_key: String, dist: float, h: float, shoulder: float, pitch: float, pmin: float, pmax: float, fov_v: float, follow: float, yaw_r: float, yaw_m: String, look_dist: float, look_ref: float, look_rate: float, blend: float) -> void:
	var p := "camera.profiles." + name_key + "."
	_def(p + "distance", dist, "m", "TASK_002A", 1.0, 15.0)
	_def(p + "height", h, "m", "TASK_002A", 0.5, 5.0)
	_def(p + "shoulder_offset", shoulder, "m", "TASK_002A", -2.0, 2.0)
	_def(p + "pitch_deg", pitch, "deg", "TASK_002A", -80.0, 45.0)
	_def(p + "pitch_min_deg", pmin, "deg", "TASK_002A", -85.0, 0.0)
	_def(p + "pitch_max_deg", pmax, "deg", "TASK_002A", -30.0, 60.0)
	_def(p + "fov", fov_v, "deg", "TASK_002A", 35.0, 110.0)
	_def(p + "follow_rate", follow, "1/s", "TASK_002A", 0.5, 30.0)
	_def(p + "yaw_rate", yaw_r, "1/s", "TASK_002A", 0.5, 30.0)
	_def(p + "yaw_mode", yaw_m, "enum", "TASK_002A", null, null, ["FOLLOW", "FIXED", "MANUAL"])
	_def(p + "look_ahead_distance", look_dist, "m", "TASK_002A", 0.0, 12.0)
	_def(p + "look_ahead_speed_ref", look_ref, "m/s", "TASK_002A", 0.5, 20.0)
	_def(p + "look_ahead_rate", look_rate, "1/s", "TASK_002A", 0.5, 20.0)
	_def(p + "blend_time", blend, "s", "TASK_002A", 0.0, 3.0)


func _def_mode(mode_name: String, speed_mult: float, sprint_en: bool, jump_en: bool, slide_en: bool, dodge_en: bool) -> void:
	var p := "modes." + mode_name + "."
	_def(p + "speed_mult", speed_mult, "ratio", "TASK_002A", 0.2, 2.0)
	_def(p + "sprint_enabled", sprint_en, "bool", "TASK_002A")
	_def(p + "jump_enabled", jump_en, "bool", "TASK_002A")
	_def(p + "slide_enabled", slide_en, "bool", "TASK_002A")
	_def(p + "dodge_enabled", dodge_en, "bool", "TASK_002A")


func _build_defaults() -> void:
	_defaults.clear()
	_def("player.run_speed", 5.5, "m/s", "TASK_002A", 1.0, 15.0)
	_def("player.sprint_speed", 7.5, "m/s", "TASK_002A", 2.0, 20.0)
	_def("player.accel", 28.0, "m/s^2", "TASK_002A", 1.0, 100.0)
	_def("player.decel", 32.0, "m/s^2", "TASK_002A", 1.0, 100.0)
	_def("player.air_accel", 10.0, "m/s^2", "TASK_002A", 0.0, 50.0)
	_def("player.turn_rate", 12.0, "rad/s", "TASK_002A", 1.0, 40.0)
	_def("player.jump_velocity", 6.2, "m/s", "TASK_002A", 1.0, 20.0)
	_def("player.gravity", 18.0, "m/s^2", "TASK_002A", 1.0, 50.0)
	_def("player.coyote_time", 0.12, "s", "TASK_002A", 0.0, 0.5)
	_def("player.jump_buffer_time", 0.12, "s", "TASK_002A", 0.0, 0.5)
	_def("player.slide_speed", 8.5, "m/s", "TASK_002A", 2.0, 20.0)
	_def("player.slide_duration", 0.55, "s", "TASK_002A", 0.1, 2.0)
	_def("player.slide_cooldown", 0.45, "s", "TASK_002A", 0.0, 5.0)
	_def("player.slide_min_speed", 3.0, "m/s", "TASK_002A", 0.0, 12.0)
	_def("player.dodge_speed", 9.0, "m/s", "TASK_002A", 2.0, 25.0)
	_def("player.dodge_duration", 0.28, "s", "TASK_002A", 0.05, 1.5)
	_def("player.dodge_cooldown", 0.35, "s", "TASK_002A", 0.0, 5.0)
	_def("player.stagger_default", 0.5, "s", "TASK_002A", 0.05, 5.0)
	_def("player.stagger_drag", 8.0, "m/s^2", "TASK_002A", 0.0, 50.0)
	_def("player.idle_speed_threshold", 0.3, "m/s", "TASK_002A", 0.01, 2.0)
	_def("player.sprint_enter_intent", 0.85, "ratio", "TASK_002A", 0.5, 1.0)
	_def("player.sprint_exit_intent", 0.75, "ratio", "TASK_002A", 0.3, 0.95)

	_def("touch.deadzone_px", 12.0, "px", "TASK_002A", 0.0, 64.0)
	_def("touch.max_radius_px", 90.0, "px", "TASK_002A", 40.0, 300.0)
	_def("touch.swipe_min_distance_px", 52.0, "px", "TASK_002A", 16.0, 240.0)
	_def("touch.swipe_max_duration_s", 0.35, "s", "TASK_002A", 0.05, 1.5)
	_def("touch.swipe_max_angle_deg", 32.0, "deg", "TASK_002A", 5.0, 45.0)
	_def("touch.swipe_cooldown_s", 0.18, "s", "TASK_002A", 0.0, 1.0)
	_def("touch.look_channel_enabled", true, "bool", "TASK_002A")
	_def("touch.look_sensitivity_x", 0.22, "deg/dp", "TASK_002A", 0.05, 1.5)
	_def("touch.look_sensitivity_y", 0.16, "deg/dp", "TASK_002A", 0.05, 1.5)

	_def("camera.debug_look_enabled", true, "bool", "TASK_002A")
	_def_cam_profile("exploration", 5.0, 1.5, 0.0, -14.0, -60.0, 15.0, 70.0, 8.0, 5.0, "MANUAL", 0.0, 6.0, 4.0, 0.35)
	_def_cam_profile("escape", 6.0, 1.8, 0.0, -10.0, -30.0, 5.0, 75.0, 10.0, 6.0, "FIXED", 4.0, 6.0, 4.0, 0.35)
	_def_cam_profile("combat", 3.8, 1.6, 0.0, -8.0, -60.0, 15.0, 62.0, 10.0, 8.0, "MANUAL", 0.0, 6.0, 4.0, 0.25)
	_def_cam_profile("horror", 3.2, 1.4, 0.0, -6.0, -60.0, 15.0, 58.0, 6.0, 4.0, "MANUAL", 0.0, 6.0, 4.0, 0.5)

	_def_mode("exploration", 1.0, true, true, true, true)
	_def_mode("escape", 1.1, true, true, true, true)
	_def_mode("combat", 0.85, true, true, true, true)
	_def_mode("horror", 0.6, false, true, true, true)

	_def("escape.forward_speed", 6.0, "m/s", "TASK_002A", 1.0, 20.0)
	_def("escape.lateral_speed", 5.0, "m/s", "TASK_002A", 1.0, 15.0)
	_def("escape.half_width", 7.0, "m", "TASK_002A", 1.5, 30.0)

	_def("ui.min_touch_dp", 48, "dp", "DEC-012", 44, 96)
	_def("ui.cutout_margin_dp", 8, "dp", "DEC-012", 0, 32)
	_def("ui.fallback_dpi", 320, "dpi", "TECNO_BG6_ADB", 120, 640)
	_def("ui.watermark_alpha", 0.55, "ratio", "BUILD-1", 0.1, 1.0)

	_def("perf.frame_budget_ms", 33.3, "ms", "TECNO_BG6_ADB", 8.0, 100.0)
	_def("perf.test_duration_s", 600, "s", "TASK_002A", 10, 3600)
	_def("perf.hitch_ms", 50.0, "ms", "TASK_002A", 16.7, 250.0)

	_def("system.default_res_height", 576, "px", "DEC-012", 324, 720)
