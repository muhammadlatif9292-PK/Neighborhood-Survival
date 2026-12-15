class_name CombatHitCheck
extends RefCounted

const EPSILON: float = 0.0001


class Entry extends RefCounted:
	var entity_id: StringName = &""
	var faction: int = SafetyTypes.UNTAGGED
	var stage: StringName = &"FILTER"
	var applied: float = 0.0
	var rejected: bool = false
	var killed: bool = false
	var hp_after: float = 0.0
	var reason: StringName = &""
	var distance: float = 0.0


class Outcome extends RefCounted:
	var vec: int = SafetyTypes.Vec.RAY
	var accepted: bool = false
	var reason: StringName = &"NO_TARGET"
	var entries: Array[Entry] = []
	var excluded: Array[StringName] = []
	var fear_notified: Array[StringName] = []


var _filter: Variant = null
# -1 = read CombatTuning.b("neutral_strike_allowed"), 0 = force false, 1 = force true (tests).
var neutral_strike_override: int = -1


static func _is_valid_obj(v: Variant) -> bool:
	return typeof(v) == TYPE_OBJECT and is_instance_valid(v)


static func _is_valid_node3d(v: Variant) -> bool:
	return _is_valid_obj(v) and v is Node3D


static func _safe_dir(v: Vector3) -> Vector3:
	if v.length_squared() <= 0.000001:
		return Vector3.FORWARD
	return v.normalized()


func setup(filter: Variant) -> void:
	_filter = filter if _is_valid_obj(filter) else null


func execute(
	req: CombatStrikeRequest,
	space: PhysicsDirectSpaceState3D,
	candidates: Array,
	exclude: Array[RID] = []
) -> Outcome:
	var out := Outcome.new()
	if req == null:
		out.accepted = false
		out.reason = &"NO_TARGET"
		return out

	out.vec = req.vec
	if (
		req.vec != SafetyTypes.Vec.RAY
		and req.vec != SafetyTypes.Vec.MELEE
		and req.vec != SafetyTypes.Vec.AOE
	):
		out.accepted = false
		out.reason = &"UNSUPPORTED_VECTOR"
		return out

	if not _is_valid_obj(_filter):
		out.accepted = false
		out.reason = &"NO_FILTER"
		return out

	var clean_candidates: Array[Node3D] = _sanitize_candidates(candidates)

	match req.vec:
		SafetyTypes.Vec.RAY:
			_execute_ray(req, space, clean_candidates, exclude, out)
		SafetyTypes.Vec.MELEE:
			_execute_melee(req, clean_candidates, out)
		SafetyTypes.Vec.AOE:
			_execute_aoe(req, clean_candidates, out)

	_sort_entries(out.entries)
	return out


