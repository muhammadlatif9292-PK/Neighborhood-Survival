class_name VaultQuery
extends RefCounted

var origin: Vector3 = Vector3.ZERO
var forward: Vector3 = Vector3.FORWARD
var speed_mps: float = 0.0
var grounded: bool = true
var now_s: float = 0.0


static func make(
	p_origin: Vector3,
	p_forward: Vector3,
	p_speed_mps: float,
	p_grounded: bool,
	p_now_s: float = 0.0
) -> VaultQuery:
	var q := VaultQuery.new()
	q.origin = p_origin
	var flat_fwd := Vector3(p_forward.x, 0.0, p_forward.z)
	if flat_fwd.length_squared() > 0.0001:
		q.forward = flat_fwd.normalized()
	else:
		q.forward = Vector3.FORWARD
	q.speed_mps = p_speed_mps
	q.grounded = p_grounded
	q.now_s = p_now_s
	return q
