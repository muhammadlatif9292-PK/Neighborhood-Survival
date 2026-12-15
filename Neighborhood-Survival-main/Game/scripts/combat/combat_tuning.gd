class_name CombatTuning
extends RefCounted

const PREFIX := "combat_loop."

const DEFAULTS: Dictionary = {
	"combat_loop.encounter_timeout_s": 90.0,
	"combat_loop.transition_timeout_s": 5.0,
	"combat_loop.neutral_strike_allowed": false,
	"combat_loop.test_state.eligibility_open": true,
	"combat_loop.test_state.pursuit_gap_m": 20.0,
	"combat_loop.test_state.arena_available": true,
	"combat_loop.test_strike.amount": 25.0,
	"combat_loop.test_strike.stagger_s": 0.4,
	"combat_loop.test_strike.impulse": 4.0,
	"combat_loop.test_strike.ray_max_m": 60.0,
	"combat_loop.test_strike.melee_range_m": 2.0,
	"combat_loop.test_strike.melee_arc_deg": 90.0,
	"combat_loop.test_strike.aoe_radius_m": 4.0,
	"combat_loop.test_strike.aoe_forward_m": 4.0,
	"combat_loop.test_strike.assist_cone_deg": 6.0,
	"combat_loop.test_strike.cooldown_s": 0.25,
	"combat_loop.agent.speed_mps": 3.0,
	"combat_loop.agent.strike_range_m": 1.6,
	"combat_loop.agent.reacquire_margin_m": 1.0,
	"combat_loop.agent.telegraph_s": 0.9,
	"combat_loop.agent.strike_s": 0.25,
	"combat_loop.agent.token_retry_s": 0.4,
	"combat_loop.agent.player_stagger_s": 0.5,
	"combat_loop.agent.player_impulse": 3.0,
	"combat_loop.agent.stagger_min_s": 0.1,
	"combat_loop.agent.stagger_max_s": 2.0,
	"combat_loop.dummy.width_m": 0.6,
	"combat_loop.dummy.hostile_height_m": 1.8,
	"combat_loop.dummy.cameo_height_m": 1.2,
	"combat_loop.dummy.min_collider_dim_m": 0.5,
	"combat_loop.budget.scene_max_meshes": 12,
	"combat_loop.budget.encounter_max_meshes": 45,
	"combat_loop.budget.memory_growth_mb": 1.0,
}


static func _normalize_key(sub_key_or_full: String) -> String:
	if sub_key_or_full.begins_with(PREFIX):
		return sub_key_or_full
	return PREFIX + sub_key_or_full


static func _get_tuning_node() -> Node:
	var ml := Engine.get_main_loop() as SceneTree
	var tn: Node = ml.root.get_node_or_null("Tuning") if ml != null and ml.root != null else null
	return tn


static func _call_getter_safe(tn: Node, method_name: String, full_key: String, fallback: Variant) -> Dictionary:
	if tn == null or not is_instance_valid(tn) or not tn.has_method(method_name):
		return {"ok": false, "val": fallback}
	var argc: int = -1
	for m_v in tn.get_method_list():
		var m: Dictionary = m_v
		if String(m.get("name", "")) == method_name:
			var args_arr: Array = m.get("args", [])
			argc = args_arr.size()
			break
	if argc == 2:
		var v2: Variant = tn.call(method_name, full_key, fallback)
		if v2 != null:
			return {"ok": true, "val": v2}
		return {"ok": false, "val": fallback}
	if argc == 1:
		var v1: Variant = tn.call(method_name, full_key)
		if v1 != null:
			return {"ok": true, "val": v1}
		return {"ok": false, "val": fallback}
	return {"ok": false, "val": fallback}


static func _has_key_if_supported(tn: Node, full_key: String) -> bool:
	if tn == null or not is_instance_valid(tn):
		return false
	if tn.has_method("has_key"):
		return bool(tn.call("has_key", full_key))
	if tn.has_method("has_param"):
		return bool(tn.call("has_param", full_key))
	return true


static func f_global(full_key: String, fallback: float) -> float:
	var tn: Node = _get_tuning_node()
	if tn == null or not _has_key_if_supported(tn, full_key):
		return fallback
	for m_name in ["get_float", "get_value", "get_param"]:
		var res: Dictionary = _call_getter_safe(tn, m_name, full_key, fallback)
		if bool(res.get("ok", false)):
			var raw: Variant = res.get("val", fallback)
			if typeof(raw) == TYPE_FLOAT or typeof(raw) == TYPE_INT:
				return float(raw)
	return fallback


static func i_global(full_key: String, fallback: int) -> int:
	var tn: Node = _get_tuning_node()
	if tn == null or not _has_key_if_supported(tn, full_key):
		return fallback
	for m_name in ["get_int", "get_value", "get_param"]:
		var res: Dictionary = _call_getter_safe(tn, m_name, full_key, fallback)
		if bool(res.get("ok", false)):
			var raw: Variant = res.get("val", fallback)
			if typeof(raw) == TYPE_INT or typeof(raw) == TYPE_FLOAT:
				return int(raw)
	return fallback


static func b_global(full_key: String, fallback: bool) -> bool:
	var tn: Node = _get_tuning_node()
	if tn == null or not _has_key_if_supported(tn, full_key):
		return fallback
	for m_name in ["get_bool", "get_value", "get_param"]:
		var res: Dictionary = _call_getter_safe(tn, m_name, full_key, fallback)
		if bool(res.get("ok", false)):
			var raw: Variant = res.get("val", fallback)
			if typeof(raw) == TYPE_BOOL:
				return bool(raw)
	return fallback


static func f(sub_key_or_full: String) -> float:
	var full_key: String = _normalize_key(sub_key_or_full)
	var fallback: float = float(DEFAULTS.get(full_key, 0.0))
	return f_global(full_key, fallback)


static func i(sub_key_or_full: String) -> int:
	var full_key: String = _normalize_key(sub_key_or_full)
	var fallback: int = int(DEFAULTS.get(full_key, 0))
	return i_global(full_key, fallback)


static func b(sub_key_or_full: String) -> bool:
	var full_key: String = _normalize_key(sub_key_or_full)
	var fallback: bool = bool(DEFAULTS.get(full_key, false))
	return b_global(full_key, fallback)
