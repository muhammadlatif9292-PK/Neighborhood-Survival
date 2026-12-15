class_name Act1HudController
extends CanvasLayer

## Architecture:
## Strictly typed, mobile-first CanvasLayer HUD for the Act 1 Prologue street loop.
## Built purely in GDScript (zero .tscn dependencies) with >= 96x96 px touch targets
## for STRIKE/SHOOT, INTERACT, and FIX WITH OIL, plus a pulsing low-health ESCAPE!
## warning banner, objective tracker, weapon/ammo readout, and Kid banter subtitles.
## All button signals are cleanly disconnected in `_exit_tree()`.

signal primary_action_pressed
signal interact_action_pressed
signal fix_oil_action_pressed
signal retry_pressed

var _health_bar: ProgressBar = null
var _health_label: Label = null
var _weapon_label: Label = null
var _objective_label: Label = null
var _escape_banner: PanelContainer = null
var _escape_label: Label = null
var _banter_panel: PanelContainer = null
var _banter_label: Label = null
var _primary_btn: Button = null
var _interact_btn: Button = null
var _fix_btn: Button = null
var _retry_btn: Button = null

var _escape_visible: bool = false
var _escape_pulse_t: float = 0.0
var _banter_timer_s: float = 0.0


func _ready() -> void:
	name = "Act1HudController"
	layer = 10
	_build_hud()


func update_health(current_hp: float, max_hp: float) -> void:
	if _health_bar != null:
		_health_bar.max_value = max_hp
		_health_bar.value = clampf(current_hp, 0.0, max_hp)
	if _health_label != null:
		_health_label.text = "HP %d / %d" % [int(roundf(current_hp)), int(roundf(max_hp))]


func update_weapon_display(weapon_text: String, can_fix_with_oil: bool) -> void:
	if _weapon_label != null:
		_weapon_label.text = weapon_text
	if _primary_btn != null:
		if weapon_text.begins_with("REVOLVER"):
			_primary_btn.text = "SHOOT"
		elif weapon_text.find("JAMMED") != -1:
			_primary_btn.text = "TRIGGER\n(JAMMED)"
		else:
			_primary_btn.text = "STRIKE\n(FISTS)"
	if _fix_btn != null:
		_fix_btn.visible = can_fix_with_oil


func set_objective(text: String) -> void:
	if _objective_label != null:
		_objective_label.text = text


func set_escape_alert(active: bool) -> void:
	_escape_visible = active
	if _escape_banner != null:
		_escape_banner.visible = active


func show_banter(line: String, duration_s: float = 4.5) -> void:
	if _banter_panel == null or _banter_label == null:
		return
	_banter_label.text = line
	_banter_panel.visible = true
	_banter_timer_s = duration_s


func set_interact_prompt(visible_state: bool, label_text: String = "INTERACT") -> void:
	if _interact_btn != null:
		_interact_btn.visible = visible_state
		_interact_btn.text = label_text


func set_retry_visible(visible_state: bool, banner_text: String = "") -> void:
	if _retry_btn != null:
		_retry_btn.visible = visible_state
	if banner_text != "" and _objective_label != null:
		_objective_label.text = banner_text


func _process(delta: float) -> void:
	if _escape_visible and _escape_banner != null:
		_escape_pulse_t += delta * 6.5
		var pulse: float = 0.72 + 0.28 * absf(sin(_escape_pulse_t))
		_escape_banner.modulate = Color(1.0, pulse, pulse, 1.0)

	if _banter_timer_s > 0.0:
		_banter_timer_s = maxf(0.0, _banter_timer_s - delta)
		if _banter_timer_s <= 0.0 and _banter_panel != null:
			_banter_panel.visible = false


