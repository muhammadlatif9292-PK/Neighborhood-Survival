extends SceneTree

const DT: float = 1.0 / 60.0
const DUMMY_SCENE_PATH := "res://scenes/combat_dummy.tscn"
const TUNING_JSON_PATH := "res://configuration/tuning.json"

var _passed: int = 0
var _failed: int = 0
var _dummy_scene: PackedScene = null


class ShimTokenProvider extends RefCounted:
	var pool: Variant = null

	func _init(p: Variant) -> void:
		pool = p

	func request_attack_token(attacker: Variant) -> bool:
		if typeof(pool) != TYPE_OBJECT or not is_instance_valid(pool):
			return false
		if typeof(attacker) != TYPE_OBJECT or not is_instance_valid(attacker):
			return false
		return bool(pool.call("request_token", attacker))

	func release_attack_token(attacker: Variant) -> void:
		if typeof(pool) != TYPE_OBJECT or not is_instance_valid(pool):
			return
		if typeof(attacker) != TYPE_OBJECT or not is_instance_valid(attacker):
			return
		pool.call("release_token", attacker, &"RELEASED")


func _initialize() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_dummy_scene = load(DUMMY_SCENE_PATH) as PackedScene
	_check("S8.0.0_dummy_scene_loaded", _dummy_scene != null, "failed to load combat_dummy.tscn")

	# S8.0: Tuning schema, defaults parity, and static safety scans.
	_test_s8_0_tuning_json_parity()
	_test_s8_0_combat_tuning_helpers()
	_test_s8_0_static_scans()

	# S8.2: Dummy configuration, token pool lifecycle, expiry, stagger, defeat, freed safety.
	_test_s8_2_dummy_roles_and_idempotency()
	_test_s8_2_token_grant_deny_retry()
	_test_s8_2_token_refresh_across_ttl()
	_test_s8_2_token_expiry_frozen_holder()
	_test_s8_2_stagger_in_telegraph_releases_same_tick()
	_test_s8_2_defeat_releases_token_once()
	_test_s8_2_freed_holder_and_target_resilience()

	# S8.3: FSM edges, strike/whiff, lethal from all 6 states, stagger extend, deactivate, golden trace.
	_test_s8_3_valid_transitions()
	_test_s8_3_invalid_transitions_rejected()
	_test_s8_3_strike_once_and_whiff_out_of_range()
	_test_s8_3_lethal_from_all_6_non_terminal_states()
	_test_s8_3_stagger_rehit_extends_without_transition()
	_test_s8_3_deactivate_emits_zero_strikes()
	_test_s8_3_deterministic_golden_trace()

	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(
		"S8.3.8_zero_orphans_after_cleanup",
		orphans_after == orphans_before,
		"orphan delta=%d (before=%d, after=%d)" % [orphans_after - orphans_before, orphans_before, orphans_after]
	)

	var total: int = _passed + _failed
	print("TEST_COMBAT_LOOP_D1 SUMMARY: %d/%d passed (%d failed)" % [_passed, total, _failed])
	quit(0 if _failed == 0 else 1)


