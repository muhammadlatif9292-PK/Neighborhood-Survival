# Gemini Batch D2 Response

## 1. Game/scripts/combat/combat_strike_request.gd

`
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

`

## 2. Game/scripts/combat/combat_hit_check.gd

`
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
	var hv_allowed: bool = _is_valid_obj(hv) and bool(hv.get("allowed"))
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

`

## 3. Game/scripts/combat/fight_eligibility_adapter.gd

`
class_name FightEligibilityAdapter
extends RefCounted


static func build(
	player: Variant,
	mode_name: StringName = &"ESCAPE",
	arena_parent_ok: bool = true,
	eligibility_override: int = -1
) -> FightEligibility:
	var open: bool = CombatTuning.b("test_state.eligibility_open")
	if eligibility_override == 0:
		open = false
	elif eligibility_override == 1:
		open = true

	var pursuit_gap_m: float = CombatTuning.f("test_state.pursuit_gap_m")
	var arena_available: bool = CombatTuning.b("test_state.arena_available") and arena_parent_ok
	var vaulting: bool = false
	var staggered: bool = false

	if typeof(player) == TYPE_OBJECT and is_instance_valid(player):
		if player.has_method("is_vaulting"):
			vaulting = bool(player.call("is_vaulting"))
		if player.has_method("is_staggered"):
			staggered = bool(player.call("is_staggered"))

	return FightEligibility.make(
		open,
		1 if open else 0,
		pursuit_gap_m,
		arena_available,
		vaulting,
		staggered,
		mode_name
	)

`

## 4. Additive D2 Additions to Game/tests/test_combat_loop.gd (S8.0 Paths + _run_d2_tests(), S8.1, S8.4)

## A. D2 File Paths to Add in _test_s8_0_static_scans()

`
	# Production scripts that MUST NOT call apply_damage(
	# (CombatHitCheck is the SOLE authorized caller in TASK_004 production code):
	var d2_no_apply_prod_files: Array[String] = [
		"res://scripts/combat/combat_strike_request.gd",
		"res://scripts/combat/fight_eligibility_adapter.gd",
	]
	# All D2 scripts scanned for bare Tuning. regex, direct .hp =, and STOP-02 tokens:
	var d2_all_files: Array[String] = [
		"res://scripts/combat/combat_strike_request.gd",
		"res://scripts/combat/combat_hit_check.gd",
		"res://scripts/combat/fight_eligibility_adapter.gd",
	]

`

## B. Additive D2 Test Functions to Append to Game/tests/test_combat_loop.gd

