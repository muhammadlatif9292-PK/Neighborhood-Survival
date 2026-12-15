class_name TouchInput
extends Node

signal move_changed(intent: Vector2)
signal swipe(direction: Vector2i)
signal action_intent(action: int)
signal camera_look(delta: Vector2)
signal touches_cleared

const _DEFAULT_VIEWPORT_WIDTH := 1612.0
const _FALLBACK_DPI_DEFAULT := 320.0

var look_channel_enabled: bool = true
var escape_swipes_enabled: bool = false
var _swipe_override: bool = false

const _DEFAULT_IGNORE_OWNER: StringName = &"default"

var _ignore_rect_owners: Dictionary = {}
var _ignore_rects: Array[Rect2] = []
var _ignored_touch_ids: Dictionary = {}

var _left_id: int = -1
var _left_origin: Vector2 = Vector2.ZERO
var _left_current: Vector2 = Vector2.ZERO

var _right_id: int = -1
var _right_start: Vector2 = Vector2.ZERO
var _right_last: Vector2 = Vector2.ZERO
var _right_start_ms: int = 0
var _right_consumed: bool = false
var _right_is_look: bool = false
var _last_swipe_ms: int = -1

var _touch_intent: Vector2 = Vector2.ZERO
var _kb_keys: Dictionary = {}
var _kb_intent: Vector2 = Vector2.ZERO
var _combined_intent: Vector2 = Vector2.ZERO


func _ready() -> void:
	_sync_from_tuning()
	var tuning := _get_tuning()
	if tuning != null and tuning.has_signal("reloaded"):
		if not tuning.is_connected("reloaded", Callable(self, "_on_tuning_reloaded")):
			tuning.connect("reloaded", Callable(self, "_on_tuning_reloaded"))
	var win := get_window()
	if win != null and not win.size_changed.is_connected(Callable(self, "clear_all_touches")):
		win.size_changed.connect(Callable(self, "clear_all_touches"))


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			clear_all_touches()


func _input(event: InputEvent) -> void:
	inject_event(event, -1)


func get_move_intent() -> Vector2:
	return _combined_intent


func clear_all_touches() -> void:
	_left_id = -1
	_left_origin = Vector2.ZERO
	_left_current = Vector2.ZERO
	_right_id = -1
	_right_start = Vector2.ZERO
	_right_last = Vector2.ZERO
	_right_start_ms = 0
	_right_consumed = false
	_right_is_look = false
	_ignored_touch_ids.clear()
	_kb_keys.clear()
	_touch_intent = Vector2.ZERO
	_kb_intent = Vector2.ZERO
	_combined_intent = Vector2.ZERO
	touches_cleared.emit()


func register_ignore_rects(owner_id: StringName, rects: Array[Rect2]) -> void:
	var key: StringName = owner_id if not String(owner_id).strip_edges().is_empty() else _DEFAULT_IGNORE_OWNER
	var clean: Array[Rect2] = []
	for r in rects:
		if r.size.x > 0.0 and r.size.y > 0.0:
			clean.append(r)
	if clean.is_empty():
		_ignore_rect_owners.erase(key)
	else:
		_ignore_rect_owners[key] = clean
	_rebuild_ignore_rects()


func unregister_ignore_rects(owner_id: StringName) -> void:
	var key: StringName = owner_id if not String(owner_id).strip_edges().is_empty() else _DEFAULT_IGNORE_OWNER
	if _ignore_rect_owners.has(key):
		_ignore_rect_owners.erase(key)
		_rebuild_ignore_rects()


func has_ignore_rect_owner(owner_id: StringName) -> bool:
	return _ignore_rect_owners.has(owner_id)


func get_ignore_rects_for_owner(owner_id: StringName) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _ignore_rect_owners.has(owner_id):
		var raw: Variant = _ignore_rect_owners[owner_id]
		if raw is Array:
			for item in raw:
				if item is Rect2:
					out.append(item)
	return out


func get_all_ignore_rects() -> Array[Rect2]:
	return _ignore_rects.duplicate()


func set_ignore_rects(rects: Array[Rect2]) -> void:
	register_ignore_rects(_DEFAULT_IGNORE_OWNER, rects)


func clear_ignore_rects() -> void:
	unregister_ignore_rects(_DEFAULT_IGNORE_OWNER)


func _rebuild_ignore_rects() -> void:
	var merged: Array[Rect2] = []
	for owner_key in _ignore_rect_owners.keys():
		var raw: Variant = _ignore_rect_owners[owner_key]
		if raw is Array:
			for item in raw:
				if item is Rect2:
					merged.append(item)
	_ignore_rects = merged