func _execute_ray(
	req: CombatStrikeRequest,
	space: PhysicsDirectSpaceState3D,
	clean_candidates: Array[Node3D],
	exclude: Array[RID],
	out: Outcome
) -> void:
	var dir: Vector3 = _safe_dir(req.direction)
	var ray_max_m: float = CombatTuning.f("test_strike.ray_max_m")
	var cand: Node3D = null
	var hit_pos: Vector3 = Vector3.ZERO

	if space != null:
		var verdict: Variant = _filter.evaluate_ray_target(
			space,
			req.origin,
			dir,
			ray_max_m,
			0xFFFFFFFF,
			exclude
		)
		if _is_valid_obj(verdict):
			var allow_fire: bool = bool(verdict.get("allow_fire"))
			if not allow_fire:
				var blk: Variant = verdict.get("blocking_entity_id")
				if (typeof(blk) == TYPE_STRING_NAME or typeof(blk) == TYPE_STRING) and not String(blk).is_empty():
					_append_unique_id(out.excluded, StringName(blk))
				out.accepted = false
				out.reason = &"SUPPRESSED"
				return
			var hit_col: Variant = verdict.get("hit_collider")
			if _is_valid_node3d(hit_col):
				cand = hit_col as Node3D
				var hp_v: Variant = verdict.get("hit_position")
				hit_pos = hp_v if typeof(hp_v) == TYPE_VECTOR3 else cand.global_position

	if cand == null and req.use_assist:
		var raw_aim: Variant = _filter.filter_aim_candidates(req.origin, clean_candidates)
		var aim_allowed: Array[Node3D] = _extract_nodes(raw_aim)
		for orig_c in clean_candidates:
			if not aim_allowed.has(orig_c):
				var dropped_id: StringName = _resolve_entity_id(orig_c)
				if not String(dropped_id).is_empty():
					_append_unique_id(out.excluded, dropped_id)
		var assist_cone_deg: float = CombatTuning.f("test_strike.assist_cone_deg")
		var best_cand: Node3D = null
		var best_dist: float = INF
		var best_id: String = ""
		for c in aim_allowed:
			if not _is_valid_node3d(c):
				continue
			var to_c: Vector3 = c.global_position - req.origin
			var dist: float = to_c.length()
			if dist > ray_max_m + EPSILON:
				continue
			var angle_deg: float = 0.0
			if dist > EPSILON:
				angle_deg = rad_to_deg(dir.angle_to(to_c / dist))
			if angle_deg > assist_cone_deg + EPSILON:
				continue
			var cid: String = String(_resolve_entity_id(c))
			if (
				best_cand == null
				or dist < best_dist - EPSILON
				or (absf(dist - best_dist) <= EPSILON and cid < best_id)
			):
				best_cand = c
				best_dist = dist
				best_id = cid
		if best_cand != null:
			cand = best_cand
			hit_pos = best_cand.global_position

	if cand == null:
		out.accepted = false
		out.reason = &"NO_TARGET"
		return

	var hit_dist: float = req.origin.distance_to(hit_pos)
	var hv: Variant = _filter.can_register_hit(req.origin, hit_pos, cand)
	var hv_allowed: bool = _is_valid_obj(hv) and (hv.get("allow_damage") == true)
	if not hv_allowed:
		var e := Entry.new()
		var hv_id: StringName = _resolve_entity_id(cand)
		var hv_reason: StringName = &"HIT_REJECTED"
		if _is_valid_obj(hv):
			var raw_id: Variant = hv.get("entity_id")
			if (typeof(raw_id) == TYPE_STRING_NAME or typeof(raw_id) == TYPE_STRING) and not String(raw_id).is_empty():
				hv_id = StringName(raw_id)
			hv_reason = _read_reason_from_obj(hv, &"HIT_REJECTED")
		e.entity_id = hv_id
		e.faction = _classify_target(cand)
		e.stage = &"HIT_VERDICT"
		e.applied = 0.0
		e.rejected = true
		e.killed = false
		e.hp_after = _read_hp_safe(cand)
		e.reason = hv_reason
		e.distance = hit_dist
		out.entries.append(e)
		if not String(hv_id).is_empty():
			_append_unique_id(out.excluded, hv_id)
		out.accepted = false
		out.reason = hv_reason
		return

	var entry: Entry = _apply_to_candidate(
		cand,
		hit_pos,
		hit_dist,
		dir,
		DamagePacket.SourceKind.RANGED,
		out
	)
	out.entries.append(entry)
	if entry.rejected:
		out.accepted = false
		out.reason = entry.reason
	else:
		out.accepted = true
		out.reason = &"OK"


func _execute_melee(
	req: CombatStrikeRequest,
	clean_candidates: Array[Node3D],
	out: Outcome
) -> void:
	var dir: Vector3 = _safe_dir(req.direction)
	var melee_range_m: float = CombatTuning.f("test_strike.melee_range_m")
	var melee_arc_deg: float = CombatTuning.f("test_strike.melee_arc_deg")
	var m_res: Variant = _filter.filter_melee_targets(
		req.origin,
		dir,
		melee_range_m,
		melee_arc_deg,
		clean_candidates
	)
	if not _is_valid_obj(m_res):
		out.accepted = false
		out.reason = &"NO_TARGET"
		return

	_extract_string_names(m_res.get("blocked_entity_ids"), out.excluded)
	var allowed: Array[Node3D] = _extract_nodes(m_res.get("allowed_targets"))
	var suppressed: bool = bool(m_res.get("suppressed"))
	if suppressed and allowed.is_empty():
		out.accepted = false
		out.reason = &"SUPPRESSED"
		return
	if allowed.is_empty():
		out.accepted = false
		out.reason = &"NO_TARGET"
		return

	var ordered: Array[Dictionary] = _sort_candidates_by_dist_id(allowed, req.origin)
	var any_applied: bool = false
	for item in ordered:
		var cand: Node3D = item["node"] as Node3D
		if not _is_valid_node3d(cand):
			continue
		var dist: float = float(item["dist"])
		var entry: Entry = _apply_to_candidate(
			cand,
			cand.global_position,
			dist,
			dir,
			DamagePacket.SourceKind.MELEE,
			out
		)
		out.entries.append(entry)
		if not entry.rejected:
			any_applied = true

	_finalize_multi_outcome(out, any_applied)


