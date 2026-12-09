class_name SafetyTargetFilter
extends RefCounted

const DEFAULT_UNTAGGED_POLICY: String = "PROTECT"
const DEFAULT_NEUTRAL_DAMAGEABLE: bool = false
const DEFAULT_AIM_ASSIST_INCLUDES_NEUTRAL: bool = false
const DEFAULT_PROTECT_MARGIN_M: float = 0.35
const DEFAULT_RETICLE_HOLD_S: float = 0.20
const DEFAULT_TEST_RAY_MAX_M: float = 60.0
const DEFAULT_EXTRA_NOTIFY_M: float = 6.0

signal protected_blocked(entity_id: StringName, vector: int)
signal reticle_lowered(entity_id: StringName)
signal reticle_cleared


class RayVerdict:
	extends RefCounted

	var allow_fire: bool = true
	var reticle_lowered: bool = false
	var reason: StringName = &"CLEAR"
	var hit_collider: Object = null
	var hit_position: Vector3 = Vector3.ZERO
	var hit_normal: Vector3 = Vector3.ZERO
	var hit_distance: float = -1.0
	var hit_faction: int = SafetyTypes.UNTAGGED
	var blocking_entity_id: StringName = &""
	var blocking_distance: float = -1.0


class HitVerdict:
	extends RefCounted

	var allow_damage: bool = false
	var reason: StringName = &""
	var entity_id: StringName = &""
	var faction: int = SafetyTypes.UNTAGGED


class AoeResult:
	extends RefCounted

	var allowed_targets: Array[Object] = []
	var blocked_entity_ids: Array[StringName] = []
	var protected_nearby: Array[StringName] = []


class MeleeResult:
	extends RefCounted

	var allowed_targets: Array[Object] = []
	var blocked_entity_ids: Array[StringName] = []
	var suppressed: bool = false


var _tree: SceneTree = null
var _neutral_damageable: bool = DEFAULT_NEUTRAL_DAMAGEABLE
var _aim_assist_includes_neutral: bool = DEFAULT_AIM_ASSIST_INCLUDES_NEUTRAL

var _reticle_is_lowered: bool = false
var _reticle_entity_id: StringName = &""
var _reticle_hold_timer: float = 0.0

var _stats: Dictionary = {}


func _init() -> void:
	reset_stats()


func setup(tree: SceneTree) -> void:
	_tree = tree
	_neutral_damageable = _get_tuning_bool("combat_foundation.neutral_damageable", DEFAULT_NEUTRAL_DAMAGEABLE)
	_aim_assist_includes_neutral = _get_tuning_bool(
		"combat_foundation.aim_assist_includes_neutral",
		DEFAULT_AIM_ASSIST_INCLUDES_NEUTRAL
	)
	reset_reticle()
	reset_stats()


func set_neutral_damageable(v: bool) -> void:
	_neutral_damageable = v


func is_neutral_damageable() -> bool:
	return _neutral_damageable


func set_aim_assist_includes_neutral(v: bool) -> void:
	_aim_assist_includes_neutral = v


func is_aim_assist_includes_neutral() -> bool:
	return _aim_assist_includes_neutral


func classify(target: Variant) -> int:
	if target == null or typeof(target) != TYPE_OBJECT or not is_instance_valid(target):
		return SafetyTypes.UNTAGGED
	var obj: Object = target as Object
	var tag: SafetyEntityTag = SafetyEntityTag.find_for(obj)
	if tag == null:
		return SafetyTypes.UNTAGGED
	return int(tag.faction)


func is_protected(target: Variant) -> bool:
	if target == null or typeof(target) != TYPE_OBJECT or not is_instance_valid(target):
		return true
	var fac: int = classify(target)
	if fac == SafetyTypes.UNTAGGED:
		var policy: String = _get_tuning_str("combat_foundation.untagged_policy", DEFAULT_UNTAGGED_POLICY).to_upper()
		return policy == "PROTECT"
	if fac == SafetyTypes.Faction.PROTECTED_CAMEO or fac == SafetyTypes.Faction.PROTECTED_ALLY:
		return true
	if fac == SafetyTypes.Faction.NEUTRAL:
		return not _neutral_damageable
	return false


