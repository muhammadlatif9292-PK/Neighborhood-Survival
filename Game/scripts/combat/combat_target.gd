class_name CombatTarget
extends Node

signal damaged(packet: DamagePacket, applied: float, hp_after: float)
signal stagger_requested(stagger_s: float, impulse: Vector3)
signal died(entity_id: StringName)
signal damage_rejected(entity_id: StringName, reason: StringName)

@export var max_hp: float = 100.0
var hp: float = 100.0

var entity_id: StringName:
	get:
		var tag: SafetyEntityTag = _find_tag()
		if tag != null:
			return tag.entity_id
		return &""

var faction: int:
	get:
		var tag: SafetyEntityTag = _find_tag()
		if tag != null:
			return int(tag.faction)
		return SafetyTypes.UNTAGGED


func _ready() -> void:
	reset()


func is_alive() -> bool:
	return hp > 0.0


func reset() -> void:
	hp = maxf(1.0, max_hp)


func get_hp_fraction() -> float:
	return clampf(hp / maxf(0.0001, max_hp), 0.0, 1.0)


func apply_damage(packet: Variant, filter: SafetyTargetFilter) -> DamageResult:
	var res: DamageResult = DamageResult.new()
	var eid: StringName = entity_id

	if filter == null:
		res.rejected = true
		res.applied = 0.0
		res.reason = &"NO_FILTER"
		damage_rejected.emit(eid, res.reason)
		return res

	var host: Node = get_parent() if get_parent() != null else self
	var fac: int = filter.classify(host)
	if filter.is_protected(host):
		res.rejected = true
		res.applied = 0.0
		res.reason = &"UNTAGGED" if fac == SafetyTypes.UNTAGGED else &"PROTECTED"
		damage_rejected.emit(eid, res.reason)
		return res

	if packet == null or typeof(packet) != TYPE_OBJECT or not is_instance_valid(packet) or not (packet is DamagePacket):
		res.rejected = true
		res.applied = 0.0
		res.reason = &"INVALID_PACKET"
		damage_rejected.emit(eid, res.reason)
		return res

	var pkt: DamagePacket = packet as DamagePacket
	if not pkt.is_valid():
		res.rejected = true
		res.applied = 0.0
		res.reason = &"INVALID_PACKET"
		damage_rejected.emit(eid, res.reason)
		return res

	if not is_alive():
		res.rejected = true
		res.applied = 0.0
		res.reason = &"DEAD"
		damage_rejected.emit(eid, res.reason)
		return res

	var applied_amt: float = minf(hp, pkt.amount)
	hp = maxf(0.0, hp - applied_amt)
	res.applied = applied_amt
	res.rejected = false
	res.reason = &"OK"
	res.killed = (hp <= 0.0)

	damaged.emit(pkt, applied_amt, hp)
	if pkt.stagger_s > 0.0 or pkt.impulse.length_squared() > 0.0:
		stagger_requested.emit(pkt.stagger_s, pkt.impulse)
	if res.killed:
		died.emit(eid)

	return res


func _find_tag() -> SafetyEntityTag:
	var host: Node = get_parent() if get_parent() != null else self
	return SafetyEntityTag.find_for(host)
