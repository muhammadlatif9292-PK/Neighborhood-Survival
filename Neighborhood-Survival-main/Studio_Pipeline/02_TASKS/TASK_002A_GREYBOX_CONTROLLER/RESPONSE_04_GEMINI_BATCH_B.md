# Gemini Response (RESPONSE_04_GEMINI_BATCH_B)
- URL: https://gemini.google.com/app/eeea81c99cb6834d?pli=1
- Blocks: 2

## Game/scripts/tuning.gd
Heading: `Game/scripts/tuning.gd`
```GDScript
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
	_def("touch.max_radius_px", 110.0, "px", "TASK_002A", 40.0, 300.0)
	_def("touch.swipe_min_distance_px", 52.0, "px", "TASK_002A", 16.0, 240.0)
	_def("touch.swipe_max_duration_s", 0.35, "s", "TASK_002A", 0.05, 1.5)
	_def("touch.swipe_max_angle_deg", 32.0, "deg", "TASK_002A", 5.0, 45.0)
	_def("touch.swipe_cooldown_s", 0.18, "s", "TASK_002A", 0.0, 1.0)
	_def("touch.look_channel_enabled", false, "bool", "TASK_002A")

	_def("camera.debug_look_enabled", false, "bool", "TASK_002A")
	_def_cam_profile("exploration", 5.0, 1.5, 0.0, -14.0, -60.0, 15.0, 70.0, 8.0, 5.0, "FOLLOW", 0.0, 6.0, 4.0, 0.35)
	_def_cam_profile("escape", 6.0, 1.8, 0.0, -10.0, -30.0, 5.0, 75.0, 10.0, 6.0, "FIXED", 4.0, 6.0, 4.0, 0.35)
	_def_cam_profile("combat", 3.8, 1.6, 0.0, -8.0, -60.0, 15.0, 62.0, 10.0, 8.0, "FOLLOW", 0.0, 6.0, 4.0, 0.25)
	_def_cam_profile("horror", 3.2, 1.4, 0.0, -6.0, -60.0, 15.0, 58.0, 6.0, 4.0, "FOLLOW", 0.0, 6.0, 4.0, 0.5)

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
```

