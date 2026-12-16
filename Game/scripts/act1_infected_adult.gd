class_name Act1InfectedAdult
extends CharacterBody3D

## First severely infected adult for the Act 1 slice. It is created by the builder only
## after the one-way town reveal gate. Lightweight mobile steering: direct pursuit with
## whisker avoidance and stuck detection (no navmesh, no per-frame allocations beyond
## five ray queries). It never targets protected entities; combat damage and the unarmed
## fighting set are owner-gated and intentionally not implemented here.

signal contact_made(target: Node3D)

const CHARACTER_VISUAL_SCRIPT := preload("res://scripts/act1_character_visual.gd")
## Same collision layer the combat foundation uses for hostile agents (CombatDummy).
const HOSTILE_COLLISION_LAYER := 8
const WORLD_MASK := 1
const WHISKER_ANGLES: Array[float] = [0.0, 0.6, -0.6, 1.2, -1.2]
const WHISKER_LENGTH := 1.6
const CLEAR_DISTANCE := 1.15

@export var move_speed: float = 1.75
@export var aware_distance: float = 90.0
@export var contact_distance: float = 1.55
@export var stopping_distance: float = 1.35

var target: CharacterBody3D = null
var route: PackedVector3Array = PackedVector3Array()
var visual_palette: Array[StandardMaterial3D] = []
var _visual: Act1CharacterVisual = null
var _gravity: float = 18.0
var _stuck_check_elapsed: float = 0.0
var _stuck_anchor: Vector3 = Vector3.ZERO
var _detour_remaining: float = 0.0
var _detour_sign: float = 1.0
var _contact_cooldown: float = 0.0
var _stagger_remaining_s: float = 0.0
var _shove_remaining_s: float = 0.0
var _shove_velocity: Vector3 = Vector3.ZERO
var _last_clamped_push_m: float = 0.0
var _contact_pause_remaining_s: float = 0.0

const SHOVE_DURATION_S: float = 0.25
const SHOVE_WALL_CLEARANCE_M: float = 0.30
const MIN_CONTACT_SEPARATION_M: float = 1.08
const CONTACT_RECOIL_PAUSE_S: float = 0.45


func _ready() -> void:
	name = "AdultInfected_01"
	add_to_group("adult_infected")
	collision_layer = HOSTILE_COLLISION_LAYER
	collision_mask = WORLD_MASK
	floor_snap_length = 0.22
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.78
	collision.shape = capsule
	collision.position.y = 0.89
	add_child(collision)
	_visual = CHARACTER_VISUAL_SCRIPT.new() as Act1CharacterVisual
	_visual.name = "InfectedAdultVisual"
	_visual.style = Act1CharacterVisual.Style.INFECTED_ADULT
	if visual_palette.size() >= 7:
		_visual.set_shared_palette(visual_palette)
	add_child(_visual)
	var safety_tag := SafetyEntityTag.new()
	safety_tag.name = "SafetyTag"
	safety_tag.entity_id = &"act1_adult_01"
	safety_tag.faction = SafetyTypes.Faction.HOSTILE
	safety_tag.fear_enabled = false
	add_child(safety_tag)
	_stuck_anchor = global_position


func set_target(value: CharacterBody3D) -> void:
	target = value


func set_route(points: PackedVector3Array) -> void:
	route = points


## Fractional position of p along the route (segment index + 0..1).
func _route_param(p: Vector3) -> float:
	var best_dist := INF
	var best_param := 0.0
	for i in range(route.size() - 1):
		var a := route[i]
		var b := route[i + 1]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var ap := Vector2(p.x - a.x, p.z - a.z)
		var t := clampf(ap.dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var closest := Vector2(a.x, a.z) + ab * t
		var dist := Vector2(p.x, p.z).distance_to(closest)
		if dist < best_dist:
			best_dist = dist
			best_param = float(i) + t
	return best_param


func _has_line_of_sight() -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var space := get_world_3d().direct_space_state
	for height in [0.6, 1.5]:
		var from := global_position + Vector3(0.0, height, 0.0)
		var to := target.global_position + Vector3(0.0, height, 0.0)
		var query := PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK)
		query.exclude = [get_rid(), target.get_rid()]
		if not space.intersect_ray(query).is_empty():
			return false
	return true