func evaluate_ray_target(
	space: PhysicsDirectSpaceState3D,
	origin: Vector3,
	direction: Vector3,
	max_distance_m: float = -1.0,
	mask: int = 0xFFFFFFFF,
	exclude: Array[RID] = []
) -> RayVerdict:
	_record_vector_query(SafetyTypes.Vec.RAY)

	var verdict: RayVerdict = RayVerdict.new()
	var max_dist: float = max_distance_m if max_distance_m > 0.0 else _get_tuning_float("combat_foundation.test_ray_max_m", DEFAULT_TEST_RAY_MAX_M)
	var dir: Vector3 = direction.normalized() if direction.length_squared() > 0.000001 else Vector3.FORWARD
	var first_hit_distance: float = max_dist
	var has_hit: bool = false

	if space != null:
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, origin + dir * max_dist, mask)
		query.collide_with_bodies = true
		query.collide_with_areas = false
		query.hit_from_inside = false
		query.exclude = exclude
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty():
			has_hit = true
			var raw_col: Variant = hit.get("collider", null)
			if raw_col != null and typeof(raw_col) == TYPE_OBJECT and is_instance_valid(raw_col):
				verdict.hit_collider = raw_col as Object
			var raw_pos: Variant = hit.get("position", Vector3.ZERO)
			if raw_pos is Vector3:
				verdict.hit_position = raw_pos as Vector3
			var raw_norm: Variant = hit.get("normal", Vector3.ZERO)
			if raw_norm is Vector3:
				verdict.hit_normal = raw_norm as Vector3
			first_hit_distance = origin.distance_to(verdict.hit_position)
			verdict.hit_distance = first_hit_distance
			verdict.hit_faction = classify(verdict.hit_collider)

			if is_protected(verdict.hit_collider):
				verdict.allow_fire = false
				verdict.reticle_lowered = true
				verdict.reason = &"PROTECTED_HIT"
				verdict.blocking_entity_id = _resolve_entity_id(verdict.hit_collider)
				verdict.blocking_distance = first_hit_distance
				_record_protected_block(verdict.blocking_entity_id, SafetyTypes.Vec.RAY, false)
				return verdict

	var margin_probe: Dictionary = _find_protected_in_segment(origin, dir, first_hit_distance, exclude, null)
	if bool(margin_probe["found"]):
		var block_id: StringName = margin_probe["entity_id"] as StringName
		verdict.allow_fire = false
		verdict.reticle_lowered = true
		verdict.reason = &"PROTECTED_MARGIN"
		verdict.blocking_entity_id = block_id
		verdict.blocking_distance = float(margin_probe["distance"])
		_record_protected_block(block_id, SafetyTypes.Vec.RAY, true)
		return verdict

	verdict.allow_fire = true
	verdict.reticle_lowered = false
	verdict.reason = &"HOSTILE_HIT" if has_hit else &"CLEAR"
	_stats["ray_allowed"] = int(_stats["ray_allowed"]) + 1
	return verdict


func filter_aim_candidates(origin: Vector3, candidates: Array) -> Array[Node3D]:
	_record_vector_query(SafetyTypes.Vec.AIM_ASSIST)

	var allowed: Array[Node3D] = []
	var empty_exclude: Array[RID] = []

	for raw_cand in candidates:
		if raw_cand == null or typeof(raw_cand) != TYPE_OBJECT or not is_instance_valid(raw_cand):
			continue
		if not (raw_cand is Node3D):
			continue
		var cand: Node3D = raw_cand as Node3D
		var fac: int = classify(cand)

		if is_protected(cand):
			_record_protected_block(_resolve_entity_id(cand), SafetyTypes.Vec.AIM_ASSIST, false)
			continue

		if fac == SafetyTypes.Faction.NEUTRAL:
			if not _aim_assist_includes_neutral:
				continue
		elif fac != SafetyTypes.Faction.HOSTILE:
			continue

		var cand_pos: Vector3 = cand.global_position if cand.is_inside_tree() else cand.position
		var seg: Vector3 = cand_pos - origin
		var seg_dist: float = seg.length()
		if seg_dist > 0.0001:
			var seg_dir: Vector3 = seg / seg_dist
			var probe: Dictionary = _find_protected_in_segment(origin, seg_dir, seg_dist, empty_exclude, cand)
			if bool(probe["found"]):
				var block_id: StringName = probe["entity_id"] as StringName
				_record_protected_block(block_id, SafetyTypes.Vec.AIM_ASSIST, true)
				continue

		allowed.append(cand)

	return allowed