func _execute_aoe(
	req: CombatStrikeRequest,
	clean_candidates: Array[Node3D],
	out: Outcome
) -> void:
	var aoe_radius_m: float = CombatTuning.f("test_strike.aoe_radius_m")
	var a_res: Variant = _filter.filter_aoe_targets(
		req.center,
		aoe_radius_m,
		clean_candidates,
		true
	)
	if not _is_valid_obj(a_res):
		out.accepted = false
		out.reason = &"NO_TARGET"
		return

	_extract_string_names(a_res.get("blocked_entity_ids"), out.excluded)
	_extract_string_names(a_res.get("protected_nearby"), out.fear_notified)
	var allowed: Array[Node3D] = _extract_nodes(a_res.get("allowed_targets"))
	var suppressed_v: Variant = a_res.get("suppressed")
	if typeof(suppressed_v) == TYPE_BOOL and bool(suppressed_v) and allowed.is_empty():
		out.accepted = false
		out.reason = &"SUPPRESSED"
		return
	if allowed.is_empty():
		out.accepted = false
		out.reason = &"NO_TARGET"
		return

	var ordered: Array[Dictionary] = _sort_candidates_by_dist_id(allowed, req.center)
	var any_applied: bool = false
	for item in ordered:
		var cand: Node3D = item["node"] as Node3D
		if not _is_valid_node3d(cand):
			continue
		var dist: float = float(item["dist"])
		var dir: Vector3 = _safe_dir(cand.global_position - req.center)
		var entry: Entry = _apply_to_candidate(
			cand,
			cand.global_position,
			dist,
			dir,
			DamagePacket.SourceKind.AOE,
			out
		)
		out.entries.append(entry)
		if not entry.rejected:
			any_applied = true

	_finalize_multi_outcome(out, any_applied)


func _apply_to_candidate(
	cand: Node3D,
	hit_pos: Vector3,
	dist: float,
	impulse_dir: Vector3,
	source_kind: int,
	out: Outcome
) -> Entry:
	var e := Entry.new()
	e.entity_id = _resolve_entity_id(cand)
	e.faction = _classify_target(cand)
	e.distance = dist

	# Layered NEUTRAL gate before touching CombatTarget.
	if e.faction == SafetyTypes.Faction.NEUTRAL and not _is_neutral_strike_allowed():
		e.stage = &"FILTER"
		e.applied = 0.0
		e.rejected = true
		e.killed = false
		e.hp_after = _read_hp_safe(cand)
		e.reason = &"NEUTRAL_BLOCKED"
		if not String(e.entity_id).is_empty():
			_append_unique_id(out.excluded, e.entity_id)
		return e

	var ct: CombatTarget = _find_combat_target(cand)
	if ct == null:
		e.stage = &"APPLY"
		e.applied = 0.0
		e.rejected = true
		e.killed = false
		e.hp_after = 0.0
		e.reason = &"NO_COMBAT_TARGET"
		return e

	var hp_before: float = ct.hp
	var pkt := DamagePacket.new()
	pkt.amount = CombatTuning.f("test_strike.amount")
	pkt.stagger_s = CombatTuning.f("test_strike.stagger_s")
	pkt.impulse = _safe_dir(impulse_dir) * CombatTuning.f("test_strike.impulse")
	pkt.source_kind = source_kind
	if _has_property(pkt, &"hit_point"):
		pkt.set("hit_point", hit_pos)

	var res: DamageResult = ct.apply_damage(pkt, _filter)
	var parsed: Dictionary = _parse_damage_result(res, ct, hp_before)
	e.stage = &"APPLY"
	e.applied = float(parsed["applied"])
	e.rejected = bool(parsed["rejected"])
	e.killed = bool(parsed["killed"])
	e.hp_after = float(parsed["hp_after"])
	e.reason = parsed["reason"]
	return e


