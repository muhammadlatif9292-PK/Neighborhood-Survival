class_name SafetyEntityTag
extends Node

const GROUP: StringName = &"safety_tag"

const DEFAULT_RATTLED_DISTANCE_M: float = 15.0
const DEFAULT_GUNFIRE_RADIUS_M: float = 20.0
const DEFAULT_EXPLOSION_RADIUS_M: float = 25.0
const DEFAULT_BOLT_AFTER_S: float = 8.0
const DEFAULT_RECOVER_AFTER_S: float = 5.0

signal fear_state_changed(old_state: int, new_state: int)

@export var entity_id: StringName = &""
@export var faction: SafetyTypes.Faction = SafetyTypes.Faction.HOSTILE
@export var fear_enabled: bool = false:
	set(value):
		fear_enabled = value
		_update_processing()

var _fear_state: int = SafetyTypes.FearState.CALM
var _panic_elapsed_s: float = 0.0
var _calm_elapsed_s: float = 0.0


func _enter_tree() -> void:
	if not is_in_group(GROUP):
		add_to_group(GROUP)
	_update_processing()


func _ready() -> void:
	_update_processing()


func _exit_tree() -> void:
	if is_in_group(GROUP):
		remove_from_group(GROUP)
	set_physics_process(false)


static func find_for(obj: Variant) -> SafetyEntityTag:
	if obj == null or typeof(obj) != TYPE_OBJECT or not is_instance_valid(obj):
		return null
	if obj is SafetyEntityTag:
		return obj as SafetyEntityTag
	if not (obj is Node):
		return null

	var cur: Node = obj as Node
	while cur != null:
		if cur is Window:
			break
		var named: Node = cur.get_node_or_null("SafetyTag")
		if named is SafetyEntityTag:
			return named as SafetyEntityTag
		for child in cur.get_children():
			if child is SafetyEntityTag:
				return child as SafetyEntityTag
		cur = cur.get_parent()
	return null


func get_world_aabb() -> AABB:
	var host: Node3D = get_parent() as Node3D
	if host == null:
		return AABB()

	var result: AABB = AABB()
	var has_any: bool = false
	var shapes: Array[CollisionShape3D] = []
	_collect_collision_shapes(host, shapes)

	for col in shapes:
		if col == null or col.disabled or col.shape == null:
			continue
		var shape_aabb: AABB = _compute_shape_world_aabb(col)
		if shape_aabb.size.length_squared() <= 0.0000001:
			continue
		if not has_any:
			result = shape_aabb
			has_any = true
		else:
			result = result.merge(shape_aabb)

	if not has_any:
		var origin: Vector3 = host.global_position if host.is_inside_tree() else host.position
		return AABB(origin, Vector3.ZERO)
	return result


func get_fear_state() -> int:
	return _fear_state


func reset_fear() -> void:
	var prev: int = _fear_state
	_fear_state = SafetyTypes.FearState.CALM
	_panic_elapsed_s = 0.0
	_calm_elapsed_s = 0.0
	_update_processing()
	if prev != _fear_state:
		fear_state_changed.emit(prev, _fear_state)


func report_threat_distance(distance_m: float) -> void:
	if not fear_enabled:
		return
	var rattled_dist: float = _get_tuning_float("combat_foundation.fear.rattled_distance_m", DEFAULT_RATTLED_DISTANCE_M)
	if distance_m <= rattled_dist:
		_calm_elapsed_s = 0.0
		if _fear_state == SafetyTypes.FearState.CALM:
			_set_fear_state(SafetyTypes.FearState.RATTLED)


func report_gunfire(distance_m: float) -> void:
	if not fear_enabled:
		return
	var gunfire_r: float = _get_tuning_float("combat_foundation.fear.gunfire_radius_m", DEFAULT_GUNFIRE_RADIUS_M)
	if distance_m <= gunfire_r:
		_calm_elapsed_s = 0.0
		if _fear_state == SafetyTypes.FearState.CALM:
			_set_fear_state(SafetyTypes.FearState.RATTLED)


func report_explosion(distance_m: float) -> void:
	if not fear_enabled:
		return
	var exp_r: float = _get_tuning_float("combat_foundation.fear.explosion_radius_m", DEFAULT_EXPLOSION_RADIUS_M)
	if distance_m <= exp_r:
		_escalate_to_panicking()


func report_grab_attempt() -> void:
	if not fear_enabled:
		return
	_escalate_to_panicking()


func notify_rescued() -> void:
	if not fear_enabled:
		return
	if _fear_state == SafetyTypes.FearState.BOLTS:
		_panic_elapsed_s = 0.0
		_calm_elapsed_s = 0.0
		_set_fear_state(SafetyTypes.FearState.RATTLED)