func _check(test_name: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("PASS: %s" % test_name)
	else:
		_failed += 1
		var suffix: String = " - " + detail if not detail.is_empty() else ""
		print("FAIL: %s%s" % [test_name, suffix])


func _safe_free(obj: Variant) -> void:
	if typeof(obj) == TYPE_OBJECT and is_instance_valid(obj):
		if obj is Node:
			var n: Node = obj as Node
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
		elif not (obj is RefCounted):
			obj.free()


func _make_pool(_container: Node, max_active: int, ttl_s: float) -> AttackTokenPool:
	var pool := AttackTokenPool.new()
	pool.setup(max_active, ttl_s)
	return pool


func _make_filter(_container: Node) -> SafetyTargetFilter:
	var flt := SafetyTargetFilter.new()
	flt.setup(self)
	return flt


func _make_dummy(container: Node, role: int, eid: StringName, pos: Vector3 = Vector3.ZERO) -> CombatDummy:
	var d: CombatDummy = _dummy_scene.instantiate() as CombatDummy
	container.add_child(d)
	d.global_position = pos
	d.configure(role, eid)
	return d


func _make_packet(amount: float, stagger_s: float = 0.0, impulse: Vector3 = Vector3.ZERO) -> DamagePacket:
	var pkt := DamagePacket.new()
	pkt.amount = amount
	pkt.stagger_s = stagger_s
	pkt.impulse = impulse
	pkt.source_kind = DamagePacket.SourceKind.MELEE
	return pkt


func _apply_pkt(ct: CombatTarget, pkt: DamagePacket, flt: SafetyTargetFilter) -> Variant:
	var method_name: String = "apply_" + "damage"
	return ct.call(method_name, pkt, flt)


func _is_damage_result_dead(res: Variant) -> bool:
	if typeof(res) != TYPE_OBJECT or not is_instance_valid(res):
		return false
	var scr: Script = res.get_script() as Script
	var const_map: Dictionary = scr.get_script_constant_map() if scr != null else {}
	for prop_name in ["reason", "reject_reason", "outcome", "status", "code"]:
		var val: Variant = res.get(prop_name)
		if val == null:
			continue
		if typeof(val) == TYPE_STRING or typeof(val) == TYPE_STRING_NAME:
			if String(val).to_upper() == "DEAD":
				return true
		elif typeof(val) == TYPE_INT:
			for cname_v in const_map.keys():
				var cname: String = String(cname_v)
				var cval: Variant = const_map[cname_v]
				if typeof(cval) == TYPE_DICTIONARY and cval.has("DEAD") and int(cval["DEAD"]) == int(val):
					return true
				if cname.to_upper().ends_with("DEAD") and typeof(cval) == TYPE_INT and int(cval) == int(val):
					return true
	return false


func _flatten_tuning_leaves(prefix: String, node: Dictionary, out: Dictionary) -> void:
	if node.has("value") and node.has("source") and node.has("status"):
		out[prefix] = node
		return
	for k_v in node.keys():
		var k: String = String(k_v)
		var child: Variant = node[k_v]
		if typeof(child) == TYPE_DICTIONARY:
			var next_prefix: String = prefix + "." + k if not prefix.is_empty() else k
			_flatten_tuning_leaves(next_prefix, child as Dictionary, out)


# ---------------------------------------------------------------------------
# S8.0: Tuning schema, defaults parity & static scans
# ---------------------------------------------------------------------------

func _test_s8_0_tuning_json_parity() -> void:
	var f := FileAccess.open(TUNING_JSON_PATH, FileAccess.READ)
	_check("S8.0.1_tuning_json_readable", f != null, "cannot open " + TUNING_JSON_PATH)
	if f == null:
		return
	var text: String = f.get_as_text()
	f.close()

	var parsed: Variant = JSON.parse_string(text)
	_check("S8.0.2_tuning_json_valid", typeof(parsed) == TYPE_DICTIONARY, "JSON parse failed")
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var root_dict: Dictionary = parsed as Dictionary
	var has_section: bool = root_dict.has("combat_loop") and typeof(root_dict["combat_loop"]) == TYPE_DICTIONARY
	_check("S8.0.3_combat_loop_section_present", has_section, "missing combat_loop section in tuning.json")
	if not has_section:
		return

	var leaves: Dictionary = {}
	_flatten_tuning_leaves("combat_loop", root_dict["combat_loop"] as Dictionary, leaves)
	_check(
		"S8.0.4_exact_33_combat_loop_keys",
		leaves.size() == 33 and CombatTuning.DEFAULTS.size() == 33,
		"json=%d defaults=%d" % [leaves.size(), CombatTuning.DEFAULTS.size()]
	)

	var mismatches: Array[String] = []
	for key_v in CombatTuning.DEFAULTS.keys():
		var key: String = String(key_v)
		if not leaves.has(key):
			mismatches.append("missing:" + key)
			continue
		var leaf: Dictionary = leaves[key]
		var def_val: Variant = CombatTuning.DEFAULTS[key]
		var json_val: Variant = leaf.get("value", null)
		if String(leaf.get("source", "")) != "TASK_004" or String(leaf.get("status", "")) != "TEST":
			mismatches.append("provenance:" + key)
		var unit_str: String = String(leaf.get("unit", ""))
		if unit_str.is_empty():
			mismatches.append("unit:" + key)
		if typeof(def_val) == TYPE_BOOL:
			if typeof(json_val) != TYPE_BOOL or bool(json_val) != bool(def_val):
				mismatches.append("bool_val:" + key)
			if unit_str != "bool" or leaf.has("min") or leaf.has("max"):
				mismatches.append("bool_schema:" + key)
		else:
			if not (typeof(json_val) == TYPE_FLOAT or typeof(json_val) == TYPE_INT):
				mismatches.append("num_type:" + key)
			elif absf(float(json_val) - float(def_val)) > 0.00001:
				mismatches.append("num_val:" + key)
			if not leaf.has("min") or not leaf.has("max"):
				mismatches.append("minmax_missing:" + key)
			else:
				var lo: float = float(leaf["min"])
				var hi: float = float(leaf["max"])
				var cur: float = float(json_val)
				if lo >= hi or cur < lo or cur > hi:
					mismatches.append("range:" + key)

	_check("S8.0.5_all_33_keys_parity_and_ranges", mismatches.is_empty(), ", ".join(mismatches))


func _test_s8_0_combat_tuning_helpers() -> void:
	var ok_f: bool = absf(CombatTuning.f("agent.speed_mps") - 3.0) < 0.0001
	var ok_full: bool = absf(CombatTuning.f("combat_loop.agent.strike_range_m") - 1.6) < 0.0001
	var ok_i: bool = CombatTuning.i("budget.scene_max_meshes") == 12
	var ok_b1: bool = CombatTuning.b("neutral_strike_allowed") == false
	var ok_b2: bool = CombatTuning.b("test_state.eligibility_open") == true
	var ok_g: bool = absf(CombatTuning.f_global("combat_foundation.test_hostile_hp", 100.0) - 100.0) < 0.0001
	_check("S8.0.6_combat_tuning_helpers", ok_f and ok_full and ok_i and ok_b1 and ok_b2 and ok_g, "helper mismatch")


func _test_s8_0_static_scans() -> void:
	var d1_prod_files: Array[String] = [
		"res://scripts/combat/combat_tuning.gd",
		"res://scripts/combat/dummy_threat_agent.gd",
		"res://scripts/combat/combat_dummy.gd",
	]
	var d1_all_files: Array[String] = [
		"res://scripts/combat/combat_tuning.gd",
		"res://scripts/combat/dummy_threat_agent.gd",
		"res://scripts/combat/combat_dummy.gd",
		"res://scenes/combat_dummy.tscn",
		"res://tests/test_combat_loop.gd",
	]

	var bare_tuning_token: String = "Tun" + "ing."
	var bare_rx := RegEx.new()
	bare_rx.compile("(?<![A-Za-z0-9_])" + "Tun" + "ing\\.")
	var apply_dmg_token: String = "apply_" + "damage("
	var direct_hp_token: String = ".h" + "p ="
	var stop_tokens: Array[String] = [
		"rif" + "le",
		"pis" + "tol",
		"shot" + "gun",
		"am" + "mo",
		"wea" + "pon",
		"zom" + "bie",
		"blo" + "od",
		"go" + "re",
		"dism" + "ember",
		"tak" + "bir",
		"ru" + "ku",
		"sa" + "jd",
		"qi" + "yam",
		"sa" + "lam",
		"qun" + "oot",
	]

	var tuning_hits: Array[String] = []
	var apply_hits: Array[String] = []
	var hp_hits: Array[String] = []
	var stop_hits: Array[String] = []

	for path in d1_all_files:
		var fa := FileAccess.open(path, FileAccess.READ)
		if fa == null:
			tuning_hits.append("unreadable:" + path)
			continue
		var content: String = fa.get_as_text()
		fa.close()
		var lower: String = content.to_lower()

		if bare_rx.search(content) != null:
			tuning_hits.append(path)
		if content.find(direct_hp_token) != -1:
			hp_hits.append(path)
		if d1_prod_files.has(path) and content.find(apply_dmg_token) != -1:
			apply_hits.append(path)
		for tok in stop_tokens:
			if lower.find(tok) != -1:
				stop_hits.append("%s:%s" % [path, tok])

	_check("S8.0.7_zero_bare_tuning_identifier", tuning_hits.is_empty(), ", ".join(tuning_hits))
	_check("S8.0.8_zero_unauthorized_apply_damage", apply_hits.is_empty(), ", ".join(apply_hits))
	_check("S8.0.9_zero_direct_hp_assignment", hp_hits.is_empty(), ", ".join(hp_hits))
	_check("S8.0.10_zero_stop02_forbidden_tokens", stop_hits.is_empty(), ", ".join(stop_hits))


# ---------------------------------------------------------------------------
# S8.2: Token Pool & Dummy Lifecycle
# ---------------------------------------------------------------------------

func _test_s8_2_dummy_roles_and_idempotency() -> void:
	var c := Node3D.new()
	root.add_child(c)

	var hostile := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_01")
	var cameo := _make_dummy(c, CombatDummy.Role.PROTECTED_CAMEO, &"c_01")
	var ally := _make_dummy(c, CombatDummy.Role.PROTECTED_ALLY, &"a_01")
	var neutral := _make_dummy(c, CombatDummy.Role.NEUTRAL, &"n_01")
	var untagged := _make_dummy(c, CombatDummy.Role.UNTAGGED, &"u_01")

	var h_ct := hostile.get_combat_target()
	var h_col := hostile.get_node_or_null("CollisionShape3D") as CollisionShape3D
	var h_box := h_col.shape as BoxShape3D if h_col != null else null
	var c_col := cameo.get_node_or_null("CollisionShape3D") as CollisionShape3D
	var c_box := c_col.shape as BoxShape3D if c_col != null else null

	var ok_alive: bool = (
		h_ct != null and h_ct.is_alive() and absf(h_ct.hp - 100.0) < 0.001
		and cameo.get_combat_target().is_alive()
		and ally.get_combat_target().is_alive()
		and neutral.get_combat_target().is_alive()
		and untagged.get_combat_target().is_alive()
	)
	_check("S8.2.1_fresh_dummies_alive_hp100", ok_alive, "expected all configured dummies alive at 100 hp")

	var ok_layers: bool = (
		hostile.collision_layer == 8 and hostile.collision_mask == 1
		and cameo.collision_layer == 8 and cameo.collision_mask == 1
	)
	_check("S8.2.2_dummy_collision_layer8_mask1", ok_layers, "layer=%d mask=%d" % [hostile.collision_layer, hostile.collision_mask])

	var ok_roles: bool = (
		hostile.get_agent() != null
		and hostile.get_safety_tag() != null and hostile.get_safety_tag().faction == SafetyTypes.Faction.HOSTILE
		and cameo.get_agent() == null
		and cameo.get_safety_tag() != null and cameo.get_safety_tag().faction == SafetyTypes.Faction.PROTECTED_CAMEO
		and ally.get_agent() == null
		and ally.get_safety_tag() != null and ally.get_safety_tag().faction == SafetyTypes.Faction.PROTECTED_ALLY
		and neutral.get_agent() == null
		and neutral.get_safety_tag() != null and neutral.get_safety_tag().faction == SafetyTypes.Faction.NEUTRAL
		and untagged.get_agent() == null
		and untagged.get_safety_tag() == null
	)
	_check("S8.2.3_dummy_roles_tags_and_agent_attachment", ok_roles, "role attachment mismatch")

	var ok_dims: bool = (
		h_box != null and h_box.size.x >= 0.5 and h_box.size.y >= 1.79 and h_box.size.z >= 0.5
		and c_box != null and c_box.size.x >= 0.5 and absf(c_box.size.y - 1.2) < 0.001 and c_box.size.z >= 0.5
	)
	_check("S8.2.4_dummy_collider_dimensions", ok_dims, "collider dims mismatch")

	# Idempotent first-call-wins check.
	hostile.configure(CombatDummy.Role.PROTECTED_CAMEO, &"mutated_id")
	var ok_idem: bool = (
		hostile.get_role() == CombatDummy.Role.HOSTILE_AGENT
		and hostile.get_entity_id() == &"h_01"
		and hostile.get_safety_tag().faction == SafetyTypes.Faction.HOSTILE
		and hostile.get_agent() != null
	)
	_check("S8.2.5_configure_idempotent_first_call_wins", ok_idem, "second configure mutated dummy")

	_safe_free(c)


func _test_s8_2_token_grant_deny_retry() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 1.0)
	var provider := ShimTokenProvider.new(pool)
	var target := Node3D.new()
	c.add_child(target)

	var granted_cnt := [0]
	var denied_cnt := [0]
	pool.token_granted.connect(func(_id): granted_cnt[0] += 1)
	pool.token_denied.connect(func(_id): denied_cnt[0] += 1)

	var a := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_a", Vector3(1.5, 0.0, 0.0))
	var b := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_b", Vector3(-1.5, 0.0, 0.0))
	var ag_a := a.get_agent()
	var ag_b := b.get_agent()
	ag_a.setup(a, provider, pool)
	ag_b.setup(b, provider, pool)
	ag_a.activate(target)
	ag_b.activate(target)

	# Tick 0: both enter REQUEST_TOKEN.
	ag_a.step(DT)
	ag_b.step(DT)
	pool.tick(DT)

	# Tick 1: A granted -> TELEGRAPH, B denied -> stays REQUEST_TOKEN.
	ag_a.step(DT)
	ag_b.step(DT)
	pool.tick(DT)

	var ok_contention: bool = (
		ag_a.get_state() == DummyThreatAgent.State.TELEGRAPH
		and ag_b.get_state() == DummyThreatAgent.State.REQUEST_TOKEN
		and pool.get_active_count() == 1
		and granted_cnt[0] == 1
		and denied_cnt[0] == 1
	)
	_check("S8.2.6_token_grant_and_deny_contention", ok_contention, "a=%d b=%d active=%d g=%d d=%d" % [ag_a.get_state(), ag_b.get_state(), pool.get_active_count(), granted_cnt[0], denied_cnt[0]])

	# Run A to completion of TELEGRAPH+STRIKE (69 ticks), then keep stepping B until retry acquires token.
	var b_acquired_after_release: bool = false
	for _t in range(120):
		if ag_a.get_state() != DummyThreatAgent.State.IDLE:
			ag_a.step(DT)
			if ag_a.get_strikes_executed() >= 1 and ag_a.get_state() == DummyThreatAgent.State.PURSUE:
				ag_a.deactivate()
		ag_b.step(DT)
		pool.tick(DT)
		if ag_b.get_state() == DummyThreatAgent.State.TELEGRAPH:
			b_acquired_after_release = true
			break

	_check("S8.2.7_denied_agent_retries_and_acquires_token", b_acquired_after_release and granted_cnt[0] >= 2, "b_state=%d grants=%d" % [ag_b.get_state(), granted_cnt[0]])

	ag_a.deactivate()
	ag_b.deactivate()
	_safe_free(pool)
	_safe_free(c)