func _finalize_multi_outcome(out: Outcome, any_applied: bool) -> void:
	if any_applied:
		out.accepted = true
		out.reason = &"OK"
		return
	out.accepted = false
	if out.entries.is_empty():
		out.reason = &"NO_TARGET"
		return
	out.reason = out.entries[0].reason


func _is_neutral_strike_allowed() -> bool:
	if neutral_strike_override == 0:
		return false
	if neutral_strike_override == 1:
		return true
	return CombatTuning.b("neutral_strike_allowed")


func _sanitize_candidates(raw: Array) -> Array[Node3D]:
	var clean: Array[Node3D] = []
	for item in raw:
		if _is_valid_node3d(item):
			clean.append(item as Node3D)
	return clean


func _extract_nodes(raw: Variant) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if typeof(raw) == TYPE_ARRAY:
		for item in raw:
			if _is_valid_node3d(item):
				out.append(item as Node3D)
		return out
	if _is_valid_obj(raw):
		for prop in ["allowed_targets", "candidates", "targets"]:
			var arr: Variant = raw.get(prop)
			if typeof(arr) == TYPE_ARRAY:
				for item in arr:
					if _is_valid_node3d(item):
						out.append(item as Node3D)
				return out
	return out


func _extract_string_names(raw: Variant, dest: Array[StringName]) -> void:
	if typeof(raw) != TYPE_ARRAY:
		return
	for item in raw:
		if typeof(item) == TYPE_STRING_NAME or typeof(item) == TYPE_STRING:
			var sn := StringName(item)
			if not String(sn).is_empty():
				_append_unique_id(dest, sn)
		elif _is_valid_obj(item):
			var resolved: StringName = _resolve_entity_id(item)
			if not String(resolved).is_empty():
				_append_unique_id(dest, resolved)


func _append_unique_id(arr: Array[StringName], id: StringName) -> void:
	if not arr.has(id):
		arr.append(id)


func _sort_candidates_by_dist_id(nodes: Array[Node3D], ref_pos: Vector3) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for n in nodes:
		if not _is_valid_node3d(n):
			continue
		items.append({
			"node": n,
			"dist": ref_pos.distance_to(n.global_position),
			"id": String(_resolve_entity_id(n)),
		})
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da: float = float(a["dist"])
		var db: float = float(b["dist"])
		if absf(da - db) > EPSILON:
			return da < db
		return String(a["id"]) < String(b["id"])
	)
	return items


func _sort_entries(entries: Array[Entry]) -> void:
	entries.sort_custom(func(a: Entry, b: Entry) -> bool:
		if absf(a.distance - b.distance) > EPSILON:
			return a.distance < b.distance
		return String(a.entity_id) < String(b.entity_id)
	)


func _classify_target(node: Variant) -> int:
	if not _is_valid_obj(node):
		return SafetyTypes.UNTAGGED
	if _is_valid_obj(_filter):
		if _filter.has_method("classify_node"):
			return int(_filter.call("classify_node", node))
		if _filter.has_method("classify"):
			return int(_filter.call("classify", node))
	if node is Node:
		var tag: Node = (node as Node).get_node_or_null("SafetyTag")
		if _is_valid_obj(tag):
			var fac: Variant = tag.get("faction")
			if typeof(fac) == TYPE_INT:
				return int(fac)
	return SafetyTypes.UNTAGGED


func _resolve_entity_id(node: Variant) -> StringName:
	if not _is_valid_obj(node) or not (node is Node):
		return &""
	var n: Node = node as Node
	var tag: Node = n.get_node_or_null("SafetyTag")
	if _is_valid_obj(tag):
		var raw: Variant = tag.get("entity_id")
		if (typeof(raw) == TYPE_STRING_NAME or typeof(raw) == TYPE_STRING) and not String(raw).is_empty():
			return StringName(raw)
	if n.has_method("get_entity_id"):
		var eid: Variant = n.call("get_entity_id")
		if (typeof(eid) == TYPE_STRING_NAME or typeof(eid) == TYPE_STRING) and not String(eid).is_empty():
			return StringName(eid)
	return StringName(n.name)


func _find_combat_target(node: Variant) -> CombatTarget:
	if not _is_valid_obj(node) or not (node is Node):
		return null
	var n: Node = node as Node
	if n is CombatTarget:
		return n as CombatTarget
	var ct: Node = n.get_node_or_null("CombatTarget")
	if _is_valid_obj(ct) and ct is CombatTarget:
		return ct as CombatTarget
	return null