func inject_event(event: InputEvent, now_ms: int = -1) -> void:
	if event == null:
		return
	var t_ms := now_ms if now_ms >= 0 else Time.get_ticks_msec()
	if event is InputEventScreenTouch:
		_handle_screen_touch(event as InputEventScreenTouch, t_ms)
	elif event is InputEventScreenDrag:
		_handle_screen_drag(event as InputEventScreenDrag, t_ms)
	elif event is InputEventKey:
		_handle_key(event as InputEventKey)


func _handle_screen_touch(ev: InputEventScreenTouch, t_ms: int) -> void:
	var idx := ev.index
	var pos := ev.position

	if ev.pressed:
		if _point_in_ignore_rects(pos):
			_ignored_touch_ids[idx] = true
			return
		_ignored_touch_ids.erase(idx)

		var half_w := _get_half_width()
		if pos.x < half_w:
			if _left_id == -1:
				_left_id = idx
				_left_origin = pos
				_left_current = pos
				_touch_intent = Vector2.ZERO
				_refresh_move_intent()
		else:
			if _right_id == -1:
				_right_id = idx
				_right_start = pos
				_right_last = pos
				_right_start_ms = t_ms
				_right_consumed = false
				_right_is_look = (not is_escape_swipes_active()) and look_channel_enabled
	else:
		if _ignored_touch_ids.has(idx):
			_ignored_touch_ids.erase(idx)
			return
		if idx == _left_id:
			_left_id = -1
			_touch_intent = Vector2.ZERO
			_refresh_move_intent()
		elif idx == _right_id:
			if is_escape_swipes_active() and not _right_consumed and not _right_is_look:
				_try_evaluate_swipe(pos - _right_start, t_ms)
			_right_id = -1
			_right_consumed = false
			_right_is_look = false


func _handle_screen_drag(ev: InputEventScreenDrag, t_ms: int) -> void:
	var idx := ev.index
	if _ignored_touch_ids.has(idx):
		return
	var pos := ev.position

	if idx == _left_id:
		_left_current = pos
		_update_left_stick()
	elif idx == _right_id:
		var step_delta := pos - _right_last
		_right_last = pos
		if _right_consumed:
			return
		if (not is_escape_swipes_active()) or _right_is_look:
			_right_is_look = true
			if look_channel_enabled and step_delta.length_squared() > 0.0:
				_emit_camera_look_step(step_delta)
			return

		var max_dur_ms := int(round(_get_touch_float("swipe_max_duration_s", 0.35) * 1000.0))
		var elapsed_ms := t_ms - _right_start_ms
		if elapsed_ms > max_dur_ms:
			_right_is_look = true
			if look_channel_enabled and step_delta.length_squared() > 0.0:
				_emit_camera_look_step(step_delta)
			return

		_try_evaluate_swipe(pos - _right_start, t_ms)


func set_escape_swipes_enabled(enabled: bool) -> void:
	escape_swipes_enabled = enabled


func set_swipe_override(active: bool) -> void:
	_swipe_override = active


func is_escape_swipes_active() -> bool:
	return escape_swipes_enabled or _swipe_override


func get_left_stick_state() -> Dictionary:
	return {
		"active": _left_id != -1,
		"origin": _left_origin,
		"current": _left_current,
		"intent": _touch_intent,
	}


func _emit_camera_look_step(step_delta: Vector2) -> void:
	var scale := maxf(_get_dpi_scale(), 0.01)
	var sens_x := _get_touch_float("look_sensitivity_x", 0.22)
	var sens_y := _get_touch_float("look_sensitivity_y", 0.16)
	# Dragging upward (negative screen Y) maps to positive pitch delta (aim up).
	var delta_deg := Vector2((step_delta.x / scale) * sens_x, (-step_delta.y / scale) * sens_y)
	camera_look.emit(delta_deg)


func _update_left_stick() -> void:
	var scale := _get_dpi_scale()
	var deadzone := _get_touch_float("deadzone_px", 12.0) * scale
	var max_radius := maxf(_get_touch_float("max_radius_px", 110.0) * scale, deadzone + 1.0)
	var delta := _left_current - _left_origin
	var dist := delta.length()
	if dist <= deadzone:
		_touch_intent = Vector2.ZERO
	else:
		var mag := clampf((dist - deadzone) / (max_radius - deadzone), 0.0, 1.0)
		_touch_intent = (delta / dist) * mag
	_refresh_move_intent()


