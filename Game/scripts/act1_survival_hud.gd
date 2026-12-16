class_name Act1SurvivalHud
extends CanvasLayer
## Interactive Act 1 survival overlay (layer 9, strictly below DebugOverlay layer 10).
## Leaves passive Act1HUDLayer (layer 8) untouched for Test #78 isolation.

const PASSIVE_IGNORE_OWNER: StringName = &"act1_survival_hud_passive"
const SHOVE_IGNORE_OWNER: StringName = &"act1_survival_hud_shove"
const MIN_SHOVE_DP: float = 54.0
const BREACH_BEACON_POS := Vector3(24.0, 0.0, -88.0)
const SHOVE_THREAT_RADIUS_M: float = 6.5
const SHOVE_CALM_ALPHA: float = 0.42
const SHOVE_THREAT_ALPHA: float = 1.0

signal shove_pressed()

var _controller: Node = null
var _touch_input: Node = null
var _safe_layout: Node = null
var _mode: int = Player.GameplayMode.EXPLORATION

var _root: Control = null
var _hp_panel: PanelContainer = null
var _hp_label: Label = null
var _hp_fill: ColorRect = null
var _hp_bar_width_px: float = 200.0
var _escape_banner: PanelContainer = null
var _escape_label: Label = null
var _shove_btn: Button = null
var _damage_pulse: ColorRect = null
var _fade_overlay: ColorRect = null

var _hp: float = 100.0
var _max_hp: float = 100.0
var _wounded: bool = false
var _pulse_flash_alpha: float = 0.0
var _wounded_phase_s: float = 0.0
var _fade_tween: Tween = null
var _shove_calm_style: StyleBoxFlat = null
var _shove_threat_style: StyleBoxFlat = null
var _shove_threat_active: bool = false
var _shove_threat_dist_override_m: float = -1.0


func _init() -> void:
	name = "Act1SurvivalHUDLayer"
	layer = 9


func _ready() -> void:
	_build_ui()
	_resolve_safe_layout()
	_layout_elements()
	_sync_ignore_rects()
	call_deferred("_deferred_layout_and_sync")


func _deferred_layout_and_sync() -> void:
	_layout_elements()
	_sync_ignore_rects()


func _exit_tree() -> void:
	_unregister_all_ignore_rects()


func bind(controller: Node, touch_input: Node = null, safe_layout: Node = null) -> void:
	if _touch_input != null and is_instance_valid(_touch_input) and _touch_input != touch_input:
		_unregister_all_ignore_rects()
	_controller = controller
	_touch_input = touch_input
	if safe_layout != null:
		_safe_layout = safe_layout
	else:
		_resolve_safe_layout()
	_connect_controller()
	_layout_elements()
	_sync_ignore_rects()
	call_deferred("_deferred_layout_and_sync")


func set_mode(mode: int) -> void:
	_mode = mode
	var show_shove := (_mode == Player.GameplayMode.EXPLORATION)
	if _shove_btn != null:
		_shove_btn.visible = show_shove
	if show_shove:
		_sync_ignore_rects()
		call_deferred("_sync_ignore_rects")
	elif _touch_input != null and is_instance_valid(_touch_input) and _touch_input.has_method("unregister_ignore_rects"):
		_touch_input.call("unregister_ignore_rects", SHOVE_IGNORE_OWNER)
		_sync_passive_ignore_rects()


func set_hp(new_hp: float, max_hp: float) -> void:
	_max_hp = maxf(1.0, max_hp)
	_hp = clampf(new_hp, 0.0, _max_hp)
	_refresh_hp_visual()


func pulse_damage(new_hp: float, max_hp: float) -> void:
	set_hp(new_hp, max_hp)
	_pulse_flash_alpha = 0.36
	_update_pulse_visual()


func set_wounded(enabled: bool) -> void:
	_wounded = enabled
	_update_pulse_visual()


func set_escape_prompt(visible_prompt: bool) -> void:
	if _escape_banner != null:
		_escape_banner.visible = visible_prompt
	_sync_passive_ignore_rects()


func fade_out(duration_s: float = 0.3) -> void:
	_animate_fade(1.0, duration_s)


func fade_in(duration_s: float = 0.3) -> void:
	_animate_fade(0.0, duration_s)


func get_shove_button() -> Button:
	return _shove_btn


func get_hp_label_text() -> String:
	return _hp_label.text if _hp_label != null else ""


func get_damage_pulse_alpha() -> float:
	return _damage_pulse.color.a if _damage_pulse != null else 0.0


