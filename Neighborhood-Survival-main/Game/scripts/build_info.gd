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