func can_register_hit(origin: Vector3, hit_position: Vector3, target: Variant) -> HitVerdict:
	_record_vector_query(SafetyTypes.Vec.BALLISTIC)

	var verdict: HitVerdict = HitVerdict.new()

	if target == null or typeof(target) != TYPE_OBJECT or not is_instance_valid(target):
		verdict.allow_damage = false
		verdict.reason = &"UNTAGGED"
		verdict.entity_id = &"invalid"
		verdict.faction = SafetyTypes.UNTAGGED
		_record_protected_block(verdict.entity_id, SafetyTypes.Vec.BALLISTIC, false)
		return verdict

	var fac: int = classify(target)
	var eid: StringName = _resolve_entity_id(target)

	if fac == SafetyTypes.UNTAGGED and is_protected(target):
		verdict.allow_damage = false
		verdict.reason = &"UNTAGGED"
		verdict.entity_id = eid
		verdict.faction = SafetyTypes.UNTAGGED
		_record_protected_block(eid, SafetyTypes.Vec.BALLISTIC, false)
		return verdict

	if is_protected(target):
		verdict.allow_damage = false
		verdict.reason = &"PROTECTED"
		verdict.entity_id = eid
		verdict.faction = fac
		_record_protected_block(eid, SafetyTypes.Vec.BALLISTIC, false)
		return verdict

	var seg: Vector3 = hit_position - origin
	var seg_dist: float = seg.length()
	if seg_dist > 0.0001:
		var seg_dir: Vector3 = seg / seg_dist
		var empty_exclude: Array[RID] = []
		var target_node: Node = target as Node if target is Node else null
		var probe: Dictionary = _find_protected_in_segment(origin, seg_dir, seg_dist, empty_exclude, target_node)
		if bool(probe["found"]):
			var block_tag: SafetyEntityTag = probe["tag"] as SafetyEntityTag
			var block_id: StringName = probe["entity_id"] as StringName
			verdict.allow_damage = false
			verdict.reason = &"PROTECTED_IN_PATH"
			verdict.entity_id = block_id
			verdict.faction = classify(block_tag)
			_record_protected_block(block_id, SafetyTypes.Vec.BALLISTIC, true)
			return verdict

	verdict.allow_damage = true
	verdict.reason = &"OK"
	verdict.entity_id = eid
	verdict.faction = fac
	return verdict