func _test_s8_2_token_refresh_across_ttl() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 1.0)
	var provider := ShimTokenProvider.new(pool)
	var target := Node3D.new()
	c.add_child(target)

	var expired_cnt := [0]
	pool.token_released.connect(func(_id, reason):
		if String(reason).to_upper() == "EXPIRED":
			expired_cnt[0] += 1
	)

	var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_ttl", Vector3(1.5, 0.0, 0.0))
	var ag := d.get_agent()
	ag.setup(d, provider, pool)
	ag.activate(target)

	# 1 tick -> REQUEST_TOKEN, 1 tick -> TELEGRAPH, 54 ticks -> STRIKE, 15 ticks -> PURSUE (total 71 ticks; 69 ticks = 1.15s > 1.0s ttl).
	for _t in range(71):
		ag.step(DT)
		pool.tick(DT)

	var ok_refresh: bool = (
		expired_cnt[0] == 0
		and ag.get_strikes_executed() == 1
		and ag.get_state() == DummyThreatAgent.State.PURSUE
		and pool.get_active_count() == 0
	)
	_check("S8.2.8_token_refresh_across_1_15s_zero_expired", ok_refresh, "expired=%d strikes=%d state=%d active=%d" % [expired_cnt[0], ag.get_strikes_executed(), ag.get_state(), pool.get_active_count()])

	ag.deactivate()
	_safe_free(pool)
	_safe_free(c)


