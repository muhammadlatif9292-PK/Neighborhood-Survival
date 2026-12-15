class_name AttackTokenPool
extends RefCounted

const DEFAULT_MAX_ACTIVE: int = 2
const DEFAULT_TTL_S: float = 6.0

signal token_granted(attacker_id: StringName)
signal token_denied(attacker_id: StringName)
signal token_released(attacker_id: StringName, reason: StringName)

var _max_active: int = DEFAULT_MAX_ACTIVE
var _ttl_s: float = DEFAULT_TTL_S
var _holders: Dictionary = {}
var _next_seq: int = 0


func setup(max_active: int = -1, ttl_s: float = -1.0) -> void:
	clear()
	if max_active < 0:
		_max_active = maxi(1, _get_tuning_int("combat_foundation.max_active_attackers", DEFAULT_MAX_ACTIVE))
	else:
		_max_active = maxi(1, max_active)

	if ttl_s <= 0.0:
		_ttl_s = maxf(0.01, _get_tuning_float("combat_foundation.token_ttl_s", DEFAULT_TTL_S))
	else:
		_ttl_s = maxf(0.01, ttl_s)

	_next_seq = 0


func request_token(attacker: Variant) -> bool:
	if attacker == null or typeof(attacker) != TYPE_OBJECT or not is_instance_valid(attacker):
		return false

	var obj: Object = attacker as Object
	var eid: StringName = _resolve_entity_id(obj)
	if _is_attacker_dead(obj):
		token_denied.emit(eid)
		return false

	var inst_id: int = obj.get_instance_id()
	if _holders.has(inst_id):
		return true

	if _holders.size() >= _max_active:
		token_denied.emit(eid)
		return false

	_next_seq += 1
	var holder: Dictionary = {
		"id": inst_id,
		"attacker": obj,
		"entity_id": eid,
		"elapsed_s": 0.0,
		"seq": _next_seq,
	}
	_holders[inst_id] = holder
	token_granted.emit(eid)
	return true


func refresh_token(attacker: Variant) -> bool:
	if attacker == null or typeof(attacker) != TYPE_OBJECT or not is_instance_valid(attacker):
		return false

	var obj: Object = attacker as Object
	var inst_id: int = obj.get_instance_id()
	if not _holders.has(inst_id):
		return false

	if _is_attacker_dead(obj):
		return false

	var holder: Dictionary = _holders[inst_id] as Dictionary
	var elapsed: float = float(holder["elapsed_s"])
	if elapsed >= _ttl_s - 0.0001:
		return false

	holder["elapsed_s"] = 0.0
	return true


func release_token(attacker: Variant, reason: StringName = &"RELEASED") -> bool:
	if attacker == null or typeof(attacker) != TYPE_OBJECT or not is_instance_valid(attacker):
		return false

	var obj: Object = attacker as Object
	var inst_id: int = obj.get_instance_id()
	if not _holders.has(inst_id):
		return false

	var holder: Dictionary = _holders[inst_id] as Dictionary
	var eid: StringName = holder["entity_id"] as StringName
	_holders.erase(inst_id)
	token_released.emit(eid, reason)
	return true


func has_token(attacker: Variant) -> bool:
	if attacker == null or typeof(attacker) != TYPE_OBJECT or not is_instance_valid(attacker):
		return false
	var obj: Object = attacker as Object
	var inst_id: int = obj.get_instance_id()
	return _holders.has(inst_id)


