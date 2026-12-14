class_name Act1MouseLook
extends Node

## PC-only right-mouse drag look helper for the isolated Act 1 lab.
## Mobile touch routing remains owned by the existing TouchInput system.

@export var degrees_per_pixel: float = 0.12

var _camera_rig: CameraRig = null
var _right_mouse_down: bool = false


func bind_camera_rig(value: CameraRig) -> void:
	_camera_rig = value


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_RIGHT:
			_right_mouse_down = mouse_button.pressed
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseMotion and _right_mouse_down and _camera_rig != null:
		var motion := event as InputEventMouseMotion
		_camera_rig.apply_look_delta(motion.relative * degrees_per_pixel)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_right_mouse_down = false
