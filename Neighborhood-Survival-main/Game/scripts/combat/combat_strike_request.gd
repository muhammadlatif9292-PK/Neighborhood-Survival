class_name CombatStrikeRequest
extends RefCounted

var vec: int = SafetyTypes.Vec.RAY
var use_assist: bool = false
var origin: Vector3 = Vector3.ZERO
var direction: Vector3 = Vector3.FORWARD
var center: Vector3 = Vector3.ZERO


static func _safe_dir(v: Vector3) -> Vector3:
	if v.length_squared() <= 0.000001:
		return Vector3.FORWARD
	return v.normalized()


static func ray(look_ray: Dictionary, p_use_assist: bool = false) -> CombatStrikeRequest:
	var req := CombatStrikeRequest.new()
	req.vec = SafetyTypes.Vec.RAY
	req.use_assist = p_use_assist
	var raw_origin: Variant = look_ray.get("origin", Vector3.ZERO)
	if typeof(raw_origin) == TYPE_VECTOR3:
		req.origin = raw_origin
	var raw_dir: Variant = look_ray.get("direction", Vector3.FORWARD)
	if typeof(raw_dir) == TYPE_VECTOR3:
		req.direction = _safe_dir(raw_dir)
	else:
		req.direction = Vector3.FORWARD
	return req


static func melee(p_origin: Vector3, p_forward: Vector3) -> CombatStrikeRequest:
	var req := CombatStrikeRequest.new()
	req.vec = SafetyTypes.Vec.MELEE
	req.use_assist = false
	req.origin = p_origin
	req.direction = _safe_dir(p_forward)
	return req


static func aoe(p_center: Vector3) -> CombatStrikeRequest:
	var req := CombatStrikeRequest.new()
	req.vec = SafetyTypes.Vec.AOE
	req.use_assist = false
	req.center = p_center
	return req