func _test_s8_2_token_expiry_frozen_holder() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 1.0)
	var provider := ShimTokenProvider.new(pool)
	var target := Node3D.new()
	c.add_child(target)

	var expired_cnt := [0]
	var expired_tick := [-1]
	var tick_box := [0]
	pool.token_released.connect(func(_id, reason):
		if String(reason).to_upper() == "EXPIRED":
			expired_cnt[0] += 1
			if expired_tick[0] == -1:
				expired_tick[0] = tick_box[0]
	)

	var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_freeze", Vector3(1.5, 0.0, 0.0))
	var ag := d.get_agent()
	ag.setup(d, provider, pool)
	ag.activate(target)

	# Enter TELEGRAPH (tick 0 -> REQUEST_TOKEN, tick 1 -> TELEGRAPH).
	ag.step(DT)
	ag.step(DT)
	var in_telegraph: bool = (ag.get_state() == DummyThreatAgent.State.TELEGRAPH and pool.has_token(d))

	# Freeze holder: advance pool only for 65 ticks.
	for t in range(1, 66):
		tick_box[0] = t
		pool.tick(DT)

	var ok_expiry: bool = in_telegraph and expired_cnt[0] == 1 and expired_tick[0] >= 59 and expired_tick[0] <= 61
	_check("S8.2.9_frozen_holder_expires_once_at_ttl", ok_expiry, "cnt=%d tick=%d" % [expired_cnt[0], expired_tick[0]])

	# Unfreeze holder: next step must abort TELEGRAPH -> PURSUE with 0 strikes.
	ag.step(DT)
	var ok_abort: bool = (ag.get_state() == DummyThreatAgent.State.PURSUE and ag.get_strikes_executed() == 0)
	_check("S8.2.10_unfrozen_holder_aborts_to_pursue_zero_strikes", ok_abort, "state=%d strikes=%d" % [ag.get_state(), ag.get_strikes_executed()])

	ag.deactivate()
	_safe_free(pool)
	_safe_free(c)


