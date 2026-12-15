class_name DamagePacket
extends Resource

enum SourceKind { RANGED, MELEE, AOE, ENVIRONMENT }

const DEFAULT_MAX_PACKET_AMOUNT: float = 1000.0

@export var amount: float = 0.0
@export var impulse: Vector3 = Vector3.ZERO
@export var stagger_s: float = 0.0
@export var hit_point: Vector3 = Vector3.ZERO
@export var hit_normal: Vector3 = Vector3.UP
@export var source_kind: SourceKind = SourceKind.RANGED


func is_valid() -> bool:
	if not _is_finite_float(amount) or not _is_finite_float(stagger_s):
		return false
	if not _is_finite_vec3(impulse) or not _is_finite_vec3(hit_point) or not _is_finite_vec3(hit_normal):
		return false
	if amount < 0.0 or stagger_s < 0.0:
		return false
	var max_amt: float = _get_tuning_float("combat_foundation.max_packet_amount", DEFAULT_MAX_PACKET_AMOUNT)
	if amount > max_amt:
		return false
	return true


func _is_finite_float(v: float) -> bool:
	return (not is_nan(v)) and (not is_inf(v))


func _is_finite_vec3(v: Vector3) -> bool:
	return _is_finite_float(v.x) and _is_finite_float(v.y) and _is_finite_float(v.z)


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