func _desired_direction() -> Vector3:
	var flat := target.global_position - global_position
	flat.y = 0.0
	if route.size() < 2 or _has_line_of_sight():
		return flat.normalized()
	var own := _route_param(global_position)
	var goal := _route_param(target.global_position)
	var index := int(floor(own))
	var waypoint_index := index + 1 if goal > own else (index if own - float(index) > 0.08 else maxi(index - 1, 0))
	waypoint_index = clampi(waypoint_index, 0, route.size() - 1)
	var way := route[waypoint_index] - global_position
	way.y = 0.0
	if way.length() < 0.8:
		return flat.normalized()
	return way.normalized()


func set_visual_palette(value: Array[StandardMaterial3D]) -> void:
	visual_palette.clear()
	visual_palette.append_array(value)


func get_speed_xz() -> float:
	return Vector2(velocity.x, velocity.z).length()


func get_distance_to_target() -> float:
	if target == null or not is_instance_valid(target):
		return INF
	var to_target := target.global_position - global_position
	return Vector2(to_target.x, to_target.z).length()


func is_staggered() -> bool:
	return _stagger_remaining_s > 0.0 or _shove_remaining_s > 0.0


func get_last_clamped_push_m() -> float:
	return _last_clamped_push_m


## Applies physical shove knockback clamped against world walls and sets stun stagger duration.
func apply_shove(direction: Vector3, distance_m: float, stagger_s: float) -> void:
	var dir_xz := Vector3(direction.x, 0.0, direction.z)
	if dir_xz.length_squared() <= 0.0001:
		dir_xz = -global_transform.basis.z
		dir_xz.y = 0.0
	if dir_xz.length_squared() <= 0.0001:
		dir_xz = Vector3.FORWARD
	dir_xz = dir_xz.normalized()

	var clamped_dist := maxf(0.0, distance_m)
	if is_inside_tree() and get_world_3d() != null and clamped_dist > 0.001:
		var space := get_world_3d().direct_space_state
		if space != null:
			var ray_origin := global_position + Vector3(0.0, 0.9, 0.0)
			var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + dir_xz * clamped_dist, WORLD_MASK)
			var excludes: Array[RID] = [get_rid()]
			if target != null and is_instance_valid(target):
				excludes.append(target.get_rid())
			query.exclude = excludes
			var hit := space.intersect_ray(query)
			if not hit.is_empty():
				var hit_dist := ray_origin.distance_to(hit.position as Vector3)
				clamped_dist = maxf(0.0, hit_dist - SHOVE_WALL_CLEARANCE_M)

	_last_clamped_push_m = clamped_dist
	_shove_remaining_s = SHOVE_DURATION_S if clamped_dist > 0.001 else 0.0
	_shove_velocity = dir_xz * (clamped_dist / SHOVE_DURATION_S) if _shove_remaining_s > 0.0 else Vector3.ZERO
	_stagger_remaining_s = maxf(_stagger_remaining_s, maxf(0.0, stagger_s))
	_contact_cooldown = maxf(_contact_cooldown, maxf(0.25, stagger_s))