func get_fade_alpha() -> float:
	return _fade_overlay.color.a if _fade_overlay != null else 0.0


func is_escape_prompt_visible() -> bool:
	return _escape_banner != null and _escape_banner.visible


func is_shove_visible() -> bool:
	return _shove_btn != null and _shove_btn.visible


func get_hp_panel_rect() -> Rect2:
	if _hp_panel == null:
		return Rect2()
	return Rect2(_hp_panel.position, _hp_panel.size)


func get_escape_banner_rect() -> Rect2:
	if _escape_banner == null:
		return Rect2()
	return Rect2(_escape_banner.position, _escape_banner.size)


static func format_breach_cue(cam_fwd: Vector3, cam_right: Vector3, from_pos: Vector3, target_pos: Vector3) -> String:
	var to_breach := Vector3(target_pos.x - from_pos.x, 0.0, target_pos.z - from_pos.z)
	var dist_m := int(round(to_breach.length()))
	if to_breach.length_squared() <= 0.01:
		return "ESCAPE!  ^  ENTER BREACH"
	var dir := to_breach.normalized()
	var fwd := Vector3(cam_fwd.x, 0.0, cam_fwd.z)
	fwd = fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.FORWARD
	var right := Vector3(cam_right.x, 0.0, cam_right.z)
	right = right.normalized() if right.length_squared() > 0.0001 else Vector3.RIGHT
	var f_dot := fwd.dot(dir)
	var r_dot := right.dot(dir)
	if f_dot >= 0.78:
		return "ESCAPE!  ^  NORTH EXIT AHEAD (%dm)" % dist_m
	if f_dot <= -0.60:
		return "ESCAPE!  v  TURN AROUND - EXIT (%dm)" % dist_m
	if r_dot < 0.0:
		return "ESCAPE!  <-  EXIT LEFT (%dm)" % dist_m
	return "ESCAPE!  ->  EXIT RIGHT (%dm)" % dist_m


func _process(delta: float) -> void:
	var low_hp := _hp <= 30.0
	if _pulse_flash_alpha > 0.0 or _wounded or low_hp:
		_pulse_flash_alpha = maxf(0.0, _pulse_flash_alpha - delta * 0.9)
		_wounded_phase_s += delta * 4.2
		_update_pulse_visual()
	if _escape_banner != null and _escape_banner.visible and _escape_label != null:
		_update_escape_compass_label()
	_update_shove_threat_visual()


func set_shove_threat_distance_override_for_test(dist_m: float) -> void:
	_shove_threat_dist_override_m = dist_m
	_update_shove_threat_visual()


func get_shove_alpha() -> float:
	return _shove_btn.modulate.a if _shove_btn != null else 0.0


func is_shove_threat_highlighted() -> bool:
	return _shove_threat_active


func _update_shove_threat_visual() -> void:
	if _shove_btn == null:
		return
	var dist := _shove_threat_dist_override_m
	if dist < 0.0:
		dist = INF
		if _controller != null and is_instance_valid(_controller) and _controller.has_method("get_nearest_adult_distance"):
			dist = float(_controller.call("get_nearest_adult_distance"))
	var threat := dist <= SHOVE_THREAT_RADIUS_M
	if threat == _shove_threat_active and is_equal_approx(_shove_btn.modulate.a, SHOVE_THREAT_ALPHA if threat else SHOVE_CALM_ALPHA):
		return
	_shove_threat_active = threat
	_shove_btn.modulate.a = SHOVE_THREAT_ALPHA if threat else SHOVE_CALM_ALPHA
	_shove_btn.text = "SHOVE!" if threat else "SHOVE"
	if threat and _shove_threat_style != null:
		_shove_btn.add_theme_stylebox_override("normal", _shove_threat_style)
	elif (not threat) and _shove_calm_style != null:
		_shove_btn.add_theme_stylebox_override("normal", _shove_calm_style)


func _update_escape_compass_label() -> void:
	if _escape_label == null:
		return
	var next_txt := "ESCAPE!  ^  NORTH EXIT AHEAD"
	if is_inside_tree() and get_viewport() != null:
		var cam := get_viewport().get_camera_3d()
		var ref_pos := Vector3(9.0, 0.0, -80.0)
		if _controller != null and is_instance_valid(_controller):
			var p_val: Variant = _controller.get("_player")
			if p_val is Node3D and is_instance_valid(p_val):
				ref_pos = (p_val as Node3D).global_position
		if cam != null:
			next_txt = format_breach_cue(-cam.global_transform.basis.z, cam.global_transform.basis.x, ref_pos, BREACH_BEACON_POS)
	if _escape_label.text != next_txt:
		_escape_label.text = next_txt