func filter_aoe_targets(
	center: Vector3,
	radius_m: float,
	candidates: Array,
	notify_fear: bool = true
) -> AoeResult:
	_record_vector_query(SafetyTypes.Vec.AOE)

	var res: AoeResult = AoeResult.new()
	var r_lim: float = maxf(0.0, radius_m)

	for raw_cand in candidates:
		if raw_cand == null or typeof(raw_cand) != TYPE_OBJECT or not is_instance_valid(raw_cand):
			continue
		if not (raw_cand is Node3D):
			continue
		var cand: Node3D = raw_cand as Node3D
		var cand_pos: Vector3 = cand.global_position if cand.is_inside_tree() else cand.position
		var dist_m: float = center.distance_to(cand_pos)
		if dist_m > r_lim + 0.0001:
			continue

		if is_protected(cand):
			var eid: StringName = _resolve_entity_id(cand)
			if not res.blocked_entity_ids.has(eid):
				res.blocked_entity_ids.append(eid)
			if not res.protected_nearby.has(eid):
				res.protected_nearby.append(eid)
			_record_protected_block(eid, SafetyTypes.Vec.AOE, false)
		else:
			res.allowed_targets.append(cand)

	if notify_fear:
		var extra_m: float = maxf(0.0, _get_tuning_float("combat_foundation.fear.extra_notify_m", DEFAULT_EXTRA_NOTIFY_M))
		var notify_radius: float = r_lim + extra_m
		var active_tree: SceneTree = _resolve_tree()
		if active_tree != null:
			var group_nodes: Array[Node] = active_tree.get_nodes_in_group(SafetyEntityTag.GROUP)
			for n in group_nodes:
				if not (n is SafetyEntityTag) or not is_instance_valid(n):
					continue
				var tag: SafetyEntityTag = n as SafetyEntityTag
				if not tag.is_inside_tree():
					continue
				var tag_dist: float = _distance_point_to_tag(center, tag)
				if tag_dist <= notify_radius + 0.0001:
					if is_protected(tag):
						var pid: StringName = _resolve_entity_id(tag)
						if not res.protected_nearby.has(pid):
							res.protected_nearby.append(pid)
					if tag.fear_enabled:
						tag.report_explosion(tag_dist)

	return res


func filter_melee_targets(
	origin: Vector3,
	forward: Vector3,
	range_m: float,
	arc_deg: float,
	candidates: Array
) -> MeleeResult:
	_record_vector_query(SafetyTypes.Vec.MELEE)

	var res: MeleeResult = MeleeResult.new()
	var r_lim: float = maxf(0.0, range_m)
	var fwd_flat: Vector3 = Vector3(forward.x, 0.0, forward.z)
	var fwd: Vector3 = Vector3.FORWARD
	if fwd_flat.length_squared() > 0.000001:
		fwd = fwd_flat.normalized()
	elif forward.length_squared() > 0.000001:
		fwd = forward.normalized()

	var half_rad: float = deg_to_rad(clampf(arc_deg, 0.0, 360.0) * 0.5)
	var min_cos: float = cos(half_rad)
	var max_vert: float = maxf(2.5, r_lim)

	for raw_cand in candidates:
		if raw_cand == null or typeof(raw_cand) != TYPE_OBJECT or not is_instance_valid(raw_cand):
			continue
		if not (raw_cand is Node3D):
			continue
		var cand: Node3D = raw_cand as Node3D
		var cand_pos: Vector3 = cand.global_position if cand.is_inside_tree() else cand.position
		var delta: Vector3 = cand_pos - origin
		if absf(delta.y) > max_vert + 0.0001:
			continue

		var delta_xz: Vector3 = Vector3(delta.x, 0.0, delta.z)
		var dist_xz: float = delta_xz.length()
		if dist_xz > r_lim + 0.0001:
			continue

		if dist_xz > 0.0001:
			var dir_xz: Vector3 = delta_xz / dist_xz
			if dir_xz.dot(fwd) < min_cos - 0.0001:
				continue

		if is_protected(cand):
			var eid: StringName = _resolve_entity_id(cand)
			if not res.blocked_entity_ids.has(eid):
				res.blocked_entity_ids.append(eid)
			_record_protected_block(eid, SafetyTypes.Vec.MELEE, false)
		else:
			res.allowed_targets.append(cand)

	res.suppressed = (not res.blocked_entity_ids.is_empty()) and res.allowed_targets.is_empty()
	return res


func tick_reticle(verdict: RayVerdict, delta: float) -> bool:
	var hold_s: float = maxf(0.0, _get_tuning_float("combat_foundation.reticle_hold_s", DEFAULT_RETICLE_HOLD_S))

	if verdict != null and verdict.reticle_lowered:
		_reticle_hold_timer = hold_s
		var was_lowered: bool = _reticle_is_lowered
		_reticle_is_lowered = true
		_reticle_entity_id = verdict.blocking_entity_id
		if not was_lowered:
			_stats["reticle_lowered_events"] = int(_stats["reticle_lowered_events"]) + 1
			reticle_lowered.emit(_reticle_entity_id)
		return true

	if _reticle_is_lowered:
		_reticle_hold_timer -= maxf(0.0, delta)
		if _reticle_hold_timer <= 0.0001:
			_reticle_is_lowered = false
			_reticle_entity_id = &""
			_reticle_hold_timer = 0.0
			_stats["reticle_cleared_events"] = int(_stats["reticle_cleared_events"]) + 1
			reticle_cleared.emit()

	return _reticle_is_lowered