func _physics_process(delta: float) -> void:
	_contact_cooldown = maxf(0.0, _contact_cooldown - delta)
	if _shove_remaining_s > 0.0:
		var step_dt := minf(delta, _shove_remaining_s)
		_shove_remaining_s = maxf(0.0, _shove_remaining_s - delta)
		move_and_collide(_shove_velocity * step_dt)
	if _stagger_remaining_s > 0.0:
		_stagger_remaining_s = maxf(0.0, _stagger_remaining_s - delta)
	if _contact_pause_remaining_s > 0.0:
		_contact_pause_remaining_s = maxf(0.0, _contact_pause_remaining_s - delta)
	var distance := get_distance_to_target()
	var staggered := is_staggered()
	var pausing := _contact_pause_remaining_s > 0.0
	var chasing := (not staggered) and (not pausing) and distance > stopping_distance and distance <= aware_distance
	if staggered or pausing:
		velocity.x = move_toward(velocity.x, 0.0, 9.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 9.0 * delta)
	elif chasing:
		var flat := target.global_position - global_position
		flat.y = 0.0
		var direction := _steer(_desired_direction(), delta)
		var desired := direction * move_speed
		velocity.x = move_toward(velocity.x, desired.x, 3.8 * delta)
		velocity.z = move_toward(velocity.z, desired.z, 3.8 * delta)
		if Vector2(velocity.x, velocity.z).length() > 0.15:
			var wanted_yaw := atan2(-velocity.x, -velocity.z)
			rotation.y = lerp_angle(rotation.y, wanted_yaw, clampf(delta * 4.0, 0.0, 1.0))
	else:
		velocity.x = move_toward(velocity.x, 0.0, 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 5.0 * delta)
		if target != null and is_instance_valid(target) and distance <= stopping_distance + 0.2:
			var face := target.global_position - global_position
			rotation.y = lerp_angle(rotation.y, atan2(-face.x, -face.z), clampf(delta * 4.0, 0.0, 1.0))
	if _visual != null:
		_visual.set_threatening((not staggered) and distance <= 2.4)
	if (not staggered) and distance <= contact_distance and _contact_cooldown <= 0.0:
		_contact_cooldown = 2.0
		_contact_pause_remaining_s = CONTACT_RECOIL_PAUSE_S
		contact_made.emit(target)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	_enforce_contact_separation()
	if chasing:
		_update_stuck(delta)


func _enforce_contact_separation() -> void:
	if is_staggered() or target == null or not is_instance_valid(target):
		return
	var away := global_position - target.global_position
	away.y = 0.0
	var dist := away.length()
	if dist <= 0.0001 or dist >= MIN_CONTACT_SEPARATION_M:
		return
	var push_dir := away / dist
	var push_vec := push_dir * (MIN_CONTACT_SEPARATION_M - dist)
	move_and_collide(push_vec)
	# Stop any remaining velocity carrying the infected into the player.
	var inward := velocity.x * push_dir.x + velocity.z * push_dir.z
	if inward < 0.0:
		velocity.x -= push_dir.x * inward
		velocity.z -= push_dir.z * inward


func _steer(desired: Vector3, delta: float) -> Vector3:
	var space := get_world_3d().direct_space_state
	var origin := global_position + Vector3(0.0, 0.9, 0.0)
	var base_yaw := atan2(desired.x, desired.z)
	if _detour_remaining > 0.0:
		_detour_remaining -= delta
		base_yaw += _detour_sign * 1.1
	var best := desired
	var best_free := -1.0
	for angle in WHISKER_ANGLES:
		var yaw := base_yaw + angle
		var dir := Vector3(sin(yaw), 0.0, cos(yaw))
		var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * WHISKER_LENGTH, WORLD_MASK)
		query.exclude = [get_rid()]
		var hit := space.intersect_ray(query)
		var free_length := WHISKER_LENGTH if hit.is_empty() else origin.distance_to(hit.position as Vector3)
		if free_length >= CLEAR_DISTANCE:
			return dir
		if free_length > best_free:
			best_free = free_length
			best = dir
	return best


func _update_stuck(delta: float) -> void:
	_stuck_check_elapsed += delta
	if _stuck_check_elapsed < 1.5:
		return
	var moved := Vector2(global_position.x - _stuck_anchor.x, global_position.z - _stuck_anchor.z).length()
	if moved < 0.35:
		_detour_remaining = 1.2
		_detour_sign = -_detour_sign
	_stuck_anchor = global_position
	_stuck_check_elapsed = 0.0
