extends Node
## Autoload "Tuning". Every gameplay number is read through here (BUILD-2 rule 6).
## Values live in res://data/tuning.json. If the file is missing (for example an export
## preset that skips *.json) the in-code defaults are used and `loaded` stays false,
## which the debug overlay shows so you notice it on the device.

const PATH := "res://data/tuning.json"

var loaded := false
var _data: Dictionary = {}


func _ready() -> void:
	reload()


func reload() -> void:
	_data = {}
	loaded = false
	if not FileAccess.file_exists(PATH):
		push_warning("Tuning: %s not found, using in-code defaults" % PATH)
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		push_warning("Tuning: could not open %s" % PATH)
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		_data = parsed
		loaded = true
	else:
		push_error("Tuning: %s is not valid JSON" % PATH)


## Tuning.v("player.run_speed", 6.0). Accepts {"value": x, ...} entries or bare values.
func v(key: String, default: Variant) -> Variant:
	var node: Variant = _data
	for part in key.split("."):
		if node is Dictionary and (node as Dictionary).has(part):
			node = (node as Dictionary)[part]
		else:
			return default
	if node is Dictionary and (node as Dictionary).has("value"):
		return (node as Dictionary)["value"]
	return node


func f(key: String, default: float) -> float:
	return float(v(key, default))
