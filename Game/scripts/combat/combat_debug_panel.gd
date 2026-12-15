class_name CombatDebugPanel
extends Control

signal action_requested(action: StringName)

const BUTTON_SPECS: Array[Dictionary] = [
	{"label": "FIGHT", "action": &"fight"},
	{"label": "RAY", "action": &"strike_ray"},
	{"label": "MELEE", "action": &"strike_melee"},
	{"label": "AOE", "action": &"strike_aoe"},
	{"label": "RETREAT", "action": &"retreat"},
]

const IGNORE_RECT_OWNER: StringName = &"combat_debug_panel"
const MIN_BUTTON_PX: float = 96.0
const BUTTON_GAP_PX: float = 12.0

var _buttons: Dictionary = {}
var _row: HBoxContainer = null
var _safe_area: SafeAreaLayout = null
var _touch_input: TouchInput = null
var _last_btn_px: float = MIN_BUTTON_PX


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ensure_safe_area()
	_build_buttons()
	_apply_safe_layout()
	visible = should_be_visible()
	call_deferred("_sync_ignore_rects")


func _exit_tree() -> void:
	unbind_touch_input()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _row != null:
		_apply_safe_layout()
	elif what == NOTIFICATION_VISIBILITY_CHANGED:
		_sync_ignore_rects()


static func should_be_visible() -> bool:
	if OS.has_feature("editor") or OS.is_debug_build():
		return true
	var ml := Engine.get_main_loop() as SceneTree
	var bi: Node = ml.root.get_node_or_null("BuildInfo") if ml != null and ml.root != null else null
	if bi != null and is_instance_valid(bi):
		if bi.has_method("get_profile"):
			if String(bi.call("get_profile")).to_upper() == "PRIVATE_DEV":
				return true
		var prof: Variant = bi.get("profile")
		if (typeof(prof) == TYPE_STRING or typeof(prof) == TYPE_STRING_NAME) and String(prof).to_upper() == "PRIVATE_DEV":
			return true
	return false


func get_button(action: StringName) -> Button:
	if _buttons.has(action):
		var b: Variant = _buttons[action]
		if typeof(b) == TYPE_OBJECT and is_instance_valid(b) and b is Button:
			return b as Button
	return null


func trigger_action_for_test(action: StringName) -> bool:
	var btn: Button = get_button(action)
	if btn != null:
		btn.pressed.emit()
		return true
	return false


func bind_touch_input(p_touch_input: TouchInput) -> void:
	if _touch_input != null and is_instance_valid(_touch_input) and _touch_input != p_touch_input:
		_touch_input.unregister_ignore_rects(IGNORE_RECT_OWNER)
	_touch_input = p_touch_input
	_sync_ignore_rects()
	call_deferred("_sync_ignore_rects")


func unbind_touch_input() -> void:
	if _touch_input != null and is_instance_valid(_touch_input):
		_touch_input.unregister_ignore_rects(IGNORE_RECT_OWNER)
	_touch_input = null


func get_ignore_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if not visible or _row == null or not is_instance_valid(_row):
		return rects
	var row_pos: Vector2 = _row.global_position if is_inside_tree() else _row.position
	for i in range(BUTTON_SPECS.size()):
		var act: StringName = BUTTON_SPECS[i]["action"]
		var btn: Button = get_button(act)
		if btn == null or not btn.visible:
			continue
		var r: Rect2 = btn.get_global_rect()
		if r.size.x < _last_btn_px or r.size.y < _last_btn_px:
			var fallback_pos := row_pos + Vector2(float(i) * (_last_btn_px + BUTTON_GAP_PX), 0.0)
			r = Rect2(fallback_pos, Vector2(_last_btn_px, _last_btn_px))
		rects.append(r)
	return rects


func _sync_ignore_rects() -> void:
	if _touch_input == null or not is_instance_valid(_touch_input):
		return
	if not visible:
		_touch_input.unregister_ignore_rects(IGNORE_RECT_OWNER)
		return
	_touch_input.register_ignore_rects(IGNORE_RECT_OWNER, get_ignore_rects())


func _build_buttons() -> void:
	if _row != null and is_instance_valid(_row):
		return
	var btn_px: float = maxf(MIN_BUTTON_PX, _safe_dp_to_px(48.0))

	_row = HBoxContainer.new()
	_row.name = "DebugActionRow"
	_row.add_theme_constant_override("separation", int(BUTTON_GAP_PX))
	add_child(_row)

	for spec in BUTTON_SPECS:
		var lbl: String = String(spec["label"])
		var act: StringName = spec["action"]
		var btn := Button.new()
		btn.name = "Btn_" + lbl
		btn.text = lbl
		btn.custom_minimum_size = Vector2(btn_px, btn_px)
		btn.size = Vector2(btn_px, btn_px)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func(): _on_button_pressed(act))
		_row.add_child(btn)
		_buttons[act] = btn


func _apply_safe_layout() -> void:
	if _row == null or not is_instance_valid(_row):
		return
	var safe: Rect2 = _get_safe_rect_or_fallback()
	var btn_px: float = maxf(MIN_BUTTON_PX, _safe_dp_to_px(48.0))
	_last_btn_px = btn_px
	var count: int = BUTTON_SPECS.size()
	var total_w: float = btn_px * float(count) + BUTTON_GAP_PX * float(maxi(0, count - 1))
	var pad: float = maxf(12.0, _safe_dp_to_px(8.0))

	set_anchors_preset(Control.PRESET_FULL_RECT)
	_row.size = Vector2(total_w, btn_px)
	var x_pos: float = maxf(safe.position.x + pad, safe.position.x + safe.size.x - total_w - pad)
	var y_pos: float = maxf(safe.position.y + pad, safe.position.y + safe.size.y - btn_px - pad)
	_row.position = Vector2(x_pos, y_pos)
	_sync_ignore_rects()
	call_deferred("_sync_ignore_rects")


func _on_button_pressed(action: StringName) -> void:
	action_requested.emit(action)


func _ensure_safe_area() -> SafeAreaLayout:
	if _safe_area == null or not is_instance_valid(_safe_area):
		_safe_area = SafeAreaLayout.new()
		_safe_area.name = "SafeAreaLayout"
		add_child(_safe_area)
		_safe_area.layout_changed.connect(_apply_safe_layout)
	return _safe_area


func _get_safe_rect_or_fallback() -> Rect2:
	var sa: SafeAreaLayout = _ensure_safe_area()
	var rect: Rect2 = sa.get_safe_rect()
	if rect.size.x > 1.0 and rect.size.y > 1.0:
		return rect
	var vp_rect: Rect2 = get_viewport_rect()
	if vp_rect.size.x > 1.0 and vp_rect.size.y > 1.0:
		return vp_rect
	return Rect2(Vector2.ZERO, Vector2(1280.0, 720.0))


func _safe_dp_to_px(dp: float) -> float:
	var sa: SafeAreaLayout = _ensure_safe_area()
	var px: float = sa.dp_to_px(dp)
	if px <= 0.0:
		return dp * 2.0
	return px