func _build_ui() -> void:
	if _root != null:
		return

	_root = Control.new()
	_root.name = "SurvivalHUDRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_damage_pulse = ColorRect.new()
	_damage_pulse.name = "DamagePulseOverlay"
	_damage_pulse.set_anchors_preset(Control.PRESET_FULL_RECT)
	_damage_pulse.color = Color(0.78, 0.08, 0.08, 0.0)
	_damage_pulse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_damage_pulse)

	_hp_panel = PanelContainer.new()
	_hp_panel.name = "HPPanel"
	_hp_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.07, 0.09, 0.11, 0.72)))
	var hp_col := VBoxContainer.new()
	hp_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_col.add_theme_constant_override("separation", 4)

	_hp_label = Label.new()
	_hp_label.name = "HPLabel"
	_hp_label.text = "HP 100 / 100"
	_hp_label.add_theme_font_size_override("font_size", 15)
	_hp_label.add_theme_color_override("font_color", Color(0.95, 0.96, 0.97))
	_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_col.add_child(_hp_label)

	var track := ColorRect.new()
	track.name = "HPTrack"
	track.color = Color(0.16, 0.18, 0.21, 0.90)
	track.custom_minimum_size = Vector2(_hp_bar_width_px, 12.0)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_col.add_child(track)

	_hp_fill = ColorRect.new()
	_hp_fill.name = "HPFill"
	_hp_fill.color = Color(0.32, 0.76, 0.44, 0.95)
	_hp_fill.position = Vector2.ZERO
	_hp_fill.size = Vector2(_hp_bar_width_px, 12.0)
	_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(_hp_fill)

	_hp_panel.add_child(hp_col)
	_root.add_child(_hp_panel)

	_escape_banner = PanelContainer.new()
	_escape_banner.name = "EscapePromptBanner"
	_escape_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_escape_banner.visible = false
	_escape_banner.add_theme_stylebox_override("panel", _panel_style(Color(0.55, 0.12, 0.10, 0.86)))
	_escape_label = Label.new()
	_escape_label.name = "EscapePromptLabel"
	_escape_label.text = "ESCAPE!  ^  RUN NORTH"
	_escape_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_escape_label.add_theme_font_size_override("font_size", 18)
	_escape_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.82))
	_escape_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_escape_banner.add_child(_escape_label)
	_root.add_child(_escape_banner)

	_shove_btn = Button.new()
	_shove_btn.name = "ShoveButton"
	_shove_btn.text = "SHOVE"
	_shove_btn.focus_mode = Control.FOCUS_NONE
	_shove_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_shove_btn.add_theme_font_size_override("font_size", 18)
	_shove_calm_style = StyleBoxFlat.new()
	_shove_calm_style.bg_color = Color(0.16, 0.20, 0.25, 0.86)
	_shove_calm_style.border_color = Color(0.64, 0.68, 0.72, 0.75)
	_shove_calm_style.set_border_width_all(2)
	_shove_calm_style.set_corner_radius_all(12)
	_shove_threat_style = StyleBoxFlat.new()
	_shove_threat_style.bg_color = Color(0.32, 0.19, 0.07, 0.94)
	_shove_threat_style.border_color = Color(0.98, 0.72, 0.24, 1.0)
	_shove_threat_style.set_border_width_all(2)
	_shove_threat_style.set_corner_radius_all(12)
	_shove_btn.add_theme_stylebox_override("normal", _shove_calm_style)
	_shove_btn.modulate.a = SHOVE_CALM_ALPHA
	_shove_btn.pressed.connect(_on_shove_button_pressed)
	_root.add_child(_shove_btn)

	_fade_overlay = ColorRect.new()
	_fade_overlay.name = "FadeOverlay"
	_fade_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade_overlay)


func _connect_controller() -> void:
	if _controller == null or not is_instance_valid(_controller):
		return
	var on_hp := Callable(self, "_on_controller_hp_changed")
	if _controller.has_signal("hp_changed") and not _controller.is_connected("hp_changed", on_hp):
		_controller.connect("hp_changed", on_hp)
	var on_dmg := Callable(self, "_on_controller_damaged")
	if _controller.has_signal("player_damaged") and not _controller.is_connected("player_damaged", on_dmg):
		_controller.connect("player_damaged", on_dmg)
	var on_esc_ready := Callable(self, "_on_controller_escape_ready")
	if _controller.has_signal("escape_ready") and not _controller.is_connected("escape_ready", on_esc_ready):
		_controller.connect("escape_ready", on_esc_ready)