func _try_evaluate_swipe(total: Vector2, t_ms: int) -> bool:
	if not is_escape_swipes_active():
		return false
	var scale := _get_dpi_scale()
	var min_dist := _get_touch_float("swipe_min_distance_px", 52.0) * scale
	var max_dur_ms := int(round(_get_touch_float("swipe_max_duration_s", 0.35) * 1000.0))
	var max_angle_deg := _get_touch_float("swipe_max_angle_deg", 32.0)
	var cooldown_ms := int(round(_get_touch_float("swipe_cooldown_s", 0.18) * 1000.0))

	if (t_ms - _right_start_ms) > max_dur_ms:
		return false
	var dist := total.length()
	if dist < min_dist:
		return false

	var dir := total / dist
	var cardinal := Vector2i.ZERO
	var angle_deg := 90.0
	if absf(dir.x) >= absf(dir.y):
		cardinal = Vector2i(1, 0) if dir.x > 0.0 else Vector2i(-1, 0)
		angle_deg = rad_to_deg(acos(clampf(absf(dir.x), 0.0, 1.0)))
	else:
		cardinal = Vector2i(0, 1) if dir.y > 0.0 else Vector2i(0, -1)
		angle_deg = rad_to_deg(acos(clampf(absf(dir.y), 0.0, 1.0)))

	if angle_deg > max_angle_deg:
		return false

	_right_consumed = true
	if _last_swipe_ms >= 0 and (t_ms - _last_swipe_ms) < cooldown_ms:
		return false

	_last_swipe_ms = t_ms
	swipe.emit(cardinal)
	action_intent.emit(_cardinal_to_action(cardinal))
	return true


func _cardinal_to_action(cardinal: Vector2i) -> int:
	if cardinal == Vector2i(0, -1):
		return Player.ActionIntent.JUMP
	if cardinal == Vector2i(0, 1):
		return Player.ActionIntent.SLIDE
	if cardinal == Vector2i(-1, 0):
		return Player.ActionIntent.DODGE_LEFT
	return Player.ActionIntent.DODGE_RIGHT


func _handle_key(ev: InputEventKey) -> void:
	var code := ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
	var pressed := ev.pressed

	match code:
		KEY_W, KEY_UP, KEY_S, KEY_DOWN, KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT:
			if pressed:
				_kb_keys[code] = true
			else:
				_kb_keys.erase(code)
			_recompute_keyboard_intent()
			return
		_:
			pass

	if pressed and not ev.echo:
		match code:
			KEY_SPACE:
				action_intent.emit(Player.ActionIntent.JUMP)
			KEY_C:
				action_intent.emit(Player.ActionIntent.SLIDE)
			KEY_Q:
				action_intent.emit(Player.ActionIntent.DODGE_LEFT)
			KEY_E:
				action_intent.emit(Player.ActionIntent.DODGE_RIGHT)


func _recompute_keyboard_intent() -> void:
	var x := 0.0
	var y := 0.0
	if _kb_keys.has(KEY_A) or _kb_keys.has(KEY_LEFT):
		x -= 1.0
	if _kb_keys.has(KEY_D) or _kb_keys.has(KEY_RIGHT):
		x += 1.0
	if _kb_keys.has(KEY_W) or _kb_keys.has(KEY_UP):
		y -= 1.0
	if _kb_keys.has(KEY_S) or _kb_keys.has(KEY_DOWN):
		y += 1.0
	_kb_intent = Vector2(x, y).limit_length(1.0)
	_refresh_move_intent()


func _refresh_move_intent() -> void:
	var next := _touch_intent if _left_id != -1 else _kb_intent
	if not next.is_equal_approx(_combined_intent):
		_combined_intent = next
		move_changed.emit(_combined_intent)


func _point_in_ignore_rects(pos: Vector2) -> bool:
	for rect in _ignore_rects:
		if rect.has_point(pos):
			return true
	return false


func _get_half_width() -> float:
	if is_inside_tree():
		var vp := get_viewport()
		if vp != null:
			var w := vp.get_visible_rect().size.x
			if w > 0.0:
				return w * 0.5
	return _DEFAULT_VIEWPORT_WIDTH * 0.5


func _get_dpi_scale() -> float:
	var fallback_dpi := _get_ui_float("fallback_dpi", _FALLBACK_DPI_DEFAULT)
	if fallback_dpi <= 0.0:
		fallback_dpi = _FALLBACK_DPI_DEFAULT
	var dpi := fallback_dpi
	if OS.has_feature("mobile") or OS.has_feature("android"):
		var reported := DisplayServer.screen_get_dpi()
		if reported > 0:
			dpi = float(reported)
	return clampf(dpi / fallback_dpi, 0.5, 2.5)


func _sync_from_tuning() -> void:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_bool"):
		var tuned_look := bool(tuning.call("get_bool", "touch.look_channel_enabled", true))
		look_channel_enabled = tuned_look if not escape_swipes_enabled else false


func _on_tuning_reloaded(_ok: bool) -> void:
	_sync_from_tuning()


func _get_tuning() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/Tuning")


func _get_touch_float(field: String, fallback: float) -> float:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", "touch." + field, fallback))
	return fallback


func _get_ui_float(field: String, fallback: float) -> float:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", "ui." + field, fallback))
	return fallback