func _build_hud() -> void:
	var root := Control.new()
	root.name = "HudRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Top-left Status Card (Health + Weapon)
	var status_panel := PanelContainer.new()
	status_panel.position = Vector2(24.0, 24.0)
	status_panel.custom_minimum_size = Vector2(300.0, 96.0)
	root.add_child(status_panel)

	var status_vbox := VBoxContainer.new()
	status_panel.add_child(status_vbox)

	_health_label = Label.new()
	_health_label.text = "HP 100 / 100"
	status_vbox.add_child(_health_label)

	_health_bar = ProgressBar.new()
	_health_bar.min_value = 0.0
	_health_bar.max_value = 100.0
	_health_bar.value = 100.0
	_health_bar.custom_minimum_size = Vector2(260.0, 20.0)
	status_vbox.add_child(_health_bar)

	_weapon_label = Label.new()
	_weapon_label.text = "FISTS"
	status_vbox.add_child(_weapon_label)

	# Top-center Objective Strip
	var obj_panel := PanelContainer.new()
	obj_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	obj_panel.offset_left = -260.0
	obj_panel.offset_right = 260.0
	obj_panel.offset_top = 24.0
	obj_panel.offset_bottom = 74.0
	root.add_child(obj_panel)

	_objective_label = Label.new()
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_objective_label.text = "Survive the street — fight off the infected!"
	obj_panel.add_child(_objective_label)

	# Urgent Flashing ESCAPE! Banner
	_escape_banner = PanelContainer.new()
	_escape_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_escape_banner.offset_left = -190.0
	_escape_banner.offset_right = 190.0
	_escape_banner.offset_top = 88.0
	_escape_banner.offset_bottom = 148.0
	_escape_banner.visible = false
	var escape_style := StyleBoxFlat.new()
	escape_style.bg_color = Color(0.78, 0.12, 0.10, 0.92)
	escape_style.corner_radius_top_left = 8
	escape_style.corner_radius_top_right = 8
	escape_style.corner_radius_bottom_left = 8
	escape_style.corner_radius_bottom_right = 8
	_escape_banner.add_theme_stylebox_override("panel", escape_style)
	root.add_child(_escape_banner)

	_escape_label = Label.new()
	_escape_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_escape_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_escape_label.text = "!! ESCAPE — HEALTH CRITICAL !!"
	_escape_banner.add_child(_escape_label)

	# Kid Banter / Narrative Subtitle Strip
	_banter_panel = PanelContainer.new()
	_banter_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_banter_panel.offset_left = -310.0
	_banter_panel.offset_right = 310.0
	_banter_panel.offset_top = -150.0
	_banter_panel.offset_bottom = -84.0
	_banter_panel.visible = false
	root.add_child(_banter_panel)

	_banter_label = Label.new()
	_banter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banter_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banter_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banter_panel.add_child(_banter_label)

	# Bottom-right Mobile Touch Action Cluster (>= 96x96 px minimum targets)
	var btn_box := HBoxContainer.new()
	btn_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn_box.offset_left = -360.0
	btn_box.offset_right = -24.0
	btn_box.offset_top = -132.0
	btn_box.offset_bottom = -24.0
	btn_box.add_theme_constant_override("separation", 12)
	root.add_child(btn_box)

	_fix_btn = Button.new()
	_fix_btn.text = "FIX WITH\nOIL"
	_fix_btn.custom_minimum_size = Vector2(104.0, 100.0)
	_fix_btn.visible = false
	_fix_btn.pressed.connect(_on_fix_pressed)
	btn_box.add_child(_fix_btn)

	_interact_btn = Button.new()
	_interact_btn.text = "INTERACT"
	_interact_btn.custom_minimum_size = Vector2(104.0, 100.0)
	_interact_btn.visible = false
	_interact_btn.pressed.connect(_on_interact_pressed)
	btn_box.add_child(_interact_btn)

	_primary_btn = Button.new()
	_primary_btn.text = "STRIKE\n(FISTS)"
	_primary_btn.custom_minimum_size = Vector2(108.0, 100.0)
	_primary_btn.pressed.connect(_on_primary_pressed)
	btn_box.add_child(_primary_btn)

	_retry_btn = Button.new()
	_retry_btn.text = "RETRY STREET"
	_retry_btn.set_anchors_preset(Control.PRESET_CENTER)
	_retry_btn.offset_left = -96.0
	_retry_btn.offset_right = 96.0
	_retry_btn.offset_top = -28.0
	_retry_btn.offset_bottom = 28.0
	_retry_btn.visible = false
	_retry_btn.pressed.connect(_on_retry_pressed)
	root.add_child(_retry_btn)


func _on_primary_pressed() -> void:
	primary_action_pressed.emit()


func _on_interact_pressed() -> void:
	interact_action_pressed.emit()


func _on_fix_pressed() -> void:
	fix_oil_action_pressed.emit()


func _on_retry_pressed() -> void:
	retry_pressed.emit()


func _exit_tree() -> void:
	if is_instance_valid(_primary_btn) and _primary_btn.pressed.is_connected(_on_primary_pressed):
		_primary_btn.pressed.disconnect(_on_primary_pressed)
	if is_instance_valid(_interact_btn) and _interact_btn.pressed.is_connected(_on_interact_pressed):
		_interact_btn.pressed.disconnect(_on_interact_pressed)
	if is_instance_valid(_fix_btn) and _fix_btn.pressed.is_connected(_on_fix_pressed):
		_fix_btn.pressed.disconnect(_on_fix_pressed)
	if is_instance_valid(_retry_btn) and _retry_btn.pressed.is_connected(_on_retry_pressed):
		_retry_btn.pressed.disconnect(_on_retry_pressed)