func _on_controller_hp_changed(new_hp: float, max_hp: float) -> void:
	set_hp(new_hp, max_hp)


func _on_controller_damaged(new_hp: float) -> void:
	pulse_damage(new_hp, _max_hp)


func _on_controller_escape_ready(_source: StringName) -> void:
	set_escape_prompt(true)


func _on_shove_button_pressed() -> void:
	shove_pressed.emit()
	if _controller != null and is_instance_valid(_controller) and _controller.has_method("shove"):
		_controller.call("shove")


func _resolve_safe_layout() -> void:
	if _safe_layout == null or not is_instance_valid(_safe_layout):
		var loop := Engine.get_main_loop() as SceneTree
		if loop != null and loop.root != null:
			for candidate in loop.root.find_children("SafeAreaLayout", "", true, false):
				_safe_layout = candidate
				break
	if _safe_layout != null and is_instance_valid(_safe_layout) and _safe_layout.has_signal("layout_changed"):
		var cb := Callable(self, "_on_safe_layout_changed")
		if not _safe_layout.is_connected("layout_changed", cb):
			_safe_layout.connect("layout_changed", cb)


func _on_safe_layout_changed() -> void:
	_layout_elements()
	_sync_ignore_rects()


func _safe_rect() -> Rect2:
	if _safe_layout != null and is_instance_valid(_safe_layout) and _safe_layout.has_method("get_safe_rect"):
		return _safe_layout.call("get_safe_rect")
	return Rect2(Vector2(16.0, 16.0), Vector2(1258.0, 544.0))


func _dp_to_px(dp: float) -> float:
	if _safe_layout != null and is_instance_valid(_safe_layout) and _safe_layout.has_method("dp_to_px"):
		return float(_safe_layout.call("dp_to_px", dp))
	return dp * 2.0


func _layout_elements() -> void:
	if _root == null:
		return
	var safe := _safe_rect()
	var dbg_bounds := _find_debug_overlay_bounds(safe)
	var grid_rect: Rect2 = dbg_bounds["grid"]
	var tel_rect: Rect2 = dbg_bounds["tel"]
	var gap := 12.0
	var center_lo := grid_rect.end.x + gap
	var center_hi := tel_rect.position.x - gap
	var center_gap := center_hi - center_lo

	var hp_w := maxf(_hp_panel.size.x, _hp_bar_width_px + 20.0) if _hp_panel != null else 220.0
	var hp_h := maxf(_hp_panel.size.y, 78.0) if _hp_panel != null else 78.0
	var banner_w := clampf(safe.size.x * 0.32, 340.0, 440.0)
	var banner_h := maxf(_escape_banner.size.y, 70.0) if _escape_banner != null else 70.0

	if center_gap >= banner_w:
		if _hp_panel != null:
			_hp_panel.size = Vector2(hp_w, hp_h)
			_hp_panel.position = Vector2(center_lo + (center_gap - hp_w) * 0.5, safe.position.y + 8.0)
		if _escape_banner != null:
			_escape_banner.size = Vector2(banner_w, banner_h)
			_escape_banner.position = Vector2(center_lo + (center_gap - banner_w) * 0.5, safe.position.y + hp_h + 18.0)
	else:
		if _hp_panel != null:
			_hp_panel.size = Vector2(hp_w, hp_h)
			_hp_panel.position = Vector2(safe.end.x - hp_w - 4.0, tel_rect.end.y + 10.0)
		if _escape_banner != null:
			_escape_banner.size = Vector2(banner_w, banner_h)
			_escape_banner.position = Vector2(safe.position.x + 8.0, grid_rect.end.y + 10.0)

	if _shove_btn != null:
		var btn_px := maxf(96.0, _dp_to_px(MIN_SHOVE_DP))
		var btn_w := btn_px + 20.0
		_shove_btn.custom_minimum_size = Vector2(btn_w, btn_px)
		_shove_btn.size = Vector2(btn_w, btn_px)
		_shove_btn.position = Vector2(safe.end.x - btn_w - 16.0, safe.end.y - btn_px - 20.0)


