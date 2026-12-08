class_name MovementConstraint
extends Resource

@export var lock_heading: bool = false
@export var use_lateral_bounds: bool = false
@export var forward_axis: Vector3 = Vector3.FORWARD
@export var forward_speed: float = 0.0
@export var lateral_axis: Vector3 = Vector3.RIGHT
@export var lateral_speed: float = 0.0
@export var lateral_min: float = 0.0
@export var lateral_max: float = 0.0
@export var path_origin: Vector3 = Vector3.ZERO


static func unbounded() -> MovementConstraint:
	return MovementConstraint.new()


func is_constrained() -> bool:
	return lock_heading or use_lateral_bounds