func tick(delta: float) -> int:
	var dt: float = maxf(0.0, delta)
	var ordered: Array[Dictionary] = _get_sorted_holders()
	var pruned: Array[Dictionary] = []

	for holder in ordered:
		var next_elapsed: float = float(holder["elapsed_s"]) + dt
		holder["elapsed_s"] = next_elapsed

		var raw_att: Variant = holder["attacker"]
		var inst_id: int = int(holder["id"])
		var eid: StringName = holder["entity_id"] as StringName
		var prune_reason: StringName = &""

		if raw_att == null or typeof(raw_att) != TYPE_OBJECT or not is_instance_valid(raw_att):
			prune_reason = &"FREED"
		elif _is_attacker_dead(raw_att as Object):
			prune_reason = &"DEAD"
		elif next_elapsed >= _ttl_s - 0.0001:
			prune_reason = &"EXPIRED"

		if not String(prune_reason).is_empty():
			pruned.append({
				"id": inst_id,
				"entity_id": eid,
				"reason": prune_reason,
			})

	for entry in pruned:
		var drop_id: int = int(entry["id"])
		_holders.erase(drop_id)

	for entry in pruned:
		var drop_eid: StringName = entry["entity_id"] as StringName
		var drop_reason: StringName = entry["reason"] as StringName
		token_released.emit(drop_eid, drop_reason)

	return pruned.size()


func set_max_active(n: int) -> void:
	_max_active = maxi(1, n)
	while _holders.size() > _max_active:
		var newest_id: int = -1
		var newest_seq: int = -1
		var newest_eid: StringName = &""
		for key_var in _holders.keys():
			var holder: Dictionary = _holders[key_var] as Dictionary
			var seq_val: int = int(holder["seq"])
			if seq_val > newest_seq:
				newest_seq = seq_val
				newest_id = int(holder["id"])
				newest_eid = holder["entity_id"] as StringName
		if newest_id < 0:
			break
		_holders.erase(newest_id)
		token_released.emit(newest_eid, &"REVOKED")


func get_active_count() -> int:
	return _holders.size()


func get_active_attackers() -> Array[Object]:
	var result: Array[Object] = []
	var ordered: Array[Dictionary] = _get_sorted_holders()
	for holder in ordered:
		var raw_att: Variant = holder["attacker"]
		if raw_att != null and typeof(raw_att) == TYPE_OBJECT and is_instance_valid(raw_att):
			result.append(raw_att as Object)
	return result


func get_max_active() -> int:
	return _max_active


func clear() -> void:
	if _holders.is_empty():
		return
	var ordered: Array[Dictionary] = _get_sorted_holders()
	_holders.clear()
	for holder in ordered:
		var eid: StringName = holder["entity_id"] as StringName
		token_released.emit(eid, &"CLEARED")


func _get_sorted_holders() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for key_var in _holders.keys():
		list.append(_holders[key_var] as Dictionary)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["seq"]) < int(b["seq"]))
	return list


func _is_attacker_dead(obj: Object) -> bool:
	if obj == null or not is_instance_valid(obj):
		return true
	if obj is CombatTarget:
		var direct_ct: CombatTarget = obj as CombatTarget
		return not direct_ct.is_alive()
	if obj is Node:
		var node_obj: Node = obj as Node
		var ct: CombatTarget = node_obj.get_node_or_null("CombatTarget") as CombatTarget
		if ct != null:
			return not ct.is_alive()
	return false


func _resolve_entity_id(obj: Object) -> StringName:
	if obj == null or not is_instance_valid(obj):
		return &"invalid"
	var tag: SafetyEntityTag = SafetyEntityTag.find_for(obj)
	if tag != null and not String(tag.entity_id).is_empty():
		return tag.entity_id
	if obj is Node:
		return StringName((obj as Node).name)
	return StringName("attacker_%d" % obj.get_instance_id())


func _get_tuning() -> Node:
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree:
		var tree: SceneTree = loop as SceneTree
		if tree.root != null:
			return tree.root.get_node_or_null("Tuning")
	return null


func _get_tuning_int(key: String, fallback: int) -> int:
	var tuning: Node = _get_tuning()
	if tuning != null and tuning.has_method("get_int"):
		return int(tuning.call("get_int", key, fallback))
	return fallback


func _get_tuning_float(key: String, fallback: float) -> float:
	var tuning: Node = _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", key, fallback))
	return fallback