func _test_s8_2_stagger_in_telegraph_releases_same_tick() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 2.0)
	var provider := ShimTokenProvider.new(pool)
	var flt := _make_filter(c)
	var target := Node3D.new()
	c.add_child(target)

	var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_stag_tel", Vector3(1.5, 0.0, 0.0))
	var ag := d.get_agent()
	ag.setup(d, provider, pool)
	ag.activate(target)
	ag.step(DT)
	ag.step(DT)

	var was_telegraph: bool = (ag.get_state() == DummyThreatAgent.State.TELEGRAPH and pool.has_token(d))
	_apply_pkt(d.get_combat_target(), _make_packet(10.0, 0.4, Vector3(2.0, 0.0, 0.0)), flt)

	var ok: bool = (
		was_telegraph
		and ag.get_state() == DummyThreatAgent.State.STAGGER
		and not pool.has_token(d)
		and pool.get_active_count() == 0
		and ag.get_strikes_executed() == 0
	)
	_check("S8.2.11_stagger_in_telegraph_releases_token_same_tick", ok, "state=%d has=%s strikes=%d" % [ag.get_state(), str(pool.has_token(d)), ag.get_strikes_executed()])

	ag.deactivate()
	_safe_free(flt)
	_safe_free(pool)
	_safe_free(c)


func _test_s8_2_defeat_releases_token_once() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 2.0)
	var provider := ShimTokenProvider.new(pool)
	var flt := _make_filter(c)
	var target := Node3D.new()
	c.add_child(target)

	var release_cnt := [0]
	pool.token_released.connect(func(_id, _reason): release_cnt[0] += 1)

	var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_def_rel", Vector3(1.5, 0.0, 0.0))
	var ag := d.get_agent()
	ag.setup(d, provider, pool)
	ag.activate(target)
	ag.step(DT)
	ag.step(DT)

	_apply_pkt(d.get_combat_target(), _make_packet(200.0, 0.4, Vector3.ZERO), flt)
	_apply_pkt(d.get_combat_target(), _make_packet(50.0, 0.4, Vector3.ZERO), flt)

	var ok: bool = (
		ag.get_state() == DummyThreatAgent.State.DEFEAT
		and not pool.has_token(d)
		and release_cnt[0] == 1
	)
	_check("S8.2.12_defeat_releases_token_once", ok, "state=%d releases=%d" % [ag.get_state(), release_cnt[0]])

	_safe_free(flt)
	_safe_free(pool)
	_safe_free(c)


func _test_s8_2_freed_holder_and_target_resilience() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 0.5)
	var provider := ShimTokenProvider.new(pool)
	var target := Node3D.new()
	c.add_child(target)

	# 1. Free a bare holder directly on AttackTokenPool while holding token.
	var bare_holder := Node3D.new()
	c.add_child(bare_holder)
	var granted_bare: bool = pool.request_token(bare_holder)
	c.remove_child(bare_holder)
	bare_holder.free()
	for _t in range(35):
		pool.tick(DT)

	# 2. Free a CombatDummy holder mid-TELEGRAPH, then verify B can acquire token.
	var a := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_free_a", Vector3(1.5, 0.0, 0.0))
	var ag_a := a.get_agent()
	ag_a.setup(a, provider, pool)
	ag_a.activate(target)
	ag_a.step(DT)
	ag_a.step(DT)
	c.remove_child(a)
	a.free()
	pool.tick(DT)

	var b := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_free_b", Vector3(1.5, 0.0, 0.0))
	var ag_b := b.get_agent()
	ag_b.setup(b, provider, pool)
	ag_b.activate(target)
	ag_b.step(DT)
	ag_b.step(DT)
	var b_got_token: bool = (ag_b.get_state() == DummyThreatAgent.State.TELEGRAPH and pool.has_token(b))

	# 3. Free active target while B is running -> next step deactivates B cleanly.
	c.remove_child(target)
	target.free()
	ag_b.step(DT)
	var b_deactivated_cleanly: bool = (ag_b.get_state() == DummyThreatAgent.State.IDLE and not pool.has_token(b))

	_check("S8.2.13_freed_holder_and_target_resilience", granted_bare and b_got_token and b_deactivated_cleanly, "bare=%s b_tok=%s b_deact=%s" % [str(granted_bare), str(b_got_token), str(b_deactivated_cleanly)])

	_safe_free(pool)
	_safe_free(c)


# ---------------------------------------------------------------------------
# S8.3: FSM Edge Table, Strikes/Whiffs, Lethal, Stagger, Golden Trace
# ---------------------------------------------------------------------------

