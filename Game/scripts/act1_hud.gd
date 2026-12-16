extends Control

## Minimal non-blocking in-world HUD for the Act 1 playable lab.

var _touch_input: Node = null
var _title_label: Label = null
var _objective_label: Label = null
var _alert_label: Label = null
var _hint_label: Label = null
var _alert_elapsed: float = 0.0
var _alert_active: bool = false
var _last_stick_active: bool = false
var _last_stick_current: Vector2 = Vector2.ZERO
var _redraw_count: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	_ignore_all_input(self)
	set_process(true)


func bind_touch_input(value: Node) -> void:
	_touch_input = value


func set_stage(title: String, objective: String) -> void:
	if _title_label != null:
		_title_label.text = title
	if _objective_label != null:
		_objective_label.text = objective


func show_alert(message: String) -> void:
	if _alert_label == null:
		return
	_alert_label.text = message
	_alert_label.visible = true
	_alert_label.modulate.a = 1.0
	_alert_elapsed = 0.0
	_alert_active = true


func get_redraw_count_for_test() -> int:
	return _redraw_count


func reset_redraw_count_for_test() -> void:
	_redraw_count = 0


func _process(delta: float) -> void:
	if _alert_active and _alert_label != null:
		_alert_elapsed += delta
		if _alert_elapsed > 2.6:
			_alert_label.modulate.a = clampf(1.0 - (_alert_elapsed - 2.6) / 1.2, 0.0, 1.0)
		if _alert_elapsed >= 3.8:
			_alert_label.visible = false
			_alert_active = false
	var stick_active := false
	var stick_current := Vector2.ZERO
	if _touch_input != null and is_instance_valid(_touch_input) and _touch_input.has_method("get_left_stick_state"):
		var stick: Dictionary = _touch_input.call("get_left_stick_state")
		stick_active = bool(stick.get("active", false))
		stick_current = stick.get("current", Vector2.ZERO)
	if stick_active or _last_stick_active:
		if not stick_active or not _last_stick_active or stick_current.distance_squared_to(_last_stick_current) > 0.25:
			_redraw_count += 1
			queue_redraw()
	_last_stick_active = stick_active
	_last_stick_current = stick_current


func _draw() -> void:
	if _touch_input == null or not is_instance_valid(_touch_input):
		return
	if not _touch_input.has_method("get_left_stick_state"):
		return
	var stick: Dictionary = _touch_input.call("get_left_stick_state")
	if not bool(stick.get("active", false)):
		return
	var root_size := _touch_input.get_viewport().get_visible_rect().size
	var local_size := get_viewport_rect().size
	if root_size.x <= 0.0 or root_size.y <= 0.0:
		return
	var ratio := Vector2(local_size.x / root_size.x, local_size.y / root_size.y)
	var origin: Vector2 = stick.get("origin", Vector2.ZERO) * ratio
	var current: Vector2 = stick.get("current", Vector2.ZERO) * ratio
	draw_circle(origin, 58.0, Color(0.025, 0.035, 0.045, 0.35))
	draw_arc(origin, 58.0, 0.0, TAU, 32, Color(0.83, 0.87, 0.9, 0.62), 2.0, true)
	draw_circle(current, 24.0, Color(0.82, 0.88, 0.93, 0.45))


func _build_ui() -> void:
	var panel := PanelContainer.new()
	panel.name = "StoryPanel"
	# Bottom-centre, above the control hints: the top-left is the debug overlay and the
	# top-right is its stats readout, so the story panel must not sit there.
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -270.0
	panel.offset_right = 270.0
	panel.offset_top = -170.0
	panel.offset_bottom = -94.0
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _panel_style(0.72))
	add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	panel.add_child(column)

	_title_label = Label.new()
	_title_label.text = "HAMAD'S HOME  /  BEFORE DAWN"
	_title_label.add_theme_color_override("font_color", Color(0.94, 0.86, 0.69, 1.0))
	_title_label.add_theme_font_size_override("font_size", 13)
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_title_label)

	_objective_label = Label.new()
	_objective_label.text = "Leave your bedroom and explore the house."
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.add_theme_color_override("font_color", Color(0.93, 0.94, 0.96, 1.0))
	_objective_label.add_theme_font_size_override("font_size", 15)
	_objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_objective_label)

	_alert_label = Label.new()
	_alert_label.text = ""
	_alert_label.visible = false
	_alert_label.position = Vector2(0.0, 105.0)
	_alert_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_alert_label.offset_left = -260.0
	_alert_label.offset_right = 260.0
	_alert_label.offset_top = 105.0
	_alert_label.offset_bottom = 150.0
	_alert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_alert_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_alert_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.67, 1.0))
	_alert_label.add_theme_font_size_override("font_size", 20)
	_alert_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_alert_label)

	var hint_panel := PanelContainer.new()
	hint_panel.name = "ControlHints"
	hint_panel.anchor_left = 0.5
	hint_panel.anchor_right = 0.5
	hint_panel.anchor_top = 1.0
	hint_panel.anchor_bottom = 1.0
	hint_panel.offset_left = -380.0
	hint_panel.offset_right = 380.0
	hint_panel.offset_top = -86.0
	hint_panel.offset_bottom = -42.0
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_panel.add_theme_stylebox_override("panel", _panel_style(0.58))
	add_child(hint_panel)

	_hint_label = Label.new()
	_hint_label.text = "TOUCH: LEFT DRAG MOVE / RIGHT DRAG LOOK   •   PC: WASD / RIGHT-MOUSE DRAG LOOK   •   SPACE JUMP / C SLIDE"
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_label.add_theme_color_override("font_color", Color(0.86, 0.89, 0.92, 1.0))
	_hint_label.add_theme_font_size_override("font_size", 10)
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_panel.add_child(_hint_label)


func _panel_style(alpha: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.035, 0.05, alpha)
	style.border_color = Color(0.72, 0.61, 0.43, 0.62)
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.set_content_margin_all(9.0)
	return style


func _ignore_all_input(node: Node) -> void:
	# The HUD is display-only: no part of it may ever intercept touch or mouse input.
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_ignore_all_input(child)