func step_fear(delta: float) -> void:
	if not fear_enabled or delta <= 0.0:
		return
	if _fear_state == SafetyTypes.FearState.CALM or _fear_state == SafetyTypes.FearState.BOLTS:
		return

	var bolt_after_s: float = maxf(0.01, _get_tuning_float("combat_foundation.fear.bolt_after_s", DEFAULT_BOLT_AFTER_S))
	var recover_after_s: float = maxf(0.01, _get_tuning_float("combat_foundation.fear.recover_after_s", DEFAULT_RECOVER_AFTER_S))

	_calm_elapsed_s += delta

	if _fear_state == SafetyTypes.FearState.PANICKING:
		_panic_elapsed_s += delta
		if _calm_elapsed_s >= recover_after_s - 0.0001:
			_calm_elapsed_s = maxf(0.0, _calm_elapsed_s - recover_after_s)
			_panic_elapsed_s = 0.0
			_set_fear_state(SafetyTypes.FearState.RATTLED)
			return
		if _panic_elapsed_s >= bolt_after_s - 0.0001:
			_panic_elapsed_s = 0.0
			_calm_elapsed_s = 0.0
			_set_fear_state(SafetyTypes.FearState.BOLTS)
			return

	if _fear_state == SafetyTypes.FearState.RATTLED:
		if _calm_elapsed_s >= recover_after_s - 0.0001:
			_calm_elapsed_s = 0.0
			_panic_elapsed_s = 0.0
			_set_fear_state(SafetyTypes.FearState.CALM)


func _physics_process(delta: float) -> void:
	step_fear(delta)


func _escalate_to_panicking() -> void:
	_calm_elapsed_s = 0.0
	if _fear_state == SafetyTypes.FearState.CALM:
		_set_fear_state(SafetyTypes.FearState.RATTLED)
		_panic_elapsed_s = 0.0
		_set_fear_state(SafetyTypes.FearState.PANICKING)
	elif _fear_state == SafetyTypes.FearState.RATTLED:
		_panic_elapsed_s = 0.0
		_set_fear_state(SafetyTypes.FearState.PANICKING)


func _set_fear_state(next_state: int) -> void:
	if next_state == _fear_state:
		return
	var old_state: int = _fear_state
	_fear_state = next_state
	_update_processing()
	fear_state_changed.emit(old_state, _fear_state)


func _update_processing() -> void:
	var active: bool = fear_enabled and _fear_state != SafetyTypes.FearState.CALM
	set_physics_process(active)


func _collect_collision_shapes(node: Node, out_shapes: Array[CollisionShape3D]) -> void:
	for child in node.get_children():
		if child is CollisionShape3D:
			out_shapes.append(child as CollisionShape3D)
		elif not (child is SafetyEntityTag):
			_collect_collision_shapes(child, out_shapes)


func _compute_shape_world_aabb(col: CollisionShape3D) -> AABB:
	var xform: Transform3D = col.global_transform if col.is_inside_tree() else col.transform
	var shape: Shape3D = col.shape

	if shape is BoxShape3D:
		var box: BoxShape3D = shape as BoxShape3D
		var hx: Vector3 = xform.basis.x * (box.size.x * 0.5)
		var hy: Vector3 = xform.basis.y * (box.size.y * 0.5)
		var hz: Vector3 = xform.basis.z * (box.size.z * 0.5)
		var half: Vector3 = Vector3(
			absf(hx.x) + absf(hy.x) + absf(hz.x),
			absf(hx.y) + absf(hy.y) + absf(hz.y),
			absf(hx.z) + absf(hy.z) + absf(hz.z)
		)
		return AABB(xform.origin - half, half * 2.0)

	if shape is SphereShape3D:
		var sph: SphereShape3D = shape as SphereShape3D
		var max_s: float = maxf(xform.basis.x.length(), maxf(xform.basis.y.length(), xform.basis.z.length()))
		var r: float = sph.radius * max_s
		var half_s: Vector3 = Vector3(r, r, r)
		return AABB(xform.origin - half_s, half_s * 2.0)

	if shape is CapsuleShape3D:
		var cap: CapsuleShape3D = shape as CapsuleShape3D
		var max_sc: float = maxf(xform.basis.x.length(), maxf(xform.basis.y.length(), xform.basis.z.length()))
		var r_c: float = cap.radius * max_sc
		var seg_half: float = maxf(0.0, cap.height * 0.5 - cap.radius)
		var p0: Vector3 = xform.origin + xform.basis.y * seg_half
		var p1: Vector3 = xform.origin - xform.basis.y * seg_half
		var min_v: Vector3 = Vector3(
			minf(p0.x, p1.x) - r_c,
			minf(p0.y, p1.y) - r_c,
			minf(p0.z, p1.z) - r_c
		)
		var max_v: Vector3 = Vector3(
			maxf(p0.x, p1.x) + r_c,
			maxf(p0.y, p1.y) + r_c,
			maxf(p0.z, p1.z) + r_c
		)
		return AABB(min_v, max_v - min_v)

	return AABB()


func _get_tuning() -> Node:
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree:
		var tree: SceneTree = loop as SceneTree
		if tree.root != null:
			return tree.root.get_node_or_null("Tuning")
	return null


func _get_tuning_float(key: String, fallback: float) -> float:
	var tuning: Node = _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", key, fallback))
	return fallback