func _put_agent_in_state(ag: DummyThreatAgent, target_state: int) -> bool:
	if target_state == DummyThreatAgent.State.IDLE:
		return ag.get_state() == DummyThreatAgent.State.IDLE
	if not ag.try_transition(DummyThreatAgent.State.PURSUE):
		return false
	if target_state == DummyThreatAgent.State.PURSUE:
		return true
	if target_state == DummyThreatAgent.State.STAGGER:
		return ag.try_transition(DummyThreatAgent.State.STAGGER)
	if target_state == DummyThreatAgent.State.DEFEAT:
		return ag.try_transition(DummyThreatAgent.State.DEFEAT)
	if not ag.try_transition(DummyThreatAgent.State.REQUEST_TOKEN):
		return false
	if target_state == DummyThreatAgent.State.REQUEST_TOKEN:
		return true
	if not ag.try_transition(DummyThreatAgent.State.TELEGRAPH):
		return false
	if target_state == DummyThreatAgent.State.TELEGRAPH:
		return true
	if target_state == DummyThreatAgent.State.STRIKE:
		return ag.try_transition(DummyThreatAgent.State.STRIKE)
	return false


func _test_s8_3_valid_transitions() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 2.0)
	var provider := ShimTokenProvider.new(pool)

	var tested: int = 0
	var failures: Array[String] = []
	for from_s_v in DummyThreatAgent.VALID_TRANSITIONS.keys():
		var from_s: int = int(from_s_v)
		var allowed: Array = DummyThreatAgent.VALID_TRANSITIONS[from_s_v]
		for to_s_v in allowed:
			var to_s: int = int(to_s_v)
			tested += 1
			var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_val_%d_%d" % [from_s, to_s])
			var ag := d.get_agent()
			ag.setup(d, provider, pool)
			var reached: bool = _put_agent_in_state(ag, from_s)
			var changed := [0]
			var last_pair := [-1, -1]
			ag.state_changed.connect(func(o, n):
				changed[0] += 1
				last_pair[0] = o
				last_pair[1] = n
			)
			var ok: bool = reached and ag.try_transition(to_s)
			if not ok or ag.get_state() != to_s or changed[0] != 1 or last_pair[0] != from_s or last_pair[1] != to_s:
				failures.append("%d->%d" % [from_s, to_s])
			_safe_free(d)

	_check("S8.3.1_all_22_valid_transitions", tested == 22 and failures.is_empty(), "tested=%d failed=%s" % [tested, ", ".join(failures)])
	_safe_free(pool)
	_safe_free(c)


func _test_s8_3_invalid_transitions_rejected() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 2.0)
	var provider := ShimTokenProvider.new(pool)

	var all_states: Array[int] = [
		DummyThreatAgent.State.IDLE,
		DummyThreatAgent.State.PURSUE,
		DummyThreatAgent.State.REQUEST_TOKEN,
		DummyThreatAgent.State.TELEGRAPH,
		DummyThreatAgent.State.STRIKE,
		DummyThreatAgent.State.STAGGER,
		DummyThreatAgent.State.DEFEAT,
	]

	var rejected_tested: int = 0
	var failures: Array[String] = []
	for from_s in all_states:
		for to_s in all_states:
			if DummyThreatAgent.is_valid_transition(from_s, to_s):
				continue
			rejected_tested += 1
			var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_inv_%d_%d" % [from_s, to_s])
			var ag := d.get_agent()
			ag.setup(d, provider, pool)
			var reached: bool = _put_agent_in_state(ag, from_s)
			var rej_cnt := [0]
			var rej_pair := [-1, -1]
			var chg_cnt := [0]
			ag.transition_rejected.connect(func(f_s, t_s, _r):
				rej_cnt[0] += 1
				rej_pair[0] = f_s
				rej_pair[1] = t_s
			)
			ag.state_changed.connect(func(_o, _n): chg_cnt[0] += 1)
			var res: bool = ag.try_transition(to_s)
			if not reached or res or ag.get_state() != from_s or rej_cnt[0] != 1 or rej_pair[0] != from_s or rej_pair[1] != to_s or chg_cnt[0] != 0:
				failures.append("%d->%d" % [from_s, to_s])
			_safe_free(d)

	_check("S8.3.2_all_invalid_transitions_rejected", rejected_tested == 27 and failures.is_empty(), "tested=%d failed=%s" % [rejected_tested, ", ".join(failures)])
	_safe_free(pool)
	_safe_free(c)