func _find_debug_overlay_bounds(safe: Rect2) -> Dictionary:
	var fallback_grid := Rect2(safe.position, Vector2(544.0, 224.0))
	var fallback_tel := Rect2(Vector2(safe.end.x - 560.0, safe.position.y), Vector2(560.0, 256.0))
	if not is_inside_tree():
		return {"grid": fallback_grid, "tel": fallback_tel}
	var loop := Engine.get_main_loop() as SceneTree
	if loop == null or loop.root == null:
		return {"grid": fallback_grid, "tel": fallback_tel}
	for candidate in loop.root.find_children("DebugOverlay", "", true, false):
		var sr := candidate.get_node_or_null("SafeRoot") as Control
		var g := candidate.get_node_or_null("SafeRoot/ButtonGrid") as Control
		var t := candidate.get_node_or_null("SafeRoot/TelemetryPanel") as Control
		if sr != null and g != null and t != null:
			return {
				"grid": Rect2(sr.position + g.position, Vector2(maxf(g.size.x, 544.0), maxf(g.size.y, 224.0))),
				"tel": Rect2(sr.position + t.position, Vector2(maxf(t.size.x, 560.0), maxf(t.size.y, 256.0))),
			}
	return {"grid": fallback_grid, "tel": fallback_tel}


func _sync_ignore_rects() -> void:
	_sync_passive_ignore_rects()
	if _touch_input == null or not is_instance_valid(_touch_input):
		return
	var active_shove := (_mode == Player.GameplayMode.EXPLORATION) and is_shove_visible()
	if active_shove and _shove_btn != null:
		var r := _shove_btn.get_global_rect()
		if r.size.x < 96.0 or r.size.y < 96.0:
			r = Rect2(_shove_btn.position, _shove_btn.size)
		var rects: Array[Rect2] = [r]
		if _touch_input.has_method("register_ignore_rects"):
			_touch_input.call("register_ignore_rects", SHOVE_IGNORE_OWNER, rects)
	elif _touch_input.has_method("unregister_ignore_rects"):
		_touch_input.call("unregister_ignore_rects", SHOVE_IGNORE_OWNER)


func _sync_passive_ignore_rects() -> void:
	if _touch_input == null or not is_instance_valid(_touch_input):
		return
	if not _touch_input.has_method("register_ignore_rects"):
		return
	var rects: Array[Rect2] = []
	if _hp_panel != null and _hp_panel.visible:
		var hr := _hp_panel.get_global_rect()
		if hr.size.x < 10.0 or hr.size.y < 10.0:
			hr = Rect2(_hp_panel.position, _hp_panel.size)
		rects.append(hr)
	if _escape_banner != null and _escape_banner.visible:
		var er := _escape_banner.get_global_rect()
		if er.size.x < 10.0 or er.size.y < 10.0:
			er = Rect2(_escape_banner.position, _escape_banner.size)
		rects.append(er)
	_touch_input.call("register_ignore_rects", PASSIVE_IGNORE_OWNER, rects)


func _unregister_all_ignore_rects() -> void:
	if _touch_input == null or not is_instance_valid(_touch_input):
		return
	if _touch_input.has_method("unregister_ignore_rects"):
		_touch_input.call("unregister_ignore_rects", PASSIVE_IGNORE_OWNER)
		_touch_input.call("unregister_ignore_rects", SHOVE_IGNORE_OWNER)


func _refresh_hp_visual() -> void:
	if _hp_label != null:
		_hp_label.text = "HP %d / %d" % [int(round(_hp)), int(round(_max_hp))]
	var ratio := clampf(_hp / maxf(1.0, _max_hp), 0.0, 1.0)
	if _hp_fill != null:
		_hp_fill.size.x = _hp_bar_width_px * ratio
		if ratio <= 0.30 or _wounded:
			_hp_fill.color = Color(0.88, 0.24, 0.20, 0.95)
		elif ratio <= 0.60:
			_hp_fill.color = Color(0.90, 0.66, 0.22, 0.95)
		else:
			_hp_fill.color = Color(0.32, 0.76, 0.44, 0.95)
	_update_pulse_visual()


func _update_pulse_visual() -> void:
	if _damage_pulse == null:
		return
	var base := 0.0
	if _hp <= 30.0 or _wounded:
		base = 0.07 + 0.07 * (0.5 + 0.5 * sin(_wounded_phase_s))
	_damage_pulse.color.a = maxf(_pulse_flash_alpha, base)


func _animate_fade(target_alpha: float, duration_s: float) -> void:
	if _fade_overlay == null:
		return
	if _fade_tween != null and is_instance_valid(_fade_tween):
		_fade_tween.kill()
	if duration_s <= 0.01 or not is_inside_tree():
		_fade_overlay.color.a = target_alpha
		return
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade_overlay, "color:a", target_alpha, duration_s)


func _panel_style(bg: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(8)
	s.set_content_margin_all(8)
	return s
