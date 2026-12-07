class_name SwipeTest
extends Control
## The "50 swipes" acceptance test. It asks for a direction, records what TouchInput
## recognised, and writes user://swipe_test.csv plus a one-line summary.
## Directions: 13 up, 13 down, 12 left, 12 right, shuffled.

signal finished(summary: String)

const TOTAL := 50
const TIMEOUT_S := 4.0
const GAP_S := 0.7
const CSV_PATH := "user://swipe_test.csv"

var touch: TouchInput
var active := false
var last_summary := ""

var _order: Array[Vector2i] = []
var _i := -1
var _awaiting := false
var _wait := 0.0
var _gap := 0.0
var _correct := 0
var _wrong := 0
var _timeouts := 0
var _rows := PackedStringArray()
var _label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.offset_top = 90.0
	_label.offset_left = -300.0
	_label.offset_right = 300.0
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 40)
	_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 8)
	add_child(_label)


func start() -> void:
	_order.clear()
	for _n in 13:
		_order.append(Vector2i(0, -1))
		_order.append(Vector2i(0, 1))
	for _n in 12:
		_order.append(Vector2i(-1, 0))
		_order.append(Vector2i(1, 0))
	_order.resize(TOTAL)
	_order.shuffle()
	_i = -1
	_correct = 0
	_wrong = 0
	_timeouts = 0
	_rows = PackedStringArray(["n,expected,got,reaction_ms,swipe_ms"])
	active = true
	visible = true
	_awaiting = false
	_gap = 0.5
	if touch != null and not touch.swipe.is_connected(_on_swipe):
		touch.swipe.connect(_on_swipe)


func stop() -> void:
	active = false
	visible = false


func _process(delta: float) -> void:
	if not active:
		return
	if _awaiting:
		_wait += delta
		if _wait > TIMEOUT_S:
			_timeouts += 1
			_rows.append("%d,%s,timeout,,"  % [_i + 1, _name(_order[_i])])
			_awaiting = false
			_gap = GAP_S
	else:
		_gap -= delta
		if _gap <= 0.0:
			_next()


func _next() -> void:
	_i += 1
	if _i >= TOTAL:
		_finish()
		return
	_awaiting = true
	_wait = 0.0
	_label.text = "SWIPE %s   (%d / %d)" % [_name(_order[_i]).to_upper(), _i + 1, TOTAL]


func _on_swipe(dir: Vector2i) -> void:
	if not active or not _awaiting:
		return
	var ok := dir == _order[_i]
	if ok:
		_correct += 1
	else:
		_wrong += 1
	_rows.append("%d,%s,%s,%d,%d" % [_i + 1, _name(_order[_i]), _name(dir), int(_wait * 1000.0), touch.last_swipe_ms])
	_awaiting = false
	_gap = GAP_S
	_label.text = "OK" if ok else "READ AS %s" % _name(dir).to_upper()


func _finish() -> void:
	active = false
	last_summary = "swipe test: %d / %d read correctly, %d wrong direction, %d timeouts" % [_correct, TOTAL, _wrong, _timeouts]
	_label.text = last_summary
	var f := FileAccess.open(CSV_PATH, FileAccess.WRITE)
	if f != null:
		for line in _rows:
			f.store_line(line)
		f.store_line("# " + last_summary)
	finished.emit(last_summary)


func _name(dir: Vector2i) -> String:
	if dir == Vector2i(0, -1):
		return "up"
	if dir == Vector2i(0, 1):
		return "down"
	if dir == Vector2i(-1, 0):
		return "left"
	return "right"