func _test_s8_3_strike_once_and_whiff_out_of_range() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 2.0)
	var provider := ShimTokenProvider.new(pool)
	var target := Node3D.new()
	c.add_child(target)

	# Case A: In range -> strike_executed exactly once.
	var d_hit := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_hit", Vector3(1.5, 0.0, 0.0))
	var ag_hit := d_hit.get_agent()
	ag_hit.setup(d_hit, provider, pool)
	var exec_cnt := [0]
	var whiff_cnt := [0]
	ag_hit.strike_executed.connect(func(_id, _s, _imp): exec_cnt[0] += 1)
	ag_hit.strike_whiffed.connect(func(_id): whiff_cnt[0] += 1)
	ag_hit.activate(target)
	for _t in range(71):
		ag_hit.step(DT)
		pool.tick(DT)
	var ok_hit: bool = (exec_cnt[0] == 1 and whiff_cnt[0] == 0 and ag_hit.get_strikes_executed() == 1)
	ag_hit.deactivate()
	_safe_free(d_hit)

	# Case B: Target dodges out of range during TELEGRAPH -> strike_whiffed once, 0 executed.
	target.global_position = Vector3.ZERO
	var d_whiff := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_whiff", Vector3(1.5, 0.0, 0.0))
	var ag_whiff := d_whiff.get_agent()
	ag_whiff.setup(d_whiff, provider, pool)
	var exec_w := [0]
	var whiff_w := [0]
	ag_whiff.strike_executed.connect(func(_id, _s, _imp): exec_w[0] += 1)
	ag_whiff.strike_whiffed.connect(func(_id): whiff_w[0] += 1)
	ag_whiff.activate(target)
	ag_whiff.step(DT) # -> REQUEST_TOKEN
	ag_whiff.step(DT) # -> TELEGRAPH
	target.global_position = Vector3(10.0, 0.0, 0.0) # Out of strike_range + reacquire_margin (2.6m)
	for _t in range(70):
		ag_whiff.step(DT)
		pool.tick(DT)
	var ok_whiff: bool = (exec_w[0] == 0 and whiff_w[0] == 1 and ag_whiff.get_strikes_executed() == 0)
	ag_whiff.deactivate()
	_safe_free(d_whiff)

	_check("S8.3.3_strike_once_and_whiff_out_of_range", ok_hit and ok_whiff, "hit=%s whiff=%s" % [str(ok_hit), str(ok_whiff)])
	_safe_free(pool)
	_safe_free(c)


func _test_s8_3_lethal_from_all_6_non_terminal_states() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 2.0)
	var provider := ShimTokenProvider.new(pool)
	var flt := _make_filter(c)
	var target := Node3D.new()
	c.add_child(target)

	var non_terminal: Array[int] = [
		DummyThreatAgent.State.IDLE,
		DummyThreatAgent.State.PURSUE,
		DummyThreatAgent.State.REQUEST_TOKEN,
		DummyThreatAgent.State.TELEGRAPH,
		DummyThreatAgent.State.STRIKE,
		DummyThreatAgent.State.STAGGER,
	]
	var failures: Array[String] = []
	for st in non_terminal:
		pool.clear()
		var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_leth_%d" % st, Vector3(1.5, 0.0, 0.0))
		var ag := d.get_agent()
		var ct := d.get_combat_target()
		ag.setup(d, provider, pool)
		if st == DummyThreatAgent.State.TELEGRAPH or st == DummyThreatAgent.State.STRIKE:
			pool.request_token(d)
		var reached: bool = _put_agent_in_state(ag, st)

		var died_cnt := [0]
		var defeated_cnt := [0]
		ct.died.connect(func(_eid): died_cnt[0] += 1)
		ag.defeated.connect(func(_aid): defeated_cnt[0] += 1)

		_apply_pkt(ct, _make_packet(200.0, 0.4, Vector3.ZERO), flt)
		var second_res: Variant = _apply_pkt(ct, _make_packet(25.0, 0.4, Vector3.ZERO), flt)
		var dead_second: bool = _is_damage_result_dead(second_res)

		var ok_state: bool = (
			reached
			and ag.get_state() == DummyThreatAgent.State.DEFEAT
			and not ct.is_alive()
			and not pool.has_token(d)
			and died_cnt[0] == 1
			and defeated_cnt[0] == 1
			and dead_second
		)
		if not ok_state:
			failures.append("state_%d(cur=%d,died=%d,def=%d,dead2=%s)" % [st, ag.get_state(), died_cnt[0], defeated_cnt[0], str(dead_second)])
		_safe_free(d)

	_check("S8.3.4_lethal_from_all_6_non_terminal_states", failures.is_empty(), ", ".join(failures))
	_safe_free(flt)
	_safe_free(pool)
	_safe_free(c)


func _test_s8_3_stagger_rehit_extends_without_transition() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 2.0)
	var provider := ShimTokenProvider.new(pool)
	var flt := _make_filter(c)
	var target := Node3D.new()
	c.add_child(target)

	var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_stag_ext", Vector3(5.0, 0.0, 0.0))
	var ag := d.get_agent()
	ag.setup(d, provider, pool)
	ag.activate(target)

	var transitions := [0]
	ag.state_changed.connect(func(_o, _n): transitions[0] += 1)

	# First hit: 0.4s stagger (24 ticks).
	_apply_pkt(d.get_combat_target(), _make_packet(10.0, 0.4, Vector3.ZERO), flt)
	var entered_ok: bool = (ag.get_state() == DummyThreatAgent.State.STAGGER and transitions[0] == 1)

	# Step 12 ticks (0.2s elapsed, 0.2s left).
	for _t in range(12):
		ag.step(DT)
	var still_mid: bool = (ag.get_state() == DummyThreatAgent.State.STAGGER)

	# Re-hit with 0.4s -> extends remaining to 0.4s (24 more ticks), ZERO extra transition.
	_apply_pkt(d.get_combat_target(), _make_packet(10.0, 0.4, Vector3.ZERO), flt)
	var no_extra_trans: bool = (ag.get_state() == DummyThreatAgent.State.STAGGER and transitions[0] == 1)

	# Step 15 more ticks (27 total > original 24) -> still STAGGER.
	for _t in range(15):
		ag.step(DT)
	var still_extended: bool = (ag.get_state() == DummyThreatAgent.State.STAGGER)

	# Step 9 more ticks (36 total = 12 + 24) -> exits STAGGER to PURSUE.
	for _t in range(9):
		ag.step(DT)
	var exited_pursue: bool = (ag.get_state() == DummyThreatAgent.State.PURSUE and transitions[0] == 2)

	_check(
		"S8.3.5_stagger_rehit_extends_timer_no_extra_transition",
		entered_ok and still_mid and no_extra_trans and still_extended and exited_pursue,
		"ent=%s mid=%s no_ext=%s ext=%s exit=%s trans=%d" % [str(entered_ok), str(still_mid), str(no_extra_trans), str(still_extended), str(exited_pursue), transitions[0]]
	)

	ag.deactivate()
	_safe_free(flt)
	_safe_free(pool)
	_safe_free(c)


