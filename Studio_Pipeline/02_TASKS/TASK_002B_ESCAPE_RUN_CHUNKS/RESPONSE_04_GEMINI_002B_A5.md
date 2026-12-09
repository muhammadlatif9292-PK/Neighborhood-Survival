# Gemini Response (RESPONSE_04_GEMINI_002B_A5)
- URL: https://gemini.google.com/app/eeea81c99cb6834d?pli=1
- Blocks: 4

## Game/scripts/vault/vault_layers.gd
Heading: `Game/scripts/vault/vault_layers.gd`
```gdscript
class_name VaultLayers
extends RefCounted

const WORLD := 1
const PLAYER := 2
const VAULTABLE := 4
```

## Game/scripts/vault/vault_obstacle.gd
Heading: `Game/scripts/vault/vault_obstacle.gd`
```gdscript
class_name VaultObstacle
extends Node

@export var profile: VaultObstacleProfile = null


func get_profile() -> VaultObstacleProfile:
	return profile


static func find_on(node: Node) -> VaultObstacle:
	if node == null:
		return null
	for child in node.get_children():
		if child is VaultObstacle:
			return child as VaultObstacle
	return null
```

## Game/scripts/vault/vault_query.gd
Heading: `Game/scripts/vault/vault_query.gd`
```gdscript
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
```

