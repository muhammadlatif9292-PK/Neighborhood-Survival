class_name TouchInput
extends Control
## Two-thumb touch input for Task 002a.
##   Left half  : relative-drag steering. The stick origin is wherever the thumb lands and
##                follows the thumb when it is dragged past the radius ("floating stick").
##   Right half : one swipe per touch (up, down, left, right), fired the moment the travel
##                threshold is crossed (no need to lift the finger), plus a tap signal.
## Each thumb is tracked by finger index, so both thumbs work at the same time.
## Desktop test: WASD or arrows steer; Space, C, Q, E act as swipe up, down, left, right.
## Mouse clicks are turned into touches in main.gd when not running on a phone.

signal swipe(direction: Vector2i)   # (0,-1) up, (0,1) down, (-1,0) left, (1,0) right
signal tap(position: Vector2)       # right-half touch released without a swipe

var steer_radius_frac := 0.075
var deadzone_frac := 0.12
var swipe_min_frac := 0.045
var swipe_max_ms := 300
var swipe_dominance := 1.25
var floating_origin := true
var show_stick_hint := true

## Screen rectangles (viewport coordinates) that must not start a steer or swipe.
## The debug overlay registers its buttons here.
var ignore_rects: Array[Rect2] = []

var steer_vec := Vector2.ZERO        # x right, y down, unit circle after the dead zone
var last_swipe_ms := 0               # time from touch-down to swipe, for the logs
var swipes_emitted := 0

var _steer_id := -1
var _steer_origin := Vector2.ZERO
var _swipe_id := -1
var _swipe_start := Vector2.ZERO
var _swipe_t_ms := 0
var _swipe_done := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	steer_radius_frac = Tuning.f("touch.steer_radius_frac", steer_radius_frac)
	deadzone_frac = Tuning.f("touch.deadzone_frac", deadzone_frac)
	swipe_min_frac = Tuning.f("touch.swipe_min_frac", swipe_min_frac)
	swipe_max_ms = int(Tuning.f("touch.swipe_max_ms", swipe_max_ms))
	swipe_dominance = Tuning.f("touch.swipe_dominance", swipe_dominance)
	_ensure_actions()


## What the player reads every physics tick. Touch wins while a thumb is on the left half.
func get_move_vector() -> Vector2:
	if _steer_id != -1:
		return steer_vec
	return Input.get_vector("ns_left", "ns_right", "ns_up", "ns_down")


func is_steering() -> bool:
	return _steer_id != -1


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_on_press(t.index, t.position)
		else:
			_on_release(t.index, t.position, t.canceled)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		_on_drag(d.index, d.position)
	elif event is InputEventKey and not (event as InputEventKey).echo:
		if event.is_action_pressed("ns_jump"):
			_emit_swipe(Vector2i(0, -1), 0)
		elif event.is_action_pressed("ns_slide"):
			_emit_swipe(Vector2i(0, 1), 0)
		elif event.is_action_pressed("ns_dodge_left"):
			_emit_swipe(Vector2i(-1, 0), 0)
		elif event.is_action_pressed("ns_dodge_right"):
			_emit_swipe(Vector2i(1, 0), 0)


func _on_press(index: int, pos: Vector2) -> void:
	for r in ignore_rects:
		if r.has_point(pos):
			return
	var half := get_viewport_rect().size.x * 0.5
	if pos.x < half:
		if _steer_id == -1:
			_steer_id = index
			_steer_origin = pos
			steer_vec = Vector2.ZERO
			queue_redraw()
	elif _swipe_id == -1:
		_swipe_id = index
		_swipe_start = pos
		_swipe_t_ms = Time.get_ticks_msec()
		_swipe_done = false


func _on_drag(index: int, pos: Vector2) -> void:
	if index == _steer_id:
		var radius := _steer_radius_px()
		var raw := (pos - _steer_origin) / radius
		var mag := raw.length()
		if mag > 1.0:
			if floating_origin:
				_steer_origin = pos - raw.normalized() * radius
			raw = raw.normalized()
			mag = 1.0
		if mag < deadzone_frac:
			steer_vec = Vector2.ZERO
		else:
			steer_vec = raw.normalized() * ((mag - deadzone_frac) / (1.0 - deadzone_frac))
		queue_redraw()
	elif index == _swipe_id and not _swipe_done:
		_try_swipe(pos)


func _on_release(index: int, pos: Vector2, canceled: bool) -> void:
	if index == _steer_id:
		_steer_id = -1
		steer_vec = Vector2.ZERO
		queue_redraw()
	elif index == _swipe_id:
		if not _swipe_done and not canceled:
			if (pos - _swipe_start).length() < _swipe_min_px() * 0.5:
				tap.emit(pos)
		_swipe_id = -1


func _try_swipe(pos: Vector2) -> void:
	var d := pos - _swipe_start
	if d.length() < _swipe_min_px():
		return
	var elapsed := Time.get_ticks_msec() - _swipe_t_ms
	if elapsed > swipe_max_ms:
		_swipe_done = true          # too slow: this was a drag, not a swipe
		return
	var ax := absf(d.x)
	var ay := absf(d.y)
	if maxf(ax, ay) < minf(ax, ay) * swipe_dominance:
		return                      # too diagonal: wait for more travel or the time limit
	_swipe_done = true
	var dir: Vector2i
	if ax > ay:
		dir = Vector2i(1 if d.x > 0.0 else -1, 0)
	else:
		dir = Vector2i(0, 1 if d.y > 0.0 else -1)
	_emit_swipe(dir, elapsed)


func _emit_swipe(dir: Vector2i, elapsed_ms: int) -> void:
	last_swipe_ms = elapsed_ms
	swipes_emitted += 1
	swipe.emit(dir)


func _steer_radius_px() -> float:
	return maxf(get_viewport_rect().size.x * steer_radius_frac, 1.0)


func _swipe_min_px() -> float:
	return maxf(get_viewport_rect().size.x * swipe_min_frac, 1.0)


func _draw() -> void:
	if not show_stick_hint or _steer_id == -1:
		return
	var radius := _steer_radius_px()
	draw_arc(_steer_origin, radius, 0.0, TAU, 32, Color(1, 1, 1, 0.25), 2.0)
	draw_circle(_steer_origin + steer_vec * radius, radius * 0.28, Color(1, 1, 1, 0.3))


func _ensure_actions() -> void:
	var defs := {
		"ns_left": [KEY_A, KEY_LEFT],
		"ns_right": [KEY_D, KEY_RIGHT],
		"ns_up": [KEY_W, KEY_UP],
		"ns_down": [KEY_S, KEY_DOWN],
		"ns_jump": [KEY_SPACE],
		"ns_slide": [KEY_C],
		"ns_dodge_left": [KEY_Q],
		"ns_dodge_right": [KEY_E],
	}
	for action: String in defs:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			for key: int in defs[action]:
				var ev := InputEventKey.new()
				ev.physical_keycode = key as Key
				InputMap.action_add_event(action, ev)
