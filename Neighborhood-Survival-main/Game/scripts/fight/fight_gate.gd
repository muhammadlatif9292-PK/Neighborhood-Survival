class_name FightGate
extends RefCounted

enum Reason {
	NO_WEAPON,
	NO_AMMO,
	GAP_TOO_SMALL,
	NO_ARENA,
	VAULTING,
	STAGGERED,
	MODE_FORBIDS,
	ALREADY_TRIGGERED,
	COOLDOWN,
}

signal fight_requested(arena_id: StringName)
signal fight_rejected(reasons: PackedStringArray)

const DEFAULT_GAP_MIN_M := 15.0
const DEFAULT_RETRIGGER_COOLDOWN_S := 1.0
const DEFAULT_ALLOWED_MODE := "ESCAPE"
const DEFAULT_ARENA_ID := &"fight_test_arena"

var _triggered: bool = false
var _cooldown_until_s: float = -1.0


func is_triggered() -> bool:
	return _triggered


func reset() -> void:
	_triggered = false
	_cooldown_until_s = -1.0


func evaluate(e: FightEligibility, now_s: float = -1.0) -> PackedStringArray:
	var t_s: float = now_s if now_s >= 0.0 else float(Time.get_ticks_msec()) / 1000.0
	var gap_min: float = _get_tuning_float("escape.fight.pursuit_gap_min_m", DEFAULT_GAP_MIN_M)
	var allowed_mode: String = _get_tuning_str("escape.fight.allowed_mode", DEFAULT_ALLOWED_MODE)

	var reasons := PackedStringArray()

	if _triggered:
		reasons.append("ALREADY_TRIGGERED")
	if not _triggered and _cooldown_until_s >= 0.0 and t_s < _cooldown_until_s:
		reasons.append("COOLDOWN")
	if e == null or not e.has_weapon:
		reasons.append("NO_WEAPON")
	if e == null or e.ammo <= 0:
		reasons.append("NO_AMMO")
	if e == null or e.pursuit_gap_m < gap_min:
		reasons.append("GAP_TOO_SMALL")
	if e == null or not e.arena_available:
		reasons.append("NO_ARENA")
	if e != null and e.is_vaulting:
		reasons.append("VAULTING")
	if e != null and e.is_staggered:
		reasons.append("STAGGERED")
	if e == null or String(e.mode).to_upper() != allowed_mode.to_upper():
		reasons.append("MODE_FORBIDS")

	return reasons


func request_fight(e: FightEligibility, now_s: float = -1.0) -> bool:
	var reasons: PackedStringArray = evaluate(e, now_s)
	if reasons.is_empty():
		_triggered = true
		var target_arena: StringName = DEFAULT_ARENA_ID
		if e != null and not String(e.arena_id).strip_edges().is_empty():
			target_arena = e.arena_id
		fight_requested.emit(target_arena)
		return true

	fight_rejected.emit(reasons)
	return false


func notify_returned(outcome: StringName, now_s: float = -1.0) -> void:
	var _resolved_outcome: StringName = outcome
	var t_s: float = now_s if now_s >= 0.0 else float(Time.get_ticks_msec()) / 1000.0
	var cd_s: float = _get_tuning_float("escape.fight.retrigger_cooldown_s", DEFAULT_RETRIGGER_COOLDOWN_S)
	_triggered = false
	_cooldown_until_s = t_s + maxf(0.0, cd_s)


func _get_tuning() -> Node:
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree:
		var tree := loop as SceneTree
		if tree.root != null:
			return tree.root.get_node_or_null("Tuning")
	return null


func _get_tuning_float(key: String, fallback: float) -> float:
	var tuning: Node = _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", key, fallback))
	return fallback


func _get_tuning_str(key: String, fallback: String) -> String:
	var tuning: Node = _get_tuning()
	if tuning != null and tuning.has_method("get_str"):
		return str(tuning.call("get_str", key, fallback))
	return fallback