func _read_hp_safe(node: Variant) -> float:
	var ct: CombatTarget = _find_combat_target(node)
	if ct != null:
		return ct.hp
	return 0.0


func _has_property(obj: Object, prop_name: StringName) -> bool:
	for p_v in obj.get_property_list():
		var p: Dictionary = p_v
		if StringName(p.get("name", "")) == prop_name:
			return true
	return false


func _enum_int_to_name(val: int, const_map: Dictionary, fallback: StringName) -> StringName:
	for k_v in const_map.keys():
		var cval: Variant = const_map[k_v]
		if typeof(cval) == TYPE_DICTIONARY:
			for ek_v in cval.keys():
				if typeof(cval[ek_v]) == TYPE_INT and int(cval[ek_v]) == val:
					return StringName(String(ek_v))
	return fallback


func _read_reason_from_obj(obj: Variant, fallback: StringName) -> StringName:
	if not _is_valid_obj(obj):
		return fallback
	var scr: Script = obj.get_script() as Script
	var const_map: Dictionary = scr.get_script_constant_map() if scr != null else {}
	for prop in ["reason", "reject_reason", "status", "outcome", "code"]:
		var rv: Variant = obj.get(prop)
		if rv == null:
			continue
		if typeof(rv) == TYPE_STRING_NAME:
			if not String(rv).is_empty():
				return rv
		elif typeof(rv) == TYPE_STRING:
			if not String(rv).is_empty():
				return StringName(rv)
		elif typeof(rv) == TYPE_INT:
			return _enum_int_to_name(int(rv), const_map, fallback)
	return fallback


func _parse_damage_result(res: Variant, ct: CombatTarget, hp_before: float) -> Dictionary:
	var hp_after_val: float = ct.hp if _is_valid_obj(ct) else 0.0
	if not _is_valid_obj(res):
		return {
			"applied": 0.0,
			"rejected": true,
			"killed": false,
			"hp_after": hp_after_val,
			"reason": &"NULL_RESULT",
		}

	var applied_dmg: float = 0.0
	for prop in ["applied", "applied_damage", "damage_applied", "amount_applied"]:
		var v: Variant = res.get(prop)
		if typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT:
			applied_dmg = float(v)
			break

	var is_rejected: bool = true
	var has_flag: bool = false
	var v_rej: Variant = res.get("rejected")
	if typeof(v_rej) == TYPE_BOOL:
		is_rejected = bool(v_rej)
		has_flag = true
	else:
		var v_acc: Variant = res.get("accepted")
		if typeof(v_acc) == TYPE_BOOL:
			is_rejected = not bool(v_acc)
			has_flag = true
		else:
			var v_ok: Variant = res.get("ok")
			if typeof(v_ok) == TYPE_BOOL:
				is_rejected = not bool(v_ok)
				has_flag = true
			else:
				var v_app_b: Variant = res.get("applied")
				if typeof(v_app_b) == TYPE_BOOL:
					is_rejected = not bool(v_app_b)
					has_flag = true

	if not has_flag:
		is_rejected = (applied_dmg <= 0.0)

	var v_hp: Variant = res.get("hp_after")
	if typeof(v_hp) == TYPE_FLOAT or typeof(v_hp) == TYPE_INT:
		hp_after_val = float(v_hp)

	if not is_rejected and applied_dmg <= 0.0:
		applied_dmg = maxf(0.0, hp_before - hp_after_val)

	var is_killed: bool = false
	var v_kill: Variant = res.get("killed")
	if typeof(v_kill) == TYPE_BOOL:
		is_killed = bool(v_kill)
	else:
		var v_died: Variant = res.get("died")
		if typeof(v_died) == TYPE_BOOL:
			is_killed = bool(v_died)
		else:
			is_killed = (not is_rejected and hp_before > 0.0 and hp_after_val <= 0.0)

	var reason_sn: StringName = _read_reason_from_obj(res, &"OK" if not is_rejected else &"REJECTED")
	return {
		"applied": applied_dmg,
		"rejected": is_rejected,
		"killed": is_killed,
		"hp_after": hp_after_val,
		"reason": reason_sn,
	}