## Game/scripts/vault/vault_sensor.gd
Heading: `Game/scripts/vault/vault_sensor.gd`
```gdscript
class_name VaultSensor
extends Node3D

enum Reason {
	OK,
	NO_HIT,
	NO_PROFILE,
	NOT_VAULTABLE,
	PROFILE_MISMATCH,
	TOO_LOW,
	TOO_HIGH,
	TOO_THICK,
	BAD_ANGLE,
	TAKEOFF_TOO_CLOSE,
	TAKEOFF_TOO_FAR,
	SPEED_LOW,
	SPEED_HIGH,
	NOT_GROUNDED,
	ARC_BLOCKED,
	CEILING_BLOCKED,
	LANDING_BLOCKED,
	NO_FLOOR_AT_LANDING,
	LANDING_STEP_TOO_BIG,
	EXPIRED,
	POSE_MOVED,
}

const DEFAULT_REACH_M := 1.20
const DEFAULT_TAKEOFF_MIN_M := 0.30
const DEFAULT_TAKEOFF_MAX_M := 1.20
const DEFAULT_HEIGHT_MIN_M := 0.50
const DEFAULT_HEIGHT_MAX_M := 1.10
const DEFAULT_HEIGHT_PROFILE_TOL_M := 0.03
const DEFAULT_THICKNESS_MAX_M := 1.00
const DEFAULT_APPROACH_ANGLE_MAX_DEG := 25.0
const DEFAULT_SPEED_MIN_MPS := 3.0
const DEFAULT_SPEED_MAX_MPS := 11.0
const DEFAULT_APEX_CLEAR_M := 0.25
const DEFAULT_CEILING_CLEAR_M := 1.40
const DEFAULT_LANDING_OFFSET_M := 0.80
const DEFAULT_LANDING_FLOOR_TOL_M := 0.15
const DEFAULT_LANDING_CLEAR_RADIUS_M := 0.45
const DEFAULT_BODY_HEIGHT_M := 1.75
const DEFAULT_CANDIDATE_TTL_S := 0.15
const DEFAULT_MAX_CASTS := 10

var _cast_count: int = 0
var _shape_cast: ShapeCast3D = null
var _capsule_shape: CapsuleShape3D = null
var _box_shape: BoxShape3D = null
var _ray_query: PhysicsRayQueryParameters3D = null
var _empty_excludes: Array[RID] = []


func _init() -> void:
	_capsule_shape = CapsuleShape3D.new()
	_capsule_shape.radius = 0.30
	_capsule_shape.height = 0.90

	_box_shape = BoxShape3D.new()
	_box_shape.size = Vector3(0.70, 0.10, 0.70)

	_ray_query = PhysicsRayQueryParameters3D.new()
	_ray_query.collide_with_bodies = true
	_ray_query.collide_with_areas = false
	_ray_query.hit_from_inside = false
	_ray_query.exclude = _empty_excludes

	_shape_cast = ShapeCast3D.new()
	_shape_cast.name = "VaultShapeCast"
	_shape_cast.enabled = false
	_shape_cast.collide_with_bodies = true
	_shape_cast.collide_with_areas = false
	_shape_cast.max_results = 4
	_shape_cast.margin = 0.0
	_shape_cast.shape = _capsule_shape
	add_child(_shape_cast)


static func reason_name(code: int) -> StringName:
	var keys := Reason.keys()
	if code >= 0 and code < keys.size():
		return StringName(str(keys[code]))
	return &"NO_HIT"


func get_cast_count() -> int:
	return _cast_count


func query(q: VaultQuery) -> VaultCandidate:
	_cast_count = 0
	if _shape_cast != null:
		_shape_cast.enabled = false

	if q == null or not is_inside_tree():
		return _fail(Reason.NO_HIT, q)

	var world_3d := get_world_3d()
	if world_3d == null or world_3d.direct_space_state == null:
		return _fail(Reason.NO_HIT, q)
	var space := world_3d.direct_space_state

	var flat_fwd := Vector3(q.forward.x, 0.0, q.forward.z)
	if flat_fwd.length_squared() < 0.0001:
		flat_fwd = Vector3.FORWARD
	else:
		flat_fwd = flat_fwd.normalized()

	var reach_m := _tuning_float("vault.reach_m", DEFAULT_REACH_M)
	var takeoff_min_m := _tuning_float("vault.takeoff_min_m", DEFAULT_TAKEOFF_MIN_M)
	var takeoff_max_m := _tuning_float("vault.takeoff_max_m", DEFAULT_TAKEOFF_MAX_M)
	var height_min_m := _tuning_float("vault.height_min_m", DEFAULT_HEIGHT_MIN_M)
	var height_max_m := _tuning_float("vault.height_max_m", DEFAULT_HEIGHT_MAX_M)
	var profile_tol_m := _tuning_float("vault.height_profile_tol_m", DEFAULT_HEIGHT_PROFILE_TOL_M)
	var thickness_max_m := _tuning_float("vault.thickness_max_m", DEFAULT_THICKNESS_MAX_M)
	var approach_max_deg := _tuning_float("vault.approach_angle_max_deg", DEFAULT_APPROACH_ANGLE_MAX_DEG)
	var speed_min_mps := _tuning_float("vault.speed_min_mps", DEFAULT_SPEED_MIN_MPS)
	var speed_max_mps := _tuning_float("vault.speed_max_mps", DEFAULT_SPEED_MAX_MPS)
	var apex_clear_m := _tuning_float("vault.apex_clear_m", DEFAULT_APEX_CLEAR_M)
	var ceiling_clear_m := _tuning_float("vault.ceiling_clear_m", DEFAULT_CEILING_CLEAR_M)
	var landing_offset_m := _tuning_float("vault.landing_offset_m", DEFAULT_LANDING_OFFSET_M)
	var landing_floor_tol_m := _tuning_float("vault.landing_floor_tol_m", DEFAULT_LANDING_FLOOR_TOL_M)
	var landing_clear_radius_m := _tuning_float("vault.landing_clear_radius_m", DEFAULT_LANDING_CLEAR_RADIUS_M)
	var body_height_m := _tuning_float("vault.body_height_m", DEFAULT_BODY_HEIGHT_M)
	var candidate_ttl_s := _tuning_float("vault.candidate_ttl_s", DEFAULT_CANDIDATE_TTL_S)
	var max_casts := maxi(1, _tuning_int("vault.max_casts_per_query", DEFAULT_MAX_CASTS))

	# Step 1: Forward approach probe on VaultLayers.VAULTABLE (4)
	var probe_dist := maxf(reach_m, takeoff_max_m) + 0.5
	var ray_from := Vector3(q.origin.x, q.origin.y + 0.35, q.origin.z)
	var ray_to := ray_from + flat_fwd * probe_dist
	var hit := _intersect_ray(space, ray_from, ray_to, VaultLayers.VAULTABLE, false, max_casts)
	if hit.is_empty():
		var low_from := Vector3(q.origin.x, q.origin.y + 0.12, q.origin.z)
		var low_to := low_from + flat_fwd * probe_dist
		hit = _intersect_ray(space, low_from, low_to, VaultLayers.VAULTABLE, false, max_casts)
	if hit.is_empty():
		return _fail(Reason.NO_HIT, q)

	var raw_collider: Variant = hit.get("collider", null)
	if not (raw_collider is CollisionObject3D):
		return _fail(Reason.NO_PROFILE, q)
	var collider := raw_collider as CollisionObject3D
	var hit_pos := hit["position"] as Vector3
	var hit_normal := hit["normal"] as Vector3
	var hit_shape_idx := int(hit.get("shape", 0))

	# Step 2 & 3: VaultObstacle profile lookup and approach angle check
	var obs := VaultObstacle.find_on(collider)
	if obs == null:
		return _fail(Reason.NO_PROFILE, q)
	var profile := obs.get_profile()
	if profile == null:
		return _fail(Reason.NO_PROFILE, q)
	if not profile.vaultable:
		return _fail(Reason.NOT_VAULTABLE, q)

	var flat_normal := Vector3(hit_normal.x, 0.0, hit_normal.z)
	if flat_normal.length_squared() < 0.0001:
		return _fail(Reason.BAD_ANGLE, q)
	flat_normal = flat_normal.normalized()
	var inward_normal := -flat_normal
	var approach_deg := rad_to_deg(inward_normal.angle_to(flat_fwd))
	var allowed_angle_deg := minf(profile.max_approach_angle_deg, approach_max_deg)
	if approach_deg > allowed_angle_deg + 0.001:
		return _fail(Reason.BAD_ANGLE, q)

	# Step 4: Grounded, speed bounds, and horizontal takeoff distance
	if not q.grounded:
		return _fail(Reason.NOT_GROUNDED, q)
	if q.speed_mps < speed_min_mps - 0.0001:
		return _fail(Reason.SPEED_LOW, q)
	if q.speed_mps > speed_max_mps + 0.0001:
		return _fail(Reason.SPEED_HIGH, q)

	var horiz_to_face := Vector3(hit_pos.x - q.origin.x, 0.0, hit_pos.z - q.origin.z)
	var takeoff_dist := horiz_to_face.length()
	if takeoff_dist < takeoff_min_m - 0.0001:
		return _fail(Reason.TAKEOFF_TOO_CLOSE, q)
	if takeoff_dist > takeoff_max_m + 0.0001:
		return _fail(Reason.TAKEOFF_TOO_FAR, q)

	# Step 5: Physical box bounds measurement (oriented box height & perpendicular face thickness)
	var bounds := _measure_obstacle_bounds(collider, hit_shape_idx, flat_normal, q.origin.y, profile)
	var top_world_y := float(bounds["top_world_y"])
	var measured_height := float(bounds["height"])
	var measured_thickness := float(bounds["thickness"])

	if absf(measured_height - profile.top_height_m) > profile_tol_m + 0.0001:
		return _fail(Reason.PROFILE_MISMATCH, q)
	if measured_height < height_min_m - 0.0001:
		return _fail(Reason.TOO_LOW, q)
	if measured_height > height_max_m + 0.0001:
		return _fail(Reason.TOO_HIGH, q)
	if measured_thickness > thickness_max_m + 0.0001:
		return _fail(Reason.TOO_THICK, q)

	var cos_approach := clampf(inward_normal.dot(flat_fwd), 0.1, 1.0)
	var crossing_dist := measured_thickness / cos_approach
	var front_face_xz := Vector3(hit_pos.x, q.origin.y, hit_pos.z)
	var far_face_xz := front_face_xz + flat_fwd * crossing_dist
	var obstacle_mid_xz := front_face_xz.lerp(far_face_xz, 0.5)
	var apex_pos := Vector3(obstacle_mid_xz.x, top_world_y + apex_clear_m, obstacle_mid_xz.z)
	var landing_xz := far_face_xz + flat_fwd * landing_offset_m

	# Step 6: Ceiling and 2-segment parabolic arc swept clearance (WORLD | VAULTABLE = 5)
	var world_mask := VaultLayers.WORLD | VaultLayers.VAULTABLE

	# 6a. Ceiling sweep directly above obstacle from top_world_y + 0.05 up to top_world_y + ceiling_clear_m
	_box_shape.size = Vector3(0.70, 0.10, maxf(0.45, minf(measured_thickness, 0.90)))
	var ceil_start := Vector3(obstacle_mid_xz.x, top_world_y + 0.10, obstacle_mid_xz.z)
	var ceil_delta := Vector3(0.0, maxf(0.05, ceiling_clear_m - 0.15), 0.0)
	if _run_shapecast(_box_shape, ceil_start, ceil_delta, world_mask, collider, max_casts):
		return _fail(Reason.CEILING_BLOCKED, q)

	# 6b. Ascending and descending tucked-body arc sweeps
	_capsule_shape.radius = 0.25
	_capsule_shape.height = 0.80
	var arc_start := Vector3(q.origin.x, q.origin.y + 1.00, q.origin.z)
	var arc_apex := Vector3(apex_pos.x, apex_pos.y + 0.45, apex_pos.z)
	if _run_shapecast(_capsule_shape, arc_start, arc_apex - arc_start, world_mask, collider, max_casts):
		return _fail(Reason.ARC_BLOCKED, q)

	var arc_exit_xz := far_face_xz + flat_fwd * minf(0.05, landing_offset_m * 0.2)
	var arc_end := Vector3(arc_exit_xz.x, maxf(q.origin.y + 1.10, top_world_y + 0.25), arc_exit_xz.z)
	if _run_shapecast(_capsule_shape, arc_apex, arc_end - arc_apex, world_mask, collider, max_casts):
		return _fail(Reason.ARC_BLOCKED, q)

	# Step 7: Landing floor raycast and landing space clearance
	var floor_ray_from := Vector3(landing_xz.x, q.origin.y + 0.75, landing_xz.z)
	var floor_ray_to := Vector3(landing_xz.x, q.origin.y - 2.0, landing_xz.z)
	var floor_hit := _intersect_ray(space, floor_ray_from, floor_ray_to, world_mask, true, max_casts)
	if floor_hit.is_empty():
		return _fail(Reason.NO_FLOOR_AT_LANDING, q)

	var floor_normal := floor_hit["normal"] as Vector3
	if floor_normal.length_squared() < 0.01:
		return _fail(Reason.LANDING_BLOCKED, q)

	var floor_hit_pos := floor_hit["position"] as Vector3
	var landing_floor_y := floor_hit_pos.y
	if absf(landing_floor_y - q.origin.y) > landing_floor_tol_m + 0.0001:
		return _fail(Reason.LANDING_STEP_TOO_BIG, q)

	var landing_pos := Vector3(landing_xz.x, landing_floor_y, landing_xz.z)
	var stand_cap_h := maxf(landing_clear_radius_m * 2.0 + 0.05, body_height_m - 0.15)
	_capsule_shape.radius = landing_clear_radius_m
	_capsule_shape.height = stand_cap_h
	var land_center := Vector3(landing_pos.x, landing_pos.y + 0.10 + stand_cap_h * 0.5, landing_pos.z)
	if _run_shapecast(_capsule_shape, land_center, Vector3.ZERO, world_mask, collider, max_casts):
		return _fail(Reason.LANDING_BLOCKED, q)

	# Step 8: Build valid VaultCandidate
	var cand := VaultCandidate.new()
	cand.valid = true
	cand.reason = reason_name(Reason.OK)
	cand.obstacle_id = profile.profile_id if not String(profile.profile_id).is_empty() else StringName(collider.name)
	cand.takeoff_pos = q.origin
	cand.apex_pos = apex_pos
	cand.landing_pos = landing_pos
	cand.forward = flat_fwd
	cand.obstacle_top_y = top_world_y
	cand.created_at_s = q.now_s
	cand.expires_at_s = q.now_s + candidate_ttl_s
	cand.source_origin = q.origin
	cand.source_speed_mps = q.speed_mps
	_shape_cast.enabled = false
	return cand


func _fail(code: int, q: VaultQuery) -> VaultCandidate:
	if _shape_cast != null:
		_shape_cast.enabled = false
	var cand := VaultCandidate.new()
	cand.valid = false
	cand.reason = reason_name(code)
	if q != null:
		cand.created_at_s = q.now_s
		cand.expires_at_s = q.now_s
		cand.source_origin = q.origin
		cand.source_speed_mps = q.speed_mps
		cand.forward = q.forward
	return cand


func _intersect_ray(
	space: PhysicsDirectSpaceState3D,
	from_pt: Vector3,
	to_pt: Vector3,
	mask: int,
	hit_from_inside: bool,
	max_casts: int
) -> Dictionary:
	if _cast_count >= max_casts:
		return {}
	_cast_count += 1
	_ray_query.from = from_pt
	_ray_query.to = to_pt
	_ray_query.collision_mask = mask
	_ray_query.hit_from_inside = hit_from_inside
	_ray_query.exclude = _empty_excludes
	return space.intersect_ray(_ray_query)


func _run_shapecast(
	shape: Shape3D,
	start_pos: Vector3,
	delta_vec: Vector3,
	mask: int,
	exclude_obj: CollisionObject3D,
	max_casts: int
) -> bool:
	if _shape_cast == null or _cast_count >= max_casts:
		return false
	_cast_count += 1
	_shape_cast.enabled = false
	_shape_cast.shape = shape
	_shape_cast.collision_mask = mask
	_shape_cast.clear_exceptions()
	if exclude_obj != null:
		_shape_cast.add_exception(exclude_obj)
	_shape_cast.global_transform = Transform3D(Basis.IDENTITY, start_pos)
	_shape_cast.target_position = delta_vec
	_shape_cast.force_shapecast_update()
	var collided := _shape_cast.is_colliding()
	_shape_cast.clear_exceptions()
	_shape_cast.enabled = false
	return collided


func _measure_obstacle_bounds(
	collider: CollisionObject3D,
	shape_idx: int,
	flat_normal: Vector3,
	feet_y: float,
	profile: VaultObstacleProfile
) -> Dictionary:
	var shape_node: CollisionShape3D = null
	var owner_id := collider.shape_find_owner(shape_idx)
	if owner_id >= 0:
		var owner_obj := collider.shape_owner_get_owner(owner_id)
		if owner_obj is CollisionShape3D:
			shape_node = owner_obj as CollisionShape3D

	if shape_node == null:
		for child in collider.get_children():
			if child is CollisionShape3D and (child as CollisionShape3D).shape is BoxShape3D:
				shape_node = child as CollisionShape3D
				break

	if shape_node != null and shape_node.shape is BoxShape3D:
		var box := shape_node.shape as BoxShape3D
		var xform := shape_node.global_transform
		var ex := xform.basis.x * (0.5 * box.size.x)
		var ey := xform.basis.y * (0.5 * box.size.y)
		var ez := xform.basis.z * (0.5 * box.size.z)
		var top_world_y := xform.origin.y + absf(ex.y) + absf(ey.y) + absf(ez.y)
		var measured_height := top_world_y - feet_y
		var measured_thickness := 2.0 * (absf(ex.dot(flat_normal)) + absf(ey.dot(flat_normal)) + absf(ez.dot(flat_normal)))
		return {
			"top_world_y": top_world_y,
			"height": measured_height,
			"thickness": measured_thickness,
		}

	return {
		"top_world_y": feet_y + profile.top_height_m,
		"height": profile.top_height_m,
		"thickness": profile.thickness_m,
	}


func _get_tuning() -> Node:
	if is_inside_tree():
		return get_node_or_null("/root/Tuning")
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		return (loop as SceneTree).root.get_node_or_null("Tuning")
	return null


func _tuning_float(key: String, fallback: float) -> float:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", key, fallback))
	return fallback


func _tuning_int(key: String, fallback: int) -> int:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_int"):
		return int(tuning.call("get_int", key, fallback))
	return fallback
```
