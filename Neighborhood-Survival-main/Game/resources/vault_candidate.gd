class_name VaultCandidate
extends Resource

@export var valid: bool = false
@export var reason: StringName = &""
@export var obstacle_id: StringName = &""
@export var takeoff_pos: Vector3 = Vector3.ZERO
@export var apex_pos: Vector3 = Vector3.ZERO
@export var landing_pos: Vector3 = Vector3.ZERO
@export var forward: Vector3 = Vector3.FORWARD
@export var obstacle_top_y: float = 0.0
@export var created_at_s: float = 0.0
@export var expires_at_s: float = 0.0
@export var source_origin: Vector3 = Vector3.ZERO
@export var source_speed_mps: float = 6.0


func is_valid_at(origin: Vector3, now_s: float, pose_tol_m: float = 0.25) -> StringName:
	if not valid:
		return reason if not String(reason).is_empty() else &"INVALID"
	if now_s > expires_at_s:
		return &"EXPIRED"
	if origin.distance_to(source_origin) > pose_tol_m:
		return &"POSE_MOVED"
	return &"OK"


func to_plan(duration_s: float = 0.60, speed_out_mps: float = -1.0) -> VaultPlan:
	if not valid:
		return null
	var plan := VaultPlan.new()
	plan.plan_id = obstacle_id
	plan.start_pos = takeoff_pos
	plan.apex_pos = apex_pos
	plan.end_pos = landing_pos
	plan.forward = forward.normalized() if forward.length_squared() > 0.0001 else Vector3.FORWARD
	plan.duration_s = maxf(0.05, duration_s)
	plan.speed_out_mps = speed_out_mps if speed_out_mps >= 0.0 else source_speed_mps
	return plan