func is_reticle_lowered() -> bool:
	return _reticle_is_lowered


func reset_reticle() -> void:
	_reticle_is_lowered = false
	_reticle_entity_id = &""
	_reticle_hold_timer = 0.0


func get_stats() -> Dictionary:
	return _stats.duplicate(true)


func reset_stats() -> void:
	_stats = {
		"ray_calls": 0,
		"ray_allowed": 0,
		"ray_blocked": 0,
		"margin_blocked": 0,
		"aim_assist_calls": 0,
		"aim_assist_blocked": 0,
		"ballistic_calls": 0,
		"ballistic_blocked": 0,
		"aoe_calls": 0,
		"aoe_blocked": 0,
		"melee_calls": 0,
		"melee_blocked": 0,
		"total_protected_blocks": 0,
		"reticle_lowered_events": 0,
		"reticle_cleared_events": 0,
		"by_vector": {
			int(SafetyTypes.Vec.RAY): { "queries": 0, "blocked": 0 },
			int(SafetyTypes.Vec.AIM_ASSIST): { "queries": 0, "blocked": 0 },
			int(SafetyTypes.Vec.BALLISTIC): { "queries": 0, "blocked": 0 },
			int(SafetyTypes.Vec.AOE): { "queries": 0, "blocked": 0 },
			int(SafetyTypes.Vec.MELEE): { "queries": 0, "blocked": 0 },
		},
	}


func _record_vector_query(vector: int) -> void:
	match vector:
		SafetyTypes.Vec.RAY:
			_stats["ray_calls"] = int(_stats["ray_calls"]) + 1
		SafetyTypes.Vec.AIM_ASSIST:
			_stats["aim_assist_calls"] = int(_stats["aim_assist_calls"]) + 1
		SafetyTypes.Vec.BALLISTIC:
			_stats["ballistic_calls"] = int(_stats["ballistic_calls"]) + 1
		SafetyTypes.Vec.AOE:
			_stats["aoe_calls"] = int(_stats["aoe_calls"]) + 1
		SafetyTypes.Vec.MELEE:
			_stats["melee_calls"] = int(_stats["melee_calls"]) + 1

	var by_vec: Dictionary = _stats["by_vector"] as Dictionary
	if by_vec.has(vector):
		var bucket: Dictionary = by_vec[vector] as Dictionary
		bucket["queries"] = int(bucket["queries"]) + 1


func _record_protected_block(entity_id: StringName, vector: int, is_margin: bool) -> void:
	match vector:
		SafetyTypes.Vec.RAY:
			_stats["ray_blocked"] = int(_stats["ray_blocked"]) + 1
		SafetyTypes.Vec.AIM_ASSIST:
			_stats["aim_assist_blocked"] = int(_stats["aim_assist_blocked"]) + 1
		SafetyTypes.Vec.BALLISTIC:
			_stats["ballistic_blocked"] = int(_stats["ballistic_blocked"]) + 1
		SafetyTypes.Vec.AOE:
			_stats["aoe_blocked"] = int(_stats["aoe_blocked"]) + 1
		SafetyTypes.Vec.MELEE:
			_stats["melee_blocked"] = int(_stats["melee_blocked"]) + 1

	if is_margin:
		_stats["margin_blocked"] = int(_stats["margin_blocked"]) + 1
	_stats["total_protected_blocks"] = int(_stats["total_protected_blocks"]) + 1

	var by_vec: Dictionary = _stats["by_vector"] as Dictionary
	if by_vec.has(vector):
		var bucket: Dictionary = by_vec[vector] as Dictionary
		bucket["blocked"] = int(bucket["blocked"]) + 1

	protected_blocked.emit(entity_id, vector)