func _test_s8_3_deactivate_emits_zero_strikes() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 2.0)
	var provider := ShimTokenProvider.new(pool)
	var target := Node3D.new()
	c.add_child(target)

	var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_deact", Vector3(1.5, 0.0, 0.0))
	var ag := d.get_agent()
	ag.setup(d, provider, pool)
	var strikes := [0]
	var whiffs := [0]
	ag.strike_executed.connect(func(_id, _s, _imp): strikes[0] += 1)
	ag.strike_whiffed.connect(func(_id): whiffs[0] += 1)

	ag.activate(target)
	ag.step(DT) # REQUEST_TOKEN
	ag.step(DT) # TELEGRAPH
	ag.deactivate()

	for _t in range(120):
		ag.step(DT)
		pool.tick(DT)

	var ok: bool = (
		ag.get_state() == DummyThreatAgent.State.IDLE
		and not pool.has_token(d)
		and strikes[0] == 0
		and whiffs[0] == 0
	)
	_check("S8.3.6_deactivate_emits_zero_strikes", ok, "state=%d strikes=%d whiffs=%d" % [ag.get_state(), strikes[0], whiffs[0]])

	_safe_free(pool)
	_safe_free(c)


func _run_golden_trace() -> Dictionary:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 2.0)
	var provider := ShimTokenProvider.new(pool)
	var target := Node3D.new()
	c.add_child(target)
	target.global_position = Vector3.ZERO

	var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_golden", Vector3(8.0, 0.0, 0.0))
	var ag := d.get_agent()
	ag.setup(d, provider, pool)
	ag.activate(target)

	var tick_req: int = -1
	var tick_tel: int = -1
	var tick_str: int = -1
	var tick_ret: int = -1
	var trace: Array[String] = []

	for tick in range(199):
		ag.step(DT)
		pool.tick(DT)
		var st: int = ag.get_state()
		trace.append("%d:%d:%.4f:%d" % [tick, st, d.global_position.x, ag.get_strikes_executed()])
		if tick_req == -1 and st == DummyThreatAgent.State.REQUEST_TOKEN:
			tick_req = tick
		if tick_tel == -1 and st == DummyThreatAgent.State.TELEGRAPH:
			tick_tel = tick
		if tick_str == -1 and st == DummyThreatAgent.State.STRIKE:
			tick_str = tick
		if tick_str != -1 and tick_ret == -1 and st == DummyThreatAgent.State.PURSUE:
			tick_ret = tick

	var strikes: int = ag.get_strikes_executed()
	var active_after: int = pool.get_active_count()
	ag.deactivate()
	_safe_free(pool)
	_safe_free(c)

	return {
		"tick_req": tick_req,
		"tick_tel": tick_tel,
		"tick_str": tick_str,
		"tick_ret": tick_ret,
		"strikes": strikes,
		"active_after": active_after,
		"trace": trace,
	}


func _test_s8_3_deterministic_golden_trace() -> void:
	var run1: Dictionary = _run_golden_trace()
	var run2: Dictionary = _run_golden_trace()

	var ok_ticks: bool = (
		int(run1["tick_req"]) == 128
		and int(run1["tick_tel"]) == 129
		and int(run1["tick_str"]) == 183
		and int(run1["tick_ret"]) == 198
		and int(run1["strikes"]) == 1
		and int(run1["active_after"]) == 0
	)
	_check(
		"S8.3.7a_golden_trace_exact_ticks",
		ok_ticks,
		"req=%d tel=%d str=%d ret=%d strikes=%d active=%d" % [
			int(run1["tick_req"]),
			int(run1["tick_tel"]),
			int(run1["tick_str"]),
			int(run1["tick_ret"]),
			int(run1["strikes"]),
			int(run1["active_after"]),
		]
	)
	_check("S8.3.7b_golden_trace_identical_across_2_runs", run1["trace"] == run2["trace"], "run1 and run2 trace diverged")

	var golden_path := "res://tests/golden/agent_fsm_trace.json"
	if ok_ticks and not FileAccess.file_exists(golden_path):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/golden"))
		var wf := FileAccess.open(golden_path, FileAccess.WRITE)
		if wf != null:
			wf.store_string(JSON.stringify({"ticks": run1["trace"]}, "\t") + "\n")
			wf.close()
	var frozen_match := false
	if FileAccess.file_exists(golden_path):
		var rf := FileAccess.open(golden_path, FileAccess.READ)
		if rf != null:
			var parsed: Variant = JSON.parse_string(rf.get_as_text())
			rf.close()
			if parsed is Dictionary and parsed.has("ticks"):
				frozen_match = (parsed["ticks"] == run1["trace"])
	_check("S8.3.7c_golden_trace_matches_frozen_json", frozen_match, golden_path)