`
# ---------------------------------------------------------------------------
# Batch D2 Runner & Helpers (S8.1 + S8.4)
# ---------------------------------------------------------------------------

class MockPlayerForGate extends Node3D:
	var vaulting: bool = false
	var staggered: bool = false

	func is_vaulting() -> bool:
		return vaulting

	func is_staggered() -> bool:
		return staggered


func _run_d2_tests() -> void:
	# S8.0 D2 sole-caller verification for CombatHitCheck.
	_test_s8_0_d2_sole_apply_damage_caller()

	# S8.1: 5-vector safety invariants, unsupported vec, NO_FILTER, positive controls, FightGate adapter.
	await _test_s8_1_five_vectors_reject_non_hostiles()
	_test_s8_1_unsupported_vectors_before_filter()
	await _test_s8_1_no_filter_rejected_before_query()
	await _test_s8_1_positive_controls_hostile_and_neutral()
	_test_s8_1_fight_eligibility_adapter_and_gate_unmodified()

	# S8.4: 4x25 HP kill cadence, impulse/stagger values, rejected immutability, determinism, freed candidate.
	await _test_s8_4_hostile_four_hit_cadence_and_impulse()
	await _test_s8_4_rejected_hit_leaves_state_untouched()
	await _test_s8_4_identical_entry_transcript_across_2_runs()
	await _test_s8_4_freed_candidate_in_array_safe()


func _sync_physics() -> void:
	await physics_frame
	await physics_frame


func _get_space() -> PhysicsDirectSpaceState3D:
	var w3d: World3D = root.get_world_3d()
	return w3d.direct_space_state if w3d != null else null


func _test_s8_0_d2_sole_apply_damage_caller() -> void:
	var apply_tok: String = "apply_" + "damage("
	var hc_path := "res://scripts/combat/combat_hit_check.gd"
	var fa := FileAccess.open(hc_path, FileAccess.READ)
	var hc_has_call: bool = false
	if fa != null:
		hc_has_call = fa.get_as_text().find(apply_tok) != -1
		fa.close()

	var forbidden_paths: Array[String] = [
		"res://scripts/combat/combat_tuning.gd",
		"res://scripts/combat/dummy_threat_agent.gd",
		"res://scripts/combat/combat_dummy.gd",
		"res://scripts/combat/combat_strike_request.gd",
		"res://scripts/combat/fight_eligibility_adapter.gd",
	]
	var bad: Array[String] = []
	for p in forbidden_paths:
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			bad.append("unreadable:" + p)
			continue
		if f.get_as_text().find(apply_tok) != -1:
			bad.append(p)
		f.close()

	_check(
		"S8.0.11_combat_hit_check_sole_apply_damage_caller",
		hc_has_call and bad.is_empty(),
		"hc_has=%s bad=%s" % [str(hc_has_call), ", ".join(bad)]
	)


# ---------------------------------------------------------------------------
# S8.1: 5-Vector Safety Invariants & FightEligibilityAdapter
# ---------------------------------------------------------------------------

func _test_s8_1_five_vectors_reject_non_hostiles() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var flt := _make_filter(c)
	var pool := _make_pool(c, 1, 2.0)
	var hc := CombatHitCheck.new()
	hc.setup(flt)

	var non_hostile_roles: Array[Dictionary] = [
		{"role": CombatDummy.Role.PROTECTED_CAMEO, "id": &"s81_cameo"},
		{"role": CombatDummy.Role.PROTECTED_ALLY, "id": &"s81_ally"},
		{"role": CombatDummy.Role.NEUTRAL, "id": &"s81_neutral"},
		{"role": CombatDummy.Role.UNTAGGED, "id": &"s81_untagged"},
	]

	var failures: Array[String] = []
	for spec in non_hostile_roles:
		var role_i: int = int(spec["role"])
		var eid: StringName = spec["id"]

		# Spawn target directly along -Z at z = -1.5m (in range of RAY, MELEE, and AOE).
		var d := _make_dummy(c, role_i, eid, Vector3(0.0, 0.0, -1.5))
		await _sync_physics()
		var ct := d.get_combat_target()
		var hp0: float = ct.hp
		var vel0: Vector3 = d.velocity
		var active0: int = pool.get_active_count()
		var space := _get_space()

		# 1) Direct RAY
		var r_out: CombatHitCheck.Outcome = hc.execute(
			CombatStrikeRequest.ray({"origin": Vector3(0.0, 0.6, 0.0), "direction": Vector3(0.0, 0.0, -1.0)}, false),
			space,
			[d]
		)
		if r_out.accepted or absf(ct.hp - hp0) > 0.0001 or d.velocity != vel0 or pool.get_active_count() != active0:
			failures.append("ray:%s(acc=%s,r=%s,hp=%.1f)" % [String(eid), str(r_out.accepted), String(r_out.reason), ct.hp])
		if role_i == CombatDummy.Role.NEUTRAL and r_out.reason != &"NEUTRAL_BLOCKED":
			failures.append("ray_neutral_reason:%s" % String(r_out.reason))

		# 2) Assist RAY (offset target slightly in X so physical ray misses box, cone < 6 deg)
		d.global_position = Vector3(0.45, 0.0, -10.0)
		await _sync_physics()
		var ar_out: CombatHitCheck.Outcome = hc.execute(
			CombatStrikeRequest.ray({"origin": Vector3(0.0, 0.6, 0.0), "direction": Vector3(0.0, 0.0, -1.0)}, true),
			space,
			[d]
		)
		if ar_out.accepted or absf(ct.hp - hp0) > 0.0001 or d.velocity != vel0 or pool.get_active_count() != active0:
			failures.append("assist:%s(acc=%s,r=%s,hp=%.1f)" % [String(eid), str(ar_out.accepted), String(ar_out.reason), ct.hp])

		# 3) can_register_hit / ballistic check
		var hv: Variant = flt.can_register_hit(Vector3(0.0, 0.6, 0.0), d.global_position, d)
		if typeof(hv) == TYPE_OBJECT and is_instance_valid(hv) and bool(hv.get("allowed")):
			# Note: default neutral_damageable=false rejects NEUTRAL here too.
			failures.append("ballistic_hv:%s" % String(eid))

		# 4) MELEE
		d.global_position = Vector3(0.0, 0.0, -1.5)
		await _sync_physics()
		var m_out: CombatHitCheck.Outcome = hc.execute(
			CombatStrikeRequest.melee(Vector3.ZERO, Vector3(0.0, 0.0, -1.0)),
			space,
			[d]
		)
		if m_out.accepted or absf(ct.hp - hp0) > 0.0001 or d.velocity != vel0 or pool.get_active_count() != active0:
			failures.append("melee:%s(acc=%s,r=%s,hp=%.1f)" % [String(eid), str(m_out.accepted), String(m_out.reason), ct.hp])
		if role_i == CombatDummy.Role.NEUTRAL and m_out.reason != &"NEUTRAL_BLOCKED":
			failures.append("melee_neutral_reason:%s" % String(m_out.reason))

		# 5) AOE
		var a_out: CombatHitCheck.Outcome = hc.execute(
			CombatStrikeRequest.aoe(Vector3(0.0, 0.0, -1.5)),
			space,
			[d]
		)
		if a_out.accepted or absf(ct.hp - hp0) > 0.0001 or d.velocity != vel0 or pool.get_active_count() != active0:
			failures.append("aoe:%s(acc=%s,r=%s,hp=%.1f)" % [String(eid), str(a_out.accepted), String(a_out.reason), ct.hp])
		if role_i == CombatDummy.Role.NEUTRAL and a_out.reason != &"NEUTRAL_BLOCKED":
			failures.append("aoe_neutral_reason:%s" % String(a_out.reason))
		if role_i == CombatDummy.Role.PROTECTED_CAMEO and absf(ct.hp - 100.0) > 0.0001:
			failures.append("cameo_hp_mutated:%.1f" % ct.hp)

		_safe_free(d)

	# Freed instance check across all vectors including can_register_hit.
	var freed_d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"s81_freed", Vector3(0.0, 0.0, -1.5))
	c.remove_child(freed_d)
	freed_d.free()
	var space2 := _get_space()
	var f_ray := hc.execute(CombatStrikeRequest.ray({"origin": Vector3(0.0, 0.6, 0.0), "direction": Vector3(0.0, 0.0, -1.0)}, true), space2, [freed_d])
	var f_mel := hc.execute(CombatStrikeRequest.melee(Vector3.ZERO, Vector3(0.0, 0.0, -1.0)), space2, [freed_d])
	var f_aoe := hc.execute(CombatStrikeRequest.aoe(Vector3.ZERO), space2, [freed_d])
	var f_hv: Variant = flt.can_register_hit(Vector3.ZERO, Vector3(0.0, 0.0, -1.5), freed_d)
	var f_hv_ok: bool = (typeof(f_hv) == TYPE_OBJECT and is_instance_valid(f_hv) and not bool(f_hv.get("allowed")))
	if f_ray.accepted or f_mel.accepted or f_aoe.accepted or not f_hv_ok:
		failures.append("freed_instance_not_rejected")

	_check("S8.1.1_five_vectors_reject_non_hostiles_and_freed", failures.is_empty(), ", ".join(failures))
	_safe_free(flt)
	_safe_free(pool)
	_safe_free(c)


func _test_s8_1_unsupported_vectors_before_filter() -> void:
	# Unbound CombatHitCheck (filter == null) MUST still return UNSUPPORTED_VECTOR before NO_FILTER.
	var hc := CombatHitCheck.new()
	var vec_aim: int = int(SafetyTypes.Vec.get("AIM_ASSIST", 98))
	var vec_bal: int = int(SafetyTypes.Vec.get("BALLISTIC", 99))
	var bad_vecs: Array[int] = [vec_aim, vec_bal, -1]
	var failures: Array[String] = []
	for v in bad_vecs:
		var req := CombatStrikeRequest.new()
		req.vec = v
		var out: CombatHitCheck.Outcome = hc.execute(req, null, [])
		if out.accepted or out.reason != &"UNSUPPORTED_VECTOR":
			failures.append("vec_%d(acc=%s,r=%s)" % [v, str(out.accepted), String(out.reason)])

	var null_out: CombatHitCheck.Outcome = hc.execute(null, null, [])
	if null_out.accepted or null_out.reason != &"NO_TARGET":
		failures.append("null_req(r=%s)" % String(null_out.reason))

	_check("S8.1.2_unsupported_vectors_rejected_before_filter", failures.is_empty(), ", ".join(failures))


func _test_s8_1_no_filter_rejected_before_query() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"s81_nofilter", Vector3(0.0, 0.0, -1.5))
	await _sync_physics()
	var ct := d.get_combat_target()
	var hp0: float = ct.hp

	# Direct CombatTarget with null filter.
	_apply_pkt(ct, _make_packet(25.0, 0.4, Vector3.ZERO), null)
	var direct_ok: bool = absf(ct.hp - hp0) < 0.0001

	# Unbound CombatHitCheck across RAY, MELEE, AOE.
	var hc := CombatHitCheck.new()
	var space := _get_space()
	var o_ray := hc.execute(CombatStrikeRequest.ray({"origin": Vector3(0.0, 0.6, 0.0), "direction": Vector3(0.0, 0.0, -1.0)}), space, [d])
	var o_mel := hc.execute(CombatStrikeRequest.melee(Vector3.ZERO, Vector3(0.0, 0.0, -1.0)), space, [d])
	var o_aoe := hc.execute(CombatStrikeRequest.aoe(Vector3(0.0, 0.0, -1.5)), space, [d])

	var ok: bool = (
		direct_ok
		and not o_ray.accepted and o_ray.reason == &"NO_FILTER"
		and not o_mel.accepted and o_mel.reason == &"NO_FILTER"
		and not o_aoe.accepted and o_aoe.reason == &"NO_FILTER"
		and absf(ct.hp - hp0) < 0.0001
	)
	_check("S8.1.3_no_filter_rejected_before_query", ok, "direct=%s r=%s m=%s a=%s hp=%.1f" % [str(direct_ok), String(o_ray.reason), String(o_mel.reason), String(o_aoe.reason), ct.hp])
	_safe_free(c)


func _test_s8_1_positive_controls_hostile_and_neutral() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var flt := _make_filter(c)
	var hc := CombatHitCheck.new()
	hc.setup(flt)

	# Hostile positive control across RAY, assist-RAY, MELEE, AOE.
	var h := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"s81_pos_h", Vector3(0.0, 0.0, -1.5))
	await _sync_physics()
	var ct := h.get_combat_target()
	var space := _get_space()

	# 1) Direct RAY -> 75
	var o_ray := hc.execute(CombatStrikeRequest.ray({"origin": Vector3(0.0, 0.6, 0.0), "direction": Vector3(0.0, 0.0, -1.0)}, false), space, [h])
	var ok_ray: bool = o_ray.accepted and o_ray.reason == &"OK" and absf(ct.hp - 75.0) < 0.001

	# 2) Assist RAY -> 50 (offset X so direct ray misses box, inside 6 deg cone)
	h.global_position = Vector3(0.45, 0.0, -10.0)
	await _sync_physics()
	var o_ar := hc.execute(CombatStrikeRequest.ray({"origin": Vector3(0.0, 0.6, 0.0), "direction": Vector3(0.0, 0.0, -1.0)}, true), space, [h])
	var ok_ar: bool = o_ar.accepted and o_ar.reason == &"OK" and absf(ct.hp - 50.0) < 0.001

	# 3) MELEE -> 25
	h.global_position = Vector3(0.0, 0.0, -1.5)
	await _sync_physics()
	var o_mel := hc.execute(CombatStrikeRequest.melee(Vector3.ZERO, Vector3(0.0, 0.0, -1.0)), space, [h])
	var ok_mel: bool = o_mel.accepted and o_mel.reason == &"OK" and absf(ct.hp - 25.0) < 0.001

	# 4) AOE -> 0 (killed)
	var o_aoe := hc.execute(CombatStrikeRequest.aoe(Vector3(0.0, 0.0, -1.5)), space, [h])
	var ok_aoe: bool = o_aoe.accepted and o_aoe.reason == &"OK" and absf(ct.hp - 0.0) < 0.001 and not ct.is_alive()

	_check("S8.1.4_positive_control_hostile_all_vectors", ok_ray and ok_ar and ok_mel and ok_aoe, "ray=%s ar=%s mel=%s aoe=%s hp=%.1f" % [str(ok_ray), str(ok_ar), str(ok_mel), str(ok_aoe), ct.hp])
	_safe_free(h)

	# Neutral layered gate positive control:
	# (a) filter.neutral_damageable=true + default neutral_strike_allowed=false -> STILL NEUTRAL_BLOCKED
	# (b) filter.neutral_damageable=true + neutral_strike_override=1 -> ALLOWED and damaged
	var n := _make_dummy(c, CombatDummy.Role.NEUTRAL, &"s81_pos_n", Vector3(0.0, 0.0, -1.5))
	await _sync_physics()
	var n_ct := n.get_combat_target()
	flt.neutral_damageable = true
	hc.neutral_strike_override = -1
	var o_layered_blk := hc.execute(CombatStrikeRequest.melee(Vector3.ZERO, Vector3(0.0, 0.0, -1.0)), space, [n])
	var ok_layered_blk: bool = (not o_layered_blk.accepted and o_layered_blk.reason == &"NEUTRAL_BLOCKED" and absf(n_ct.hp - 100.0) < 0.001)

	hc.neutral_strike_override = 1
	var o_neutral_pos := hc.execute(CombatStrikeRequest.melee(Vector3.ZERO, Vector3(0.0, 0.0, -1.0)), space, [n])
	var ok_neutral_pos: bool = (o_neutral_pos.accepted and o_neutral_pos.reason == &"OK" and absf(n_ct.hp - 75.0) < 0.001)

	_check("S8.1.5_neutral_layered_gate_and_positive_control", ok_layered_blk and ok_neutral_pos, "blk=%s(r=%s) pos=%s(hp=%.1f)" % [str(ok_layered_blk), String(o_layered_blk.reason), str(ok_neutral_pos), n_ct.hp])

	_safe_free(flt)
	_safe_free(c)


func _test_s8_1_fight_eligibility_adapter_and_gate_unmodified() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var mock_p := MockPlayerForGate.new()
	c.add_child(mock_p)

	# open = false -> rejected by FightGate.evaluate
	var e_closed: FightEligibility = FightEligibilityAdapter.build(mock_p, &"ESCAPE", true, 0)
	var rej_closed: Array = FightGate.evaluate(e_closed)
	var ok_closed: bool = not rej_closed.is_empty()

	# open = true -> accepted (empty reasons) by FightGate.evaluate
	var e_open: FightEligibility = FightEligibilityAdapter.build(mock_p, &"ESCAPE", true, 1)
	var rej_open: Array = FightGate.evaluate(e_open)
	var ok_open: bool = rej_open.is_empty()

	# Player vaulting -> rejected even when open = true
	mock_p.vaulting = true
	var e_vault: FightEligibility = FightEligibilityAdapter.build(mock_p, &"ESCAPE", true, 1)
	var ok_vault_rej: bool = not FightGate.evaluate(e_vault).is_empty()

	# Freed player safety -> no crash, falls back to vaulting=false, staggered=false
	c.remove_child(mock_p)
	mock_p.free()
	var e_freed: FightEligibility = FightEligibilityAdapter.build(mock_p, &"ESCAPE", true, 1)
	var ok_freed: bool = FightGate.evaluate(e_freed).is_empty()

	_check(
		"S8.1.6_fight_eligibility_adapter_open_closed_and_freed",
		ok_closed and ok_open and ok_vault_rej and ok_freed,
		"closed=%s open=%s vault=%s freed=%s" % [str(ok_closed), str(ok_open), str(ok_vault_rej), str(ok_freed)]
	)

	# Verify fight_gate.gd is unmodified in git working tree (fallback to existence if git unavailable).
	var fg_res_path: String = (FightGate as Script).resource_path
	var fg_abs_path: String = ProjectSettings.globalize_path(fg_res_path)
	var fg_exists: bool = FileAccess.file_exists(fg_res_path)
	var fg_unmodified: bool = fg_exists
	if fg_exists:
		var proj_dir: String = ProjectSettings.globalize_path("res://")
		var git_out: Array = []
		var exit_code: int = OS.execute("git", ["-C", proj_dir, "status", "--porcelain", "--", fg_abs_path], git_out, true)
		if exit_code == 0:
			var joined: String = "".join(git_out).strip_edges()
			fg_unmodified = joined.is_empty()

	_check("S8.1.7_fight_gate_unmodified", fg_unmodified, "path=%s" % fg_res_path)
	_safe_free(c)


# ---------------------------------------------------------------------------
# S8.4: Damage Cadence, Immutability, Determinism & Freed Candidates
# ---------------------------------------------------------------------------

func _test_s8_4_hostile_four_hit_cadence_and_impulse() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var flt := _make_filter(c)
	var hc := CombatHitCheck.new()
	hc.setup(flt)

	var h := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"s84_hostile", Vector3(0.0, 0.0, -1.5))
	await _sync_physics()
	var ct := h.get_combat_target()
	var space := _get_space()

	var observed_staggers: Array[float] = []
	var observed_impulses: Array[Vector3] = []
	ct.stagger_requested.connect(func(s: float, imp: Vector3):
		observed_staggers.append(s)
		observed_impulses.append(imp)
	)

	var dir := Vector3(0.0, 0.0, -1.0)
	var expected_hp: Array[float] = [75.0, 50.0, 25.0, 0.0]
	var expected_killed: Array[bool] = [false, false, false, true]
	var failures: Array[String] = []

	for idx in range(4):
		var out: CombatHitCheck.Outcome = hc.execute(CombatStrikeRequest.melee(Vector3.ZERO, dir), space, [h])
		if not out.accepted or out.entries.size() != 1:
			failures.append("hit_%d_not_accepted" % idx)
			continue
		var e: CombatHitCheck.Entry = out.entries[0]
		if absf(e.applied - 25.0) > 0.001 or absf(e.hp_after - expected_hp[idx]) > 0.001 or e.killed != expected_killed[idx]:
			failures.append("hit_%d(app=%.1f,hp=%.1f,kill=%s)" % [idx, e.applied, e.hp_after, str(e.killed)])

	# Verify stagger_s == 0.4 and impulse == dir * 4.0 on emitted stagger signals.
	if observed_staggers.is_empty():
		failures.append("no_stagger_signals")
	else:
		for i in range(observed_staggers.size()):
			if absf(observed_staggers[i] - 0.4) > 0.001:
				failures.append("stagger_%d=%.3f" % [i, observed_staggers[i]])
			if observed_impulses[i].distance_to(dir * 4.0) > 0.001:
				failures.append("impulse_%d=%s" % [i, str(observed_impulses[i])])

	# 5th hit on dead target must be rejected with hp staying 0.
	var o5: CombatHitCheck.Outcome = hc.execute(CombatStrikeRequest.melee(Vector3.ZERO, dir), space, [h])
	if o5.accepted or o5.entries.size() != 1 or not o5.entries[0].rejected or o5.entries[0].killed or absf(ct.hp) > 0.001:
		failures.append("hit_5_dead_check_failed")

	_check("S8.4.1_hostile_4x25_cadence_impulse_stagger", failures.is_empty(), ", ".join(failures))
	_safe_free(flt)
	_safe_free(c)


func _test_s8_4_rejected_hit_leaves_state_untouched() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var flt := _make_filter(c)
	var hc := CombatHitCheck.new()
	hc.setup(flt)

	var cameo := _make_dummy(c, CombatDummy.Role.PROTECTED_CAMEO, &"s84_cameo", Vector3(0.0, 0.0, -1.5))
	await _sync_physics()
	var ct := cameo.get_combat_target()
	var sig_counts := [0, 0, 0]
	ct.damaged.connect(func(_p, _a, _h): sig_counts[0] += 1)
	ct.stagger_requested.connect(func(_s, _i): sig_counts[1] += 1)
	ct.died.connect(func(_id): sig_counts[2] += 1)

	var pos0: Vector3 = cameo.global_position
	var vel0: Vector3 = cameo.velocity
	var space := _get_space()
	var out: CombatHitCheck.Outcome = hc.execute(
		CombatStrikeRequest.ray({"origin": Vector3(0.0, 0.6, 0.0), "direction": Vector3(0.0, 0.0, -1.0)}, false),
		space,
		[cameo]
	)

	var ok: bool = (
		not out.accepted
		and absf(ct.hp - 100.0) < 0.001
		and ct.is_alive()
		and cameo.global_position == pos0
		and cameo.velocity == vel0
		and sig_counts[0] == 0 and sig_counts[1] == 0 and sig_counts[2] == 0
	)
	_check("S8.4.2_rejected_hit_leaves_state_untouched", ok, "acc=%s hp=%.1f sigs=%s" % [str(out.accepted), ct.hp, str(sig_counts)])
	_safe_free(flt)
	_safe_free(c)


func _run_transcript_scenario() -> Array[String]:
	var c := Node3D.new()
	root.add_child(c)
	var flt := _make_filter(c)
	var hc := CombatHitCheck.new()
	hc.setup(flt)

	# Tie-break test: h_b and h_a at identical distance 2.0m from AOE center; h_c at 1.0m; cameo inside radius.
	var h_b := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_b", Vector3(2.0, 0.0, 0.0))
	var h_a := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_a", Vector3(-2.0, 0.0, 0.0))
	var h_c := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_c", Vector3(0.0, 0.0, -1.0))
	var cameo := _make_dummy(c, CombatDummy.Role.PROTECTED_CAMEO, &"c_near", Vector3(0.0, 0.0, 1.0))
	await _sync_physics()

	var space := _get_space()
	var out: CombatHitCheck.Outcome = hc.execute(
		CombatStrikeRequest.aoe(Vector3.ZERO),
		space,
		[h_b, cameo, h_a, h_c]
	)
	var lines: Array[String] = []
	lines.append("OUT:%d:%s:%s:excl=%s:fear=%s" % [
		out.vec,
		str(out.accepted),
		String(out.reason),
		",".join(out.excluded),
		",".join(out.fear_notified),
	])
	for e in out.entries:
		lines.append("E:%s:%d:%s:%.2f:%s:%s:%.2f:%s:%.4f" % [
			String(e.entity_id),
			e.faction,
			String(e.stage),
			e.applied,
			str(e.rejected),
			str(e.killed),
			e.hp_after,
			String(e.reason),
			e.distance,
		])

	_safe_free(flt)
	_safe_free(c)
	return lines


func _test_s8_4_identical_entry_transcript_across_2_runs() -> void:
	var run1: Array[String] = await _run_transcript_scenario()
	var run2: Array[String] = await _run_transcript_scenario()
	var expected_order_ok: bool = (
		run1.size() == 4
		and run1[1].begins_with("E:h_c:")
		and run1[2].begins_with("E:h_a:")
		and run1[3].begins_with("E:h_b:")
	)
	_check(
		"S8.4.3_identical_deterministic_entry_transcript",
		run1 == run2 and expected_order_ok,
		"eq=%s order=%s run1=%s" % [str(run1 == run2), str(expected_order_ok), str(run1)]
	)


func _test_s8_4_freed_candidate_in_array_safe() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var flt := _make_filter(c)
	var hc := CombatHitCheck.new()
	hc.setup(flt)

	var alive_h := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"s84_alive", Vector3(0.0, 0.0, -1.5))
	var freed_h := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"s84_freed", Vector3(0.5, 0.0, -1.5))
	await _sync_physics()
	c.remove_child(freed_h)
	freed_h.free()

	var mixed: Array = [null, freed_h, alive_h]
	var space := _get_space()
	var o_mel: CombatHitCheck.Outcome = hc.execute(CombatStrikeRequest.melee(Vector3.ZERO, Vector3(0.0, 0.0, -1.0)), space, mixed)
	var o_aoe: CombatHitCheck.Outcome = hc.execute(CombatStrikeRequest.aoe(Vector3(0.0, 0.0, -1.5)), space, mixed)
	var ok: bool = (
		o_mel.accepted and o_mel.entries.size() == 1
		and o_aoe.accepted and o_aoe.entries.size() == 1
		and absf(alive_h.get_combat_target().hp - 50.0) < 0.001
	)
	_check("S8.4.4_freed_candidate_in_array_handled_safely", ok, "mel=%s aoe=%s hp=%.1f" % [str(o_mel.accepted), str(o_aoe.accepted), alive_h.get_combat_target().hp])
	_safe_free(flt)
	_safe_free(c)

`

## Verification Commands (Batch D2)

`
godot --headless --path Game -s res://tests/tuning_schema_test.gd
godot --headless --path Game -s res://tests/test_combat_loop.gd

`