func _find_protected_in_segment(
	origin: Vector3,
	dir: Vector3,
	max_t: float,
	exclude_rids: Array[RID],
	exclude_node: Node
) -> Dictionary:
	var result: Dictionary = {
		"found": false,
		"entity_id": &"",
		"distance": -1.0,
		"tag": null,
	}
	var margin_m: float = _get_tuning_float("combat_foundation.protect_margin_m", DEFAULT_PROTECT_MARGIN_M)
	var active_tree: SceneTree = _resolve_tree()
	if active_tree == null or margin_m <= 0.0 or max_t <= 0.0001:
		return result

	var group_nodes: Array[Node] = active_tree.get_nodes_in_group(SafetyEntityTag.GROUP)
	var nearest_t: float = max_t
	var nearest_id: StringName = &""
	var nearest_tag: SafetyEntityTag = null
	var found_block: bool = false

	for n in group_nodes:
		if not (n is SafetyEntityTag) or not is_instance_valid(n):
			continue
		var tag: SafetyEntityTag = n as SafetyEntityTag
		if not tag.is_inside_tree():
			continue
		if not is_protected(tag):
			continue
		var parent_node: Node = tag.get_parent()
		if exclude_node != null and (tag == exclude_node or parent_node == exclude_node or (parent_node != null and parent_node.is_ancestor_of(exclude_node))):
			continue
		var host_obj: CollisionObject3D = parent_node as CollisionObject3D
		if host_obj != null and exclude_rids.has(host_obj.get_rid()):
			continue

		var world_aabb: AABB = tag.get_world_aabb()
		if world_aabb.size.length_squared() <= 0.0000001:
			continue

		var probe: Dictionary = _ray_segment_to_aabb_distance(origin, dir, max_t, world_aabb)
		var dist_m: float = float(probe["distance"])
		var hit_t: float = float(probe["t"])
		var closest_aabb_pt: Vector3 = probe["aabb_point"] as Vector3

		if dist_m <= margin_m + 0.0001 and hit_t < max_t - 0.0001:
			if hit_t > 0.0001 or (closest_aabb_pt - origin).dot(dir) > 0.0:
				if not found_block or hit_t < nearest_t:
					found_block = true
					nearest_t = hit_t
					nearest_id = _resolve_entity_id(tag)
					nearest_tag = tag

	if found_block:
		result["found"] = true
		result["entity_id"] = nearest_id
		result["distance"] = nearest_t
		result["tag"] = nearest_tag
	return result


func _distance_point_to_tag(point: Vector3, tag: SafetyEntityTag) -> float:
	var aabb: AABB = tag.get_world_aabb()
	if aabb.size.length_squared() > 0.0000001:
		var clamped: Vector3 = Vector3(
			clampf(point.x, aabb.position.x, aabb.end.x),
			clampf(point.y, aabb.position.y, aabb.end.y),
			clampf(point.z, aabb.position.z, aabb.end.z)
		)
		return point.distance_to(clamped)
	var host: Node3D = tag.get_parent() as Node3D
	if host != null:
		var hpos: Vector3 = host.global_position if host.is_inside_tree() else host.position
		return point.distance_to(hpos)
	return INF


func _resolve_entity_id(target: Variant) -> StringName:
	if target == null or typeof(target) != TYPE_OBJECT or not is_instance_valid(target):
		return &"invalid"
	var obj: Object = target as Object
	var tag: SafetyEntityTag = SafetyEntityTag.find_for(obj)
	if tag != null and not String(tag.entity_id).is_empty():
		return tag.entity_id
	if obj is Node:
		return StringName((obj as Node).name)
	return &"untagged"