## Game/scripts/player.gd
Heading: `Game/scripts/player.gd`
```GDScript
class_name Player
extends CharacterBody3D

enum GameplayMode { EXPLORATION, ESCAPE, COMBAT, HORROR }
enum LocomotionState { IDLE, MOVING, SPRINTING, AIRBORNE, VAULTING, SLIDING, DODGING, STAGGERED }
enum ActionIntent { JUMP, SLIDE, DODGE_LEFT, DODGE_RIGHT }

signal gameplay_mode_changed(old_mode: int, new_mode: int)
signal locomotion_state_changed(old_state: int, new_state: int)
signal jumped
signal landed(impact_speed: float)
signal slide_started
signal slide_ended
signal dodge_started(direction: int)
signal dodge_ended
signal staggered(duration: float)
signal stagger_ended
signal action_rejected(action: int, reason: StringName)

const _PLAYER_DEFAULTS := {
	"run_speed": 5.5,
	"sprint_speed": 7.5,
	"accel": 28.0,
	"decel": 32.0,
	"air_accel": 10.0,
	"turn_rate": 12.0,
	"jump_velocity": 6.2,
	"gravity": 18.0,
	"coyote_time": 0.12,
	"jump_buffer_time": 0.12,
	"slide_speed": 8.5,
	"slide_duration": 0.55,
	"slide_cooldown": 0.45,
	"slide_min_speed": 3.0,
	"dodge_speed": 9.0,
	"dodge_duration": 0.28,
	"dodge_cooldown": 0.35,
	"stagger_default": 0.5,
	"stagger_drag": 8.0,
	"idle_speed_threshold": 0.3,
	"sprint_enter_intent": 0.85,
	"sprint_exit_intent": 0.75,
}

const _MODE_DEFAULTS := {
	GameplayMode.EXPLORATION: {
		"speed_mult": 1.0,
		"sprint_enabled": true,
		"jump_enabled": true,
		"slide_enabled": true,
		"dodge_enabled": true,
	},
	GameplayMode.ESCAPE: {
		"speed_mult": 1.1,
		"sprint_enabled": true,
		"jump_enabled": true,
		"slide_enabled": true,
		"dodge_enabled": true,
	},
	GameplayMode.COMBAT: {
		"speed_mult": 0.85,
		"sprint_enabled": true,
		"jump_enabled": true,
		"slide_enabled": true,
		"dodge_enabled": true,
	},
	GameplayMode.HORROR: {
		"speed_mult": 0.6,
		"sprint_enabled": false,
		"jump_enabled": true,
		"slide_enabled": true,
		"dodge_enabled": true,
	},
}

var _gameplay_mode: int = GameplayMode.EXPLORATION
var _locomotion_state: int = LocomotionState.IDLE
var _move_intent: Vector2 = Vector2.ZERO
var _basis_yaw: float = 0.0
var _input_enabled: bool = true
var _constraint: MovementConstraint = null

var _sprint_latched: bool = false
var _was_on_floor: bool = false
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _just_jumped: bool = false

var _is_vaulting: bool = false
var _is_sliding: bool = false
var _slide_timer: float = 0.0
var _slide_cooldown_timer: float = 0.0
var _slide_dir: Vector3 = Vector3.FORWARD

var _is_dodging: bool = false
var _dodge_timer: float = 0.0
var _dodge_cooldown_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.RIGHT

var _is_staggering: bool = false
var _stagger_timer: float = 0.0


func set_gameplay_mode(mode: int) -> bool:
	if not GameplayMode.values().has(mode):
		return false
	if mode == _gameplay_mode:
		return true
	var old_mode := _gameplay_mode
	_gameplay_mode = mode
	if not _get_mode_bool("sprint_enabled", true):
		_sprint_latched = false
	if _is_sliding and not _get_mode_bool("slide_enabled", true):
		_end_slide()
	if _is_dodging and not _get_mode_bool("dodge_enabled", true):
		_end_dodge()
	gameplay_mode_changed.emit(old_mode, _gameplay_mode)
	return true


func get_gameplay_mode() -> int:
	return _gameplay_mode


func set_move_intent(intent: Vector2, basis_yaw: float = 0.0) -> void:
	_move_intent = intent.limit_length(1.0)
	_basis_yaw = basis_yaw


func get_move_intent() -> Vector2:
	return _move_intent


func request_action(action: int) -> bool:
	if not _input_enabled:
		action_rejected.emit(action, &"input_disabled")
		return false
	if is_staggered():
		action_rejected.emit(action, &"staggered")
		return false
	if _is_vaulting:
		action_rejected.emit(action, &"vaulting")
		return false

	match action:
		ActionIntent.JUMP:
			return _try_jump()
		ActionIntent.SLIDE:
			return _try_slide()
		ActionIntent.DODGE_LEFT:
			return _try_dodge(-1, action)
		ActionIntent.DODGE_RIGHT:
			return _try_dodge(1, action)
		_:
			action_rejected.emit(action, &"unknown_action")
			return false


func try_vault() -> bool:
	return false


func set_movement_constraint(c: MovementConstraint) -> void:
	_constraint = c


func clear_movement_constraint() -> void:
	_constraint = null


func apply_stagger(duration: float = -1.0, impulse: Vector3 = Vector3.ZERO) -> bool:
	var dur := duration if duration > 0.0 else _get_player_float("stagger_default", 0.5)
	if dur <= 0.0:
		return false
	if _is_sliding:
		_end_slide()
	if _is_dodging:
		_end_dodge()
	_jump_buffer_timer = 0.0
	_sprint_latched = false
	_is_staggering = true
	_stagger_timer = maxf(_stagger_timer, dur)
	velocity += impulse
	staggered.emit(dur)
	return true


func is_staggered() -> bool:
	return _is_staggering or _stagger_timer > 0.0


func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled
	if not _input_enabled:
		_move_intent = Vector2.ZERO
		_sprint_latched = false
		_jump_buffer_timer = 0.0


func get_locomotion_state() -> int:
	return _locomotion_state


func get_horizontal_velocity() -> Vector3:
	return Vector3(velocity.x, 0.0, velocity.z)


func get_speed_xz() -> float:
	return Vector2(velocity.x, velocity.z).length()


func is_grounded() -> bool:
	if not is_inside_tree():
		return false
	return is_on_floor()


func teleport(pos: Vector3, yaw: float = 0.0) -> void:
	if is_inside_tree():
		global_position = pos
	else:
		position = pos
	rotation = Vector3(0.0, yaw, 0.0)
	velocity = Vector3.ZERO
	_jump_buffer_timer = 0.0
	_coyote_timer = 0.0
	_sprint_latched = false
	_just_jumped = false
	if _is_sliding:
		_end_slide()
	if _is_dodging:
		_end_dodge()
	if _is_staggering:
		_is_staggering = false
		_stagger_timer = 0.0
		stagger_ended.emit()


func _physics_process(delta: float) -> void:
	_tick_timers(delta)

	var grounded_before := is_grounded()
	if grounded_before and not _just_jumped:
		_coyote_timer = _get_player_float("coyote_time", 0.12)
	_just_jumped = false

	if _jump_buffer_timer > 0.0 and not is_staggered() and not _is_vaulting:
		if _get_mode_bool("jump_enabled", true) and (grounded_before or _coyote_timer > 0.0):
			_execute_jump()

	var effective_intent := _move_intent if _input_enabled else Vector2.ZERO
	_update_sprint_latch(effective_intent)

	if _is_staggering:
		_step_stagger_motion(delta)
	elif _is_sliding:
		_step_slide_motion(delta)
	elif _is_dodging:
		_step_dodge_motion(delta)
	else:
		_step_standard_motion(delta, effective_intent, grounded_before)

	if not grounded_before or velocity.y > 0.0:
		velocity.y -= _get_player_float("gravity", 18.0) * delta

	var pre_land_vy := velocity.y
	if is_inside_tree():
		move_and_slide()
	_apply_lateral_bounds()

	var grounded_after := is_grounded()
	if grounded_after and not _was_on_floor:
		landed.emit(absf(pre_land_vy))
	_was_on_floor = grounded_after

	_resolve_locomotion_state(grounded_after)


func _tick_timers(delta: float) -> void:
	if _coyote_timer > 0.0:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
	if _jump_buffer_timer > 0.0:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	if _slide_cooldown_timer > 0.0:
		_slide_cooldown_timer = maxf(0.0, _slide_cooldown_timer - delta)
	if _dodge_cooldown_timer > 0.0:
		_dodge_cooldown_timer = maxf(0.0, _dodge_cooldown_timer - delta)

	if _is_staggering:
		_stagger_timer -= delta
		if _stagger_timer <= 0.0:
			_stagger_timer = 0.0
			_is_staggering = false
			stagger_ended.emit()

	if _is_sliding:
		_slide_timer -= delta
		if _slide_timer <= 0.0:
			_end_slide()

	if _is_dodging:
		_dodge_timer -= delta
		if _dodge_timer <= 0.0:
			_end_dodge()


func _update_sprint_latch(intent: Vector2) -> void:
	var sprint_enabled := _get_mode_bool("sprint_enabled", true)
	if not sprint_enabled or not _input_enabled or _is_staggering:
		_sprint_latched = false
		return
	var intent_len := intent.length()
	var enter_t := _get_player_float("sprint_enter_intent", 0.85)
	var exit_t := _get_player_float("sprint_exit_intent", 0.75)
	if _sprint_latched:
		if intent_len < exit_t:
			_sprint_latched = false
	else:
		if intent_len >= enter_t:
			_sprint_latched = true


func _step_stagger_motion(delta: float) -> void:
	var drag := _get_player_float("stagger_drag", 8.0)
	var horiz := get_horizontal_velocity()
	var new_horiz := horiz.move_toward(Vector3.ZERO, drag * delta)
	velocity.x = new_horiz.x
	velocity.z = new_horiz.z


func _step_slide_motion(_delta: float) -> void:
	var slide_spd := _get_player_float("slide_speed", 8.5)
	if _constraint != null and _constraint.lock_heading:
		var fwd := _flat_unit(_constraint.forward_axis, Vector3.FORWARD)
		var lat := _flat_unit(_constraint.lateral_axis, Vector3.RIGHT)
		var eff_x := _move_intent.x if _input_enabled else 0.0
		var v := fwd * maxf(slide_spd, _constraint.forward_speed) + lat * (eff_x * _constraint.lateral_speed * 0.5)
		velocity.x = v.x
		velocity.z = v.z
	else:
		velocity.x = _slide_dir.x * slide_spd
		velocity.z = _slide_dir.z * slide_spd


func _step_dodge_motion(_delta: float) -> void:
	var dodge_spd := _get_player_float("dodge_speed", 9.0)
	if _constraint != null and _constraint.lock_heading:
		var fwd := _flat_unit(_constraint.forward_axis, Vector3.FORWARD)
		var v := fwd * _constraint.forward_speed + _dodge_dir * dodge_spd
		velocity.x = v.x
		velocity.z = v.z
	else:
		velocity.x = _dodge_dir.x * dodge_spd
		velocity.z = _dodge_dir.z * dodge_spd


func _step_standard_motion(delta: float, intent: Vector2, grounded: bool) -> void:
	var horiz := get_horizontal_velocity()
	var accel := _get_player_float("accel", 28.0) if grounded else _get_player_float("air_accel", 10.0)
	var decel := _get_player_float("decel", 32.0) if grounded else _get_player_float("air_accel", 10.0)
	var turn_rate := _get_player_float("turn_rate", 12.0)

	if _constraint != null and _constraint.lock_heading:
		var fwd := _flat_unit(_constraint.forward_axis, Vector3.FORWARD)
		var lat := _flat_unit(_constraint.lateral_axis, Vector3.RIGHT)
		var target_xz := fwd * _constraint.forward_speed + lat * (intent.x * _constraint.lateral_speed)
		var new_horiz := horiz.move_toward(target_xz, accel * delta)
		velocity.x = new_horiz.x
		velocity.z = new_horiz.z
		_rotate_toward_dir(fwd, turn_rate, delta)
		return

	var intent_len := intent.length()
	var wish_dir := Vector3.ZERO
	if intent_len > 0.001:
		var local_dir := Vector3(intent.x, 0.0, intent.y).normalized()
		wish_dir = (Basis(Vector3.UP, _basis_yaw) * local_dir).normalized()

	var speed_mult := _get_mode_float("speed_mult", 1.0)
	var base_speed := _get_player_float("sprint_speed", 7.5) if _sprint_latched else _get_player_float("run_speed", 5.5)
	var target_vel := wish_dir * (base_speed * speed_mult * intent_len)
	var rate := accel if intent_len > 0.001 else decel
	var next_horiz := horiz.move_toward(target_vel, rate * delta)
	velocity.x = next_horiz.x
	velocity.z = next_horiz.z

	if wish_dir.length_squared() > 0.0001:
		_rotate_toward_dir(wish_dir, turn_rate, delta)


func _rotate_toward_dir(dir: Vector3, turn_rate: float, delta: float) -> void:
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(turn_rate * delta, 0.0, 1.0))


func _apply_lateral_bounds() -> void:
	if _constraint == null or not _constraint.use_lateral_bounds:
		return
	var lat := _flat_unit(_constraint.lateral_axis, Vector3.RIGHT)
	var pos := global_position if is_inside_tree() else position
	var rel := pos - _constraint.path_origin
	var lat_disp := rel.dot(lat)
	var clamped := clampf(lat_disp, _constraint.lateral_min, _constraint.lateral_max)
	var correction := clamped - lat_disp
	if absf(correction) > 0.00001:
		var next_pos := pos + lat * correction
		if is_inside_tree():
			global_position = next_pos
		else:
			position = next_pos
		var lat_vel := velocity.dot(lat)
		if (correction > 0.0 and lat_vel < 0.0) or (correction < 0.0 and lat_vel > 0.0):
			velocity -= lat * lat_vel


func _resolve_locomotion_state(grounded: bool) -> void:
	var next_state := LocomotionState.IDLE
	var speed_xz := get_speed_xz()
	var idle_thresh := _get_player_float("idle_speed_threshold", 0.3)
	var run_spd := _get_player_float("run_speed", 5.5)
	var speed_mult := _get_mode_float("speed_mult", 1.0)
	var sprint_enabled := _get_mode_bool("sprint_enabled", true)

	if _is_staggering:
		next_state = LocomotionState.STAGGERED
	elif _is_vaulting:
		next_state = LocomotionState.VAULTING
	elif _is_sliding:
		next_state = LocomotionState.SLIDING
	elif _is_dodging:
		next_state = LocomotionState.DODGING
	elif not grounded:
		next_state = LocomotionState.AIRBORNE
	elif sprint_enabled and _sprint_latched and speed_xz >= 0.9 * run_spd * speed_mult:
		next_state = LocomotionState.SPRINTING
	elif speed_xz >= idle_thresh:
		next_state = LocomotionState.MOVING
	else:
		next_state = LocomotionState.IDLE

	if next_state != _locomotion_state:
		var old_state := _locomotion_state
		_locomotion_state = next_state
		locomotion_state_changed.emit(old_state, _locomotion_state)


func _try_jump() -> bool:
	if not _get_mode_bool("jump_enabled", true):
		action_rejected.emit(ActionIntent.JUMP, &"mode_disabled")
		return false
	if is_grounded() or _coyote_timer > 0.0:
		_execute_jump()
		return true
	_jump_buffer_timer = _get_player_float("jump_buffer_time", 0.12)
	return true


func _execute_jump() -> void:
	if _is_sliding:
		_end_slide()
	if _is_dodging:
		_end_dodge()
	velocity.y = _get_player_float("jump_velocity", 6.2)
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_just_jumped = true
	jumped.emit()


func _try_slide() -> bool:
	if not _get_mode_bool("slide_enabled", true):
		action_rejected.emit(ActionIntent.SLIDE, &"mode_disabled")
		return false
	if _is_sliding:
		action_rejected.emit(ActionIntent.SLIDE, &"already_sliding")
		return false
	if _is_dodging:
		action_rejected.emit(ActionIntent.SLIDE, &"dodging")
		return false
	if _slide_cooldown_timer > 0.0:
		action_rejected.emit(ActionIntent.SLIDE, &"cooldown")
		return false
	if not is_grounded():
		action_rejected.emit(ActionIntent.SLIDE, &"airborne")
		return false
	var min_spd := _get_player_float("slide_min_speed", 3.0)
	if get_speed_xz() < min_spd:
		action_rejected.emit(ActionIntent.SLIDE, &"speed_too_low")
		return false

	var horiz := get_horizontal_velocity()
	if horiz.length_squared() > 0.0001:
		_slide_dir = horiz.normalized()
	else:
		_slide_dir = -global_transform.basis.z.normalized() if is_inside_tree() else Vector3.FORWARD
	_is_sliding = true
	_slide_timer = _get_player_float("slide_duration", 0.55)
	var slide_spd := _get_player_float("slide_speed", 8.5)
	velocity.x = _slide_dir.x * slide_spd
	velocity.z = _slide_dir.z * slide_spd
	slide_started.emit()
	return true


func _end_slide() -> void:
	if not _is_sliding:
		return
	_is_sliding = false
	_slide_timer = 0.0
	_slide_cooldown_timer = _get_player_float("slide_cooldown", 0.45)
	slide_ended.emit()


func _try_dodge(dir_sign: int, action: int) -> bool:
	if not _get_mode_bool("dodge_enabled", true):
		action_rejected.emit(action, &"mode_disabled")
		return false
	if _is_dodging:
		action_rejected.emit(action, &"already_dodging")
		return false
	if _is_sliding:
		action_rejected.emit(action, &"sliding")
		return false
	if _dodge_cooldown_timer > 0.0:
		action_rejected.emit(action, &"cooldown")
		return false

	if _constraint != null and _constraint.lock_heading:
		_dodge_dir = _flat_unit(_constraint.lateral_axis, Vector3.RIGHT) * float(dir_sign)
	else:
		_dodge_dir = (Basis(Vector3.UP, _basis_yaw) * Vector3(float(dir_sign), 0.0, 0.0)).normalized()

	_is_dodging = true
	_dodge_timer = _get_player_float("dodge_duration", 0.28)
	var dodge_spd := _get_player_float("dodge_speed", 9.0)
	if _constraint != null and _constraint.lock_heading:
		var fwd := _flat_unit(_constraint.forward_axis, Vector3.FORWARD)
		var v := fwd * _constraint.forward_speed + _dodge_dir * dodge_spd
		velocity.x = v.x
		velocity.z = v.z
	else:
		velocity.x = _dodge_dir.x * dodge_spd
		velocity.z = _dodge_dir.z * dodge_spd
	dodge_started.emit(dir_sign)
	return true


func _end_dodge() -> void:
	if not _is_dodging:
		return
	_is_dodging = false
	_dodge_timer = 0.0
	_dodge_cooldown_timer = _get_player_float("dodge_cooldown", 0.35)
	dodge_ended.emit()


func _flat_unit(v: Vector3, fallback: Vector3) -> Vector3:
	var flat := Vector3(v.x, 0.0, v.z)
	if flat.length_squared() < 0.0001:
		return fallback
	return flat.normalized()


func _mode_key(mode: int) -> String:
	var keys := GameplayMode.keys()
	if mode >= 0 and mode < keys.size():
		return str(keys[mode]).to_lower()
	return str(keys[0]).to_lower()


func _get_tuning() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/Tuning")


func _get_player_float(field: String, fallback: float) -> float:
	var def_val := float(_PLAYER_DEFAULTS.get(field, fallback))
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", "player." + field, def_val))
	return def_val


func _get_mode_float(field: String, fallback: float) -> float:
	var mode_dict: Dictionary = _MODE_DEFAULTS.get(_gameplay_mode, {}) as Dictionary
	var def_val := float(mode_dict.get(field, fallback))
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", "modes.%s.%s" % [_mode_key(_gameplay_mode), field], def_val))
	return def_val


func _get_mode_bool(field: String, fallback: bool) -> bool:
	var mode_dict: Dictionary = _MODE_DEFAULTS.get(_gameplay_mode, {}) as Dictionary
	var def_val := bool(mode_dict.get(field, fallback))
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_bool"):
		return bool(tuning.call("get_bool", "modes.%s.%s" % [_mode_key(_gameplay_mode), field], def_val))
	return def_val
```