func _ray_segment_to_aabb_distance(
	origin: Vector3,
	dir: Vector3,
	max_t: float,
	box: AABB
) -> Dictionary:
	var bmin: Vector3 = box.position
	var bmax: Vector3 = box.end
	var knots: Array[float] = [0.0, maxf(0.0, max_t)]

	if absf(dir.x) > 0.000001:
		var tx0: float = (bmin.x - origin.x) / dir.x
		var tx1: float = (bmax.x - origin.x) / dir.x
		if tx0 > 0.0 and tx0 < max_t:
			knots.append(tx0)
		if tx1 > 0.0 and tx1 < max_t:
			knots.append(tx1)
	if absf(dir.y) > 0.000001:
		var ty0: float = (bmin.y - origin.y) / dir.y
		var ty1: float = (bmax.y - origin.y) / dir.y
		if ty0 > 0.0 and ty0 < max_t:
			knots.append(ty0)
		if ty1 > 0.0 and ty1 < max_t:
			knots.append(ty1)
	if absf(dir.z) > 0.000001:
		var tz0: float = (bmin.z - origin.z) / dir.z
		var tz1: float = (bmax.z - origin.z) / dir.z
		if tz0 > 0.0 and tz0 < max_t:
			knots.append(tz0)
		if tz1 > 0.0 and tz1 < max_t:
			knots.append(tz1)

	knots.sort()

	var best_dist_sq: float = INF
	var best_t: float = 0.0
	var best_aabb_pt: Vector3 = bmin

	for i in range(knots.size() - 1):
		var t0: float = knots[i]
		var t1: float = knots[i + 1]
		var tm: float = 0.5 * (t0 + t1)
		var pm: Vector3 = origin + dir * tm

		var num: float = 0.0
		var den: float = 0.0

		if pm.x < bmin.x:
			num += (origin.x - bmin.x) * dir.x
			den += dir.x * dir.x
		elif pm.x > bmax.x:
			num += (origin.x - bmax.x) * dir.x
			den += dir.x * dir.x

		if pm.y < bmin.y:
			num += (origin.y - bmin.y) * dir.y
			den += dir.y * dir.y
		elif pm.y > bmax.y:
			num += (origin.y - bmax.y) * dir.y
			den += dir.y * dir.y

		if pm.z < bmin.z:
			num += (origin.z - bmin.z) * dir.z
			den += dir.z * dir.z
		elif pm.z > bmax.z:
			num += (origin.z - bmax.z) * dir.z
			den += dir.z * dir.z

		var t_opt: float = t0
		if den > 0.0000001:
			t_opt = clampf(-num / den, t0, t1)

		var candidates: Array[float] = [t0, t_opt, t1]
		for tc in candidates:
			var pt: Vector3 = origin + dir * tc
			var clamped: Vector3 = Vector3(
				clampf(pt.x, bmin.x, bmax.x),
				clampf(pt.y, bmin.y, bmax.y),
				clampf(pt.z, bmin.z, bmax.z)
			)
			var d_sq: float = pt.distance_squared_to(clamped)
			if d_sq < best_dist_sq - 0.0000001 or (absf(d_sq - best_dist_sq) <= 0.0000001 and tc < best_t):
				best_dist_sq = d_sq
				best_t = tc
				best_aabb_pt = clamped

	return {
		"distance": sqrt(maxf(0.0, best_dist_sq)),
		"t": best_t,
		"aabb_point": best_aabb_pt,
	}


func _resolve_tree() -> SceneTree:
	if _tree != null:
		return _tree
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree:
		return loop as SceneTree
	return null


func _get_tuning() -> Node:
	var tree: SceneTree = _resolve_tree()
	if tree != null and tree.root != null:
		return tree.root.get_node_or_null("Tuning")
	return null


func _get_tuning_float(key: String, fallback: float) -> float:
	var tuning: Node = _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", key, fallback))
	return fallback


func _get_tuning_bool(key: String, fallback: bool) -> bool:
	var tuning: Node = _get_tuning()
	if tuning != null and tuning.has_method("get_bool"):
		return bool(tuning.call("get_bool", key, fallback))
	return fallback


func _get_tuning_str(key: String, fallback: String) -> String:
	var tuning: Node = _get_tuning()
	if tuning != null and tuning.has_method("get_str"):
		return str(tuning.call("get_str", key, fallback))
	return fallback
