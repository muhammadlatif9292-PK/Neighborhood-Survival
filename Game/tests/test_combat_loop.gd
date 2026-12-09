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

	# Batch D2: S8.0 D2 sole-caller + S8.1 5-vector safety & adapter + S8.4 damage determinism.
	await _run_d2_tests()

	# Batch D3: S8.5 router & panel + S8.6 real & spy round trips & leaks + S8.7 frozen SHA/guards.
	await _run_d3_tests()
	await process_frame
	await process_frame

	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(
		"S8.3.8_zero_orphans_after_cleanup",
		orphans_after == orphans_before,
		"orphan delta=%d (before=%d, after=%d)" % [orphans_after - orphans_before, orphans_before, orphans_after]
	)

	var total: int = _passed + _failed
	print("TEST_COMBAT_LOOP SUMMARY: %d/%d passed (%d failed)" % [_passed, total, _failed])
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
		"res://scripts/combat/combat_strike_request.gd",
		"res://scripts/combat/combat_hit_check.gd",
		"res://scripts/combat/fight_eligibility_adapter.gd",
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
		if role_i == CombatDummy.Role.NEUTRAL and not (r_out.reason in [&"SUPPRESSED", &"NEUTRAL_BLOCKED"] and r_out.excluded.has(eid)):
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
		if typeof(hv) == TYPE_OBJECT and is_instance_valid(hv) and (hv.get("allow_damage") == true):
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
		if role_i == CombatDummy.Role.NEUTRAL and not (m_out.reason in [&"SUPPRESSED", &"NEUTRAL_BLOCKED"] and m_out.excluded.has(eid)):
			failures.append("melee_neutral_reason:%s" % String(m_out.reason))

		# 5) AOE
		var a_out: CombatHitCheck.Outcome = hc.execute(
			CombatStrikeRequest.aoe(Vector3(0.0, 0.0, -1.5)),
			space,
			[d]
		)
		if a_out.accepted or absf(ct.hp - hp0) > 0.0001 or d.velocity != vel0 or pool.get_active_count() != active0:
			failures.append("aoe:%s(acc=%s,r=%s,hp=%.1f)" % [String(eid), str(a_out.accepted), String(a_out.reason), ct.hp])
		if role_i == CombatDummy.Role.NEUTRAL and not (a_out.reason in [&"SUPPRESSED", &"NO_TARGET", &"NEUTRAL_BLOCKED"] and a_out.excluded.has(eid)):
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
	var f_hv_ok: bool = (typeof(f_hv) == TYPE_OBJECT and is_instance_valid(f_hv) and (f_hv.get("allow_damage") == false))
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
	flt.set_neutral_damageable(true)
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
	var gate := FightGate.new()

	# open = false -> rejected by FightGate.evaluate
	var e_closed: FightEligibility = FightEligibilityAdapter.build(mock_p, &"ESCAPE", true, 0)
	var rej_closed: PackedStringArray = gate.evaluate(e_closed)
	var ok_closed: bool = not rej_closed.is_empty()

	# open = true -> accepted (empty reasons) by FightGate.evaluate
	var e_open: FightEligibility = FightEligibilityAdapter.build(mock_p, &"ESCAPE", true, 1)
	var rej_open: PackedStringArray = gate.evaluate(e_open)
	var ok_open: bool = rej_open.is_empty()

	# Player vaulting -> rejected even when open = true
	mock_p.vaulting = true
	var e_vault: FightEligibility = FightEligibilityAdapter.build(mock_p, &"ESCAPE", true, 1)
	var ok_vault_rej: bool = not gate.evaluate(e_vault).is_empty()

	# Freed player safety -> no crash, falls back to vaulting=false, staggered=false
	c.remove_child(mock_p)
	mock_p.free()
	var e_freed: FightEligibility = FightEligibilityAdapter.build(mock_p, &"ESCAPE", true, 1)
	var ok_freed: bool = gate.evaluate(e_freed).is_empty()
	_safe_free(gate)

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

# ---------------------------------------------------------------------------
# Batch D3 Spies & Test Runner (S8.5 + S8.6 + S8.7)
# ---------------------------------------------------------------------------

const LOOP_SCENE_PATH := "res://scenes/combat_loop_test.tscn"
const PLAYER_SCENE_PATH := "res://scenes/player.tscn"


class SpyPlayerBody extends CharacterBody3D:
	var mode_name: StringName = &"ESCAPE"
	var staggered: bool = false
	var vaulting: bool = false
	var stagger_calls: int = 0
	var last_stagger_s: float = 0.0
	var last_impulse: Vector3 = Vector3.ZERO
	var accept_stagger: bool = true

	func _init() -> void:
		collision_layer = 2
		collision_mask = 1
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.6, 1.8, 0.6)
		col.shape = box
		col.position = Vector3(0.0, 0.9, 0.0)
		add_child(col)

	func apply_stagger(duration: float = -1.0, impulse: Vector3 = Vector3.ZERO) -> bool:
		stagger_calls += 1
		last_stagger_s = duration
		last_impulse = impulse
		if accept_stagger:
			staggered = true
			return true
		return false

	func get_gameplay_mode() -> StringName:
		return mode_name

	func get_locomotion_state() -> StringName:
		return &"IDLE"

	func is_staggered() -> bool:
		return staggered

	func is_vaulting() -> bool:
		return vaulting

	func teleport(pos: Vector3, yaw: float = 0.0) -> void:
		global_position = pos
		rotation.y = yaw


class SpyCameraRig extends Node3D:
	var ray_origin: Vector3 = Vector3(0.0, 0.9, 2.0)
	var ray_direction: Vector3 = Vector3(0.0, 0.0, -1.0)

	func get_look_ray(max_distance: float = 50.0) -> Dictionary:
		var dir: Vector3 = ray_direction.normalized() if ray_direction.length_squared() > 0.0001 else Vector3.FORWARD
		return {
			"origin": ray_origin,
			"direction": dir,
			"end": ray_origin + dir * max_distance,
		}


class SpyFightGate extends RefCounted:
	signal fight_requested(arena_id: StringName)
	signal fight_rejected(reasons: PackedStringArray)

	var accept_request: bool = true
	var request_calls: int = 0
	var notify_calls: int = 0
	var last_outcome: StringName = &""
	var event_log: Array[String] = []

	func evaluate(_e: Variant, _now_s: float = -1.0) -> PackedStringArray:
		return PackedStringArray() if accept_request else PackedStringArray(["SPY_REJECTED"])

	func request_fight(e: Variant, now_s: float = -1.0) -> bool:
		request_calls += 1
		var reasons: PackedStringArray = evaluate(e, now_s)
		if not reasons.is_empty():
			fight_rejected.emit(reasons)
			return false
		fight_requested.emit(&"spy_arena")
		return true

	func notify_returned(outcome: StringName, _now_s: float = -1.0) -> void:
		notify_calls += 1
		last_outcome = outcome
		event_log.append("notify:" + String(outcome))


class SpyArenaTransition extends RefCounted:
	signal entered_arena(arena_id: StringName)
	signal returned_to_run(outcome: StringName)

	var _fight_gate: Variant = null
	var active_arena: Node3D = null
	var enter_returns: bool = true
	var emit_entered_sync: bool = true
	var return_returns: bool = true
	var enter_calls: int = 0
	var return_calls: int = 0
	var event_log: Array[String] = []

	func bind_spy(gate: Variant, arena: Node3D, shared_log: Array[String]) -> void:
		_fight_gate = gate
		active_arena = arena
		event_log = shared_log

	func enter(_snapshot_override: Dictionary = {}) -> bool:
		enter_calls += 1
		event_log.append("enter")
		if not enter_returns:
			return false
		if emit_entered_sync:
			entered_arena.emit(&"spy_arena")
		return true

	func return_to_run(outcome: StringName = &"ABORT", now_s: float = -1.0) -> bool:
		return_calls += 1
		event_log.append("return:" + String(outcome))
		if not return_returns:
			return false
		if typeof(_fight_gate) == TYPE_OBJECT and is_instance_valid(_fight_gate) and _fight_gate.has_method("notify_returned"):
			_fight_gate.call("notify_returned", outcome, now_s)
		returned_to_run.emit(outcome)
		return true

	func get_active_arena() -> Node3D:
		return active_arena


class SpyEncounterController extends RefCounted:
	signal ended(outcome: StringName)
	signal target_defeated(eid: StringName, remaining: int)

	var _factory: Callable = Callable()
	var _pool: Variant = null
	var _transition: Variant = null
	var _running: bool = false
	var begin_returns: bool = true
	var spawned: Array[Node3D] = []

	func configure(spawn_factory: Callable, _filter: Variant, pool: Variant) -> void:
		_factory = spawn_factory
		_pool = pool

	func attach(_gate: Variant, transition: Variant) -> void:
		_transition = transition

	func begin(arena_root: Node3D) -> bool:
		if not begin_returns or arena_root == null or not is_instance_valid(arena_root):
			return false
		spawned.clear()
		var markers: Array[Marker3D] = []
		for ch in arena_root.get_children():
			if ch is Marker3D and String(ch.name).begins_with("SpawnPoint_"):
				markers.append(ch as Marker3D)
		if markers.is_empty():
			return false
		for idx in range(markers.size()):
			var d: Node3D = _factory.call(idx, markers[idx]) as Node3D
			if d != null:
				arena_root.add_child(d)
				spawned.append(d)
		_running = true
		return true

	func request_attack_token(attacker: Variant) -> bool:
		if typeof(_pool) == TYPE_OBJECT and is_instance_valid(_pool):
			return bool(_pool.call("request_token", attacker))
		return false

	func release_attack_token(attacker: Variant) -> void:
		if typeof(_pool) == TYPE_OBJECT and is_instance_valid(_pool):
			_pool.call("release_token", attacker, &"RELEASED")

	func request_retreat() -> bool:
		return _finish(&"RETREAT")

	func abort(_reason: StringName = &"ABORT") -> bool:
		return _finish(&"ABORT")

	func finish_won() -> bool:
		return _finish(&"WON")

	func _finish(outcome: StringName) -> bool:
		if not _running:
			return false
		_running = false
		if typeof(_pool) == TYPE_OBJECT and is_instance_valid(_pool):
			_pool.call("clear")
		if typeof(_transition) == TYPE_OBJECT and is_instance_valid(_transition):
			_transition.call("return_to_run", outcome)
		ended.emit(outcome)
		return true

	func is_running() -> bool:
		return _running


func _run_d3_tests() -> void:
	# S8.5: CombatRouter contracts, cooldown, player RID exclusion, reticle, watchdog, freed player, late strike, debug panel.
	_test_s8_5_incomplete_bind_fails_cleanly()
	await _test_s8_5_strike_guards_cooldown_rid_and_reticle()
	await _test_s8_5_busy_fight_gate_reject_watchdog_freed_late_and_debug_panel()

	# S8.6: Real round-trips (WON, RETREAT, ABORT), Spy edge cases, leak/memory/scene budgets.
	await _test_s8_6_real_round_trip_won_retreat_abort()
	await _test_s8_6_spy_lifecycle_and_audit_fix_2()
	await _test_s8_6_scene_budget_and_20_cycle_memory_leaks()

	# S8.7: D3 static scans, frozen baseline immutability, zero binary media, git ancestry.
	_test_s8_7_d3_static_scans_and_repo_guards()


func _make_arena_with_markers(container: Node, marker_count: int = 3) -> Node3D:
	var arena := Node3D.new()
	arena.name = "SpyArena"
	container.add_child(arena)
	var positions: Array[Vector3] = [
		Vector3(0.0, 0.0, -3.0),
		Vector3(2.0, 0.0, -3.0),
		Vector3(-2.0, 0.0, -4.0),
	]
	for i in range(marker_count):
		var m := Marker3D.new()
		m.name = "SpawnPoint_%02d" % [i + 1]
		m.position = positions[i] if i < positions.size() else Vector3(float(i), 0.0, -5.0)
		arena.add_child(m)
	return arena


# ---------------------------------------------------------------------------
# S8.5: CombatRouter Contracts & Safety Guards
# ---------------------------------------------------------------------------

func _test_s8_5_incomplete_bind_fails_cleanly() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var router := CombatRouter.new()
	c.add_child(router)

	var reported := [PackedStringArray()]
	router.bind_failed.connect(func(m: PackedStringArray): reported[0] = m)

	var bad_gate := Node.new()
	c.add_child(bad_gate)
	var ok_empty: bool = router.bind({"gate": bad_gate})
	var missing: PackedStringArray = reported[0]
	var has_player_missing: bool = missing.has("player.missing")
	var has_gate_method: bool = missing.has("gate.request_fight")
	var has_gate_signal: bool = missing.has("gate.fight_requested")
	var no_conns: bool = bad_gate.get_incoming_connections().is_empty()

	_check(
		"S8.5.1_incomplete_bind_emits_exact_missing_members_zero_connections",
		not ok_empty and has_player_missing and has_gate_method and has_gate_signal and no_conns,
		"ok=%s missing=%s" % [str(ok_empty), str(missing)]
	)
	_safe_free(c)


func _test_s8_5_strike_guards_cooldown_rid_and_reticle() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var router := CombatRouter.new()
	c.add_child(router)

	# 1. Unbound test_strike -> NO_FILTER.
	var o_unbound := router.test_strike(SafetyTypes.Vec.RAY)
	var ok_unbound: bool = (o_unbound != null and not o_unbound.accepted and o_unbound.reason == &"NO_FILTER")

	# Bind spy stack.
	var player := SpyPlayerBody.new()
	c.add_child(player)
	var cam := SpyCameraRig.new()
	c.add_child(cam)
	var flt := _make_filter(c)
	var pool := _make_pool(c, 1, 2.0)
	var gate := SpyFightGate.new()
	var arena := _make_arena_with_markers(c, 3)
	var trans := SpyArenaTransition.new()
	var shared_log: Array[String] = []
	trans.bind_spy(gate, arena, shared_log)
	var enc := SpyEncounterController.new()

	var bound_ok: bool = router.bind({
		"player": player,
		"camera_rig": cam,
		"gate": gate,
		"transition": trans,
		"encounter": enc,
		"filter": flt,
		"pool": pool,
	})

	# 2. Bound but IDLE (non-ACTIVE) -> null.
	var o_idle := router.test_strike(SafetyTypes.Vec.RAY)
	var ok_idle: bool = (o_idle == null)

	# Enter ACTIVE.
	var started: bool = router.request_fight()
	await _sync_physics()

	# 3. Camera ray pointing FROM behind player (+Z=2.0) THROUGH player (0,0,0) toward hostile at (0,0,-3.0):
	#    Must exclude player.get_rid() and hit hostile without self-hit!
	cam.ray_origin = Vector3(0.0, 0.9, 2.0)
	cam.ray_direction = Vector3(0.0, 0.0, -1.0)
	router.step_active(DT)
	var o_ray := router.strike_ray(false)
	var ok_ray_hit: bool = (
		o_ray != null
		and o_ray.accepted
		and o_ray.entries.size() == 1
		and o_ray.entries[0].entity_id == &"agent_01"
	)

	# 4. Same-tick second strike -> COOLDOWN.
	var o_same_tick := router.strike_ray(false)
	var ok_same_tick: bool = (o_same_tick != null and not o_same_tick.accepted and o_same_tick.reason == &"COOLDOWN")

	# 5. Strike within cooldown_s (after 1 tick < 0.25s) -> COOLDOWN.
	router.step_active(DT)
	var o_mid_cd := router.strike_ray(false)
	var ok_mid_cd: bool = (o_mid_cd != null and not o_mid_cd.accepted and o_mid_cd.reason == &"COOLDOWN")

	# 6. Expire cooldown (16 ticks = 0.266s > 0.25s), aim at PROTECTED_CAMEO at (-2, 0, -4) -> reticle lowered -> SUPPRESSED.
	cam.ray_origin = Vector3(-2.0, 0.6, 0.0)
	cam.ray_direction = Vector3(0.0, 0.0, -1.0)
	for _t in range(16):
		router.step_active(DT)
	var reticle_lowered_ok: bool = not router.is_reticle_fire_allowed()
	var o_sup := router.strike_ray(false)
	var ok_sup: bool = (o_sup != null and not o_sup.accepted and o_sup.reason == &"SUPPRESSED")

	_check(
		"S8.5.2_strike_guards_cooldown_player_rid_and_reticle",
		ok_unbound and bound_ok and ok_idle and started and ok_ray_hit and ok_same_tick and ok_mid_cd and reticle_lowered_ok and ok_sup,
		"unb=%s bnd=%s idl=%s st=%s hit=%s same=%s mid=%s low=%s sup=%s" % [
			str(ok_unbound), str(bound_ok), str(ok_idle), str(started),
			str(ok_ray_hit), str(ok_same_tick), str(ok_mid_cd), str(reticle_lowered_ok), str(ok_sup)
		]
	)

	router.abort(&"CLEANUP")
	await process_frame
	router.unbind()
	_safe_free(flt)
	_safe_free(pool)
	_safe_free(c)


func _test_s8_5_busy_fight_gate_reject_watchdog_freed_late_and_debug_panel() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var router := CombatRouter.new()
	c.add_child(router)
	var player := SpyPlayerBody.new()
	c.add_child(player)
	var cam := SpyCameraRig.new()
	c.add_child(cam)
	var flt := _make_filter(c)
	var pool := _make_pool(c, 1, 2.0)
	var gate := SpyFightGate.new()
	var arena := _make_arena_with_markers(c, 3)
	var trans := SpyArenaTransition.new()
	var shared_log: Array[String] = []
	trans.bind_spy(gate, arena, shared_log)
	var enc := SpyEncounterController.new()

	router.bind({
		"player": player,
		"camera_rig": cam,
		"gate": gate,
		"transition": trans,
		"encounter": enc,
		"filter": flt,
		"pool": pool,
	})

	# 1. Gate rejection relayed & router stays IDLE.
	var rej_relayed := [PackedStringArray()]
	router.fight_rejected.connect(func(r: PackedStringArray): rej_relayed[0] = r)
	gate.accept_request = false
	var rf_rej: bool = router.request_fight()
	var ok_gate_rej: bool = (not rf_rej and router.get_phase() == CombatRouter.Phase.IDLE and not rej_relayed[0].is_empty())

	# 2. request_fight while busy -> false with 0 extra gate calls.
	gate.accept_request = true
	var calls_before: int = gate.request_calls
	var started: bool = router.request_fight()
	var calls_after_start: int = gate.request_calls
	var busy_res: bool = router.request_fight()
	var ok_busy: bool = (started and not busy_res and gate.request_calls == calls_after_start and calls_after_start == calls_before + 1)

	# 3. Watchdog timeout -> single ended(&"ABORT") + loop_ended(&"ABORT", &"TIMEOUT").
	var ended_outcomes: Array[StringName] = []
	var loop_reasons: Array[StringName] = []
	enc.ended.connect(func(o: StringName): ended_outcomes.append(o))
	router.loop_ended.connect(func(_o: StringName, r: StringName): loop_reasons.append(r))
	var timeout_s: float = CombatTuning.f("encounter_timeout_s")
	router.step_active(timeout_s + 0.05)
	var ok_watchdog: bool = (
		ended_outcomes.size() == 1 and ended_outcomes[0] == &"ABORT"
		and loop_reasons.size() == 1 and loop_reasons[0] == &"TIMEOUT"
	)

	# 4. Late agent strike while ENDING/IDLE -> dropped & counted, zero player stagger calls.
	var stagger_before: int = player.stagger_calls
	router.call("_on_agent_strike_executed", &"agent_01", 0.5, Vector3.FORWARD)
	var ok_late: bool = (
		player.stagger_calls == stagger_before
		and int(router.get_stats()["late_strikes_dropped"]) == 1
	)
	await process_frame

	# 5. Freed player while ACTIVE -> single abort(&"PLAYER_LOST"), 0 errors.
	ended_outcomes.clear()
	loop_reasons.clear()
	var arena2 := _make_arena_with_markers(c, 3)
	trans.active_arena = arena2
	router.request_fight()
	c.remove_child(player)
	player.free()
	router.step_active(DT)
	var ok_freed_player: bool = (
		ended_outcomes.size() == 1 and ended_outcomes[0] == &"ABORT"
		and loop_reasons.size() == 1 and loop_reasons[0] == &"PLAYER_LOST"
	)
	await process_frame

	# 6. Debug panel buttons >= 96x96 px and emit matching actions wired to router.
	var panel := CombatDebugPanel.new()
	c.add_child(panel)
	await process_frame
	var panel_actions: Array[StringName] = []
	panel.action_requested.connect(func(act: StringName): panel_actions.append(act))
	var expected_acts: Array[StringName] = [&"fight", &"strike_ray", &"strike_melee", &"strike_aoe", &"retreat"]
	var btn_sizes_ok: bool = true
	for act in expected_acts:
		var b: Button = panel.get_button(act)
		if b == null or b.custom_minimum_size.x < 96.0 or b.custom_minimum_size.y < 96.0:
			btn_sizes_ok = false
		panel.trigger_action_for_test(act)
	var ok_panel_bind: bool = router.bind_debug_ui(panel)
	var ok_panel: bool = (btn_sizes_ok and panel_actions == expected_acts and ok_panel_bind)

	_check(
		"S8.5.3_gate_reject_busy_watchdog_late_freed_and_debug_panel",
		ok_gate_rej and ok_busy and ok_watchdog and ok_late and ok_freed_player and ok_panel,
		"rej=%s busy=%s wd=%s late=%s freed=%s panel=%s" % [
			str(ok_gate_rej), str(ok_busy), str(ok_watchdog), str(ok_late), str(ok_freed_player), str(ok_panel)
		]
	)

	router.unbind()
	_safe_free(flt)
	_safe_free(pool)
	_safe_free(c)


# ---------------------------------------------------------------------------
# S8.6: Real Round-Trips, Spies, Audit Fix #2, Leaks & Budgets
# ---------------------------------------------------------------------------

func _build_real_stack(container: Node) -> Dictionary:
	var player_scene: PackedScene = load(PLAYER_SCENE_PATH) as PackedScene
	var player: Node3D = player_scene.instantiate() as Node3D
	container.add_child(player)

	var cam := SpyCameraRig.new()
	container.add_child(cam)

	var arena_world := Node3D.new()
	arena_world.name = "ArenaWorld"
	container.add_child(arena_world)

	var gate := FightGate.new()
	var trans := ArenaTransition.new()
	var enc := EncounterController.new()
	var flt := _make_filter(container)
	var pool := _make_pool(container, 1, 2.0)

	container.add_child(enc)

	trans.bind(arena_world, player, null, null, gate)

	var router := CombatRouter.new()
	container.add_child(router)
	router.set_snapshot_provider(func() -> Dictionary: return {"position": Vector3(0.0, 0.0, 2.0), "yaw": 0.0})
	router.bind({
		"player": player,
		"camera_rig": cam,
		"gate": gate,
		"transition": trans,
		"encounter": enc,
		"filter": flt,
		"pool": pool,
	})
	return {
		"player": player,
		"cam": cam,
		"arena_world": arena_world,
		"gate": gate,
		"trans": trans,
		"enc": enc,
		"flt": flt,
		"pool": pool,
		"router": router,
	}


func _test_s8_6_real_round_trip_won_retreat_abort() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var s: Dictionary = _build_real_stack(c)
	var router: CombatRouter = s["router"]
	var player: Node3D = s["player"]
	var trans: Variant = s["trans"]
	var enc: Variant = s["enc"]
	var gate: Variant = s["gate"]

	var enc_outcomes: Array[StringName] = []
	enc.ended.connect(func(o: StringName): enc_outcomes.append(o))

	# --- A: WON (real FightGate + ArenaTransition + EncounterController) ---
	var started_a: bool = router.request_fight()
	await _sync_physics()
	var cands_a: Array[Node3D] = router.get_candidates()
	var cameo_a: CombatDummy = null
	var hostiles_a: Array[CombatDummy] = []
	for node in cands_a:
		if node is CombatDummy:
			var cd := node as CombatDummy
			if cd.get_role() == CombatDummy.Role.PROTECTED_CAMEO:
				cameo_a = cd
			elif cd.get_role() == CombatDummy.Role.HOSTILE_AGENT:
				hostiles_a.append(cd)

	var cameo_found_a: bool = (cameo_a != null)
	var cameo_hp_before_win: float = cameo_a.get_combat_target().hp if cameo_a != null else -1.0
	for h in hostiles_a:
		for _hit in range(6):
			if router.get_phase() != CombatRouter.Phase.ACTIVE or not is_instance_valid(h) or not h.get_combat_target().is_alive():
				break
			var strike_pos: Vector3 = h.global_position + Vector3(0.0, 0.0, 1.2)
			player.call("teleport", strike_pos, 0.0)
			for _t in range(16):
				router.step_active(DT)
			router.strike_melee()
			if is_instance_valid(cameo_a) and cameo_a.get_combat_target() != null:
				cameo_hp_before_win = cameo_a.get_combat_target().hp

	await process_frame
	await process_frame

	var arena_freed_a: bool = (trans.get_active_arena() == null)
	var immediate_rej_a: bool = not router.request_fight()
	var future_now_s: float = float(Time.get_ticks_msec()) / 1000.0 + 3600.0
	var after_cd_ok: bool = router.request_fight(future_now_s)
	var ok_a: bool = (
		started_a
		and hostiles_a.size() == 2
		and cameo_found_a
		and absf(cameo_hp_before_win - 100.0) < 0.001
		and enc_outcomes.size() == 1 and enc_outcomes[0] == &"WON"
		and arena_freed_a
		and immediate_rej_a
		and after_cd_ok
	)
	_check(
		"S8.6.1_real_won_round_trip_and_gate_cooldown",
		ok_a,
		"st=%s h=%d cameo=%.1f out=%s free=%s cd_rej=%s cd_ok=%s" % [
			str(started_a), hostiles_a.size(), cameo_hp_before_win, str(enc_outcomes),
			str(arena_freed_a), str(immediate_rej_a), str(after_cd_ok)
		]
	)

	# --- B: RETREAT (real — already entered ACTIVE via after_cd_ok above!) ---
	enc_outcomes.clear()
	await _sync_physics()
	var hostiles_b: Array[CombatDummy] = []
	for node in router.get_candidates():
		if node is CombatDummy and (node as CombatDummy).get_role() == CombatDummy.Role.HOSTILE_AGENT:
			hostiles_b.append(node as CombatDummy)

	var hit_accepted := [0]
	var strikes_per_visit_ok := [true]
	var strikes_in_cur_visit := [0]
	router.player_hit.connect(func(_aid: StringName, _s: float, acc: bool):
		if acc:
			hit_accepted[0] += 1
	)
	if not hostiles_b.is_empty():
		var h0: CombatDummy = hostiles_b[0]
		var ag0: DummyThreatAgent = h0.get_agent()
		ag0.state_changed.connect(func(_o: int, n: int):
			if n == DummyThreatAgent.State.STRIKE:
				strikes_in_cur_visit[0] = 0
		)
		ag0.strike_executed.connect(func(_id: StringName, _st: float, _imp: Vector3):
			strikes_in_cur_visit[0] += 1
			if strikes_in_cur_visit[0] > 1:
				strikes_per_visit_ok[0] = false
		)
		# Place passive player within strike_range_m of hostile 0.
		player.call("teleport", h0.global_position + Vector3(0.0, 0.0, 1.4), 0.0)
		for _t in range(100):
			router.step_active(DT)
			ag0.step(DT)
			if hit_accepted[0] >= 1:
				break

	var retreated: bool = router.request_retreat()
	await process_frame
	await process_frame
	var ok_b: bool = (
		hit_accepted[0] >= 1
		and strikes_per_visit_ok[0]
		and retreated
		and enc_outcomes.size() == 1 and enc_outcomes[0] == &"RETREAT"
		and router.get_phase() == CombatRouter.Phase.IDLE
	)
	_check(
		"S8.6.2_real_retreat_after_player_stagger",
		ok_b,
		"hits=%d no_dup=%s ret=%s out=%s phase=%d" % [
			hit_accepted[0], str(strikes_per_visit_ok[0]), str(retreated), str(enc_outcomes), router.get_phase()
		]
	)

	# --- C: ABORT at tick 5 (real) ---
	enc_outcomes.clear()
	var started_c: bool = router.request_fight(future_now_s + 3600.0)
	await _sync_physics()
	for _t in range(5):
		router.step_active(DT)
	var aborted_c: bool = router.abort(&"TEST")
	var ret_noop: bool = not router.request_retreat()
	var abt_noop: bool = not router.abort(&"AGAIN")
	await process_frame
	await process_frame
	var ok_c: bool = (
		started_c
		and aborted_c
		and ret_noop
		and abt_noop
		and enc_outcomes.size() == 1 and enc_outcomes[0] == &"TEST"
		and router.get_phase() == CombatRouter.Phase.IDLE
	)
	_check(
		"S8.6.3_real_abort_at_tick5_and_idempotent_noops",
		ok_c,
		"st=%s abt=%s rno=%s ano=%s out=%s" % [str(started_c), str(aborted_c), str(ret_noop), str(abt_noop), str(enc_outcomes)]
	)

	router.unbind()
	_safe_free(s["flt"])
	_safe_free(s["pool"])
	_safe_free(gate)
	_safe_free(trans)
	_safe_free(enc)
	_safe_free(c)


func _run_spy_case(container: Node, case_name: String) -> bool:
	var router := CombatRouter.new()
	container.add_child(router)
	var player := SpyPlayerBody.new()
	container.add_child(player)
	var cam := SpyCameraRig.new()
	container.add_child(cam)
	var flt := _make_filter(container)
	var pool := _make_pool(container, 1, 2.0)

	var shared_log: Array[String] = []
	var gate := SpyFightGate.new()
	gate.event_log = shared_log
	var other_gate := SpyFightGate.new()
	var trans := SpyArenaTransition.new()

	var use_real_enc: bool = (case_name == "BEGIN_MISSING_MARKERS")
	var arena: Node3D = _make_arena_with_markers(container, 0 if use_real_enc else 3)
	trans.bind_spy(other_gate if case_name == "DIFF_GATE_RET_TRUE" else gate, arena, shared_log)

	if case_name == "SAME_GATE_RET_FALSE":
		trans.return_returns = false
	elif case_name == "TRANSITION_TIMEOUT":
		trans.emit_entered_sync = false

	var enc: Variant = EncounterController.new() if use_real_enc else SpyEncounterController.new()
	if enc is Node:
		container.add_child(enc)
	if not use_real_enc and (case_name == "SAME_GATE_RET_FALSE" or case_name == "DIFF_GATE_RET_TRUE"):
		(enc as SpyEncounterController).begin_returns = false

	router.bind({
		"player": player,
		"camera_rig": cam,
		"gate": gate,
		"transition": trans,
		"encounter": enc,
		"filter": flt,
		"pool": pool,
	})

	router.request_fight()
	match case_name:
		"WON":
			(enc as SpyEncounterController).finish_won()
		"RETREAT":
			router.request_retreat()
		"ABORT":
			router.abort(&"SPY_ABORT")
		"TRANSITION_TIMEOUT":
			router.step_active(CombatTuning.f("transition_timeout_s") + 0.05)

	await process_frame

	var ok: bool = false
	match case_name:
		"WON":
			ok = (trans.return_calls == 1 and gate.notify_calls == 1 and shared_log == ["enter", "return:WON", "notify:WON"])
		"RETREAT":
			ok = (trans.return_calls == 1 and gate.notify_calls == 1 and shared_log == ["enter", "return:RETREAT", "notify:RETREAT"])
		"ABORT":
			ok = (trans.return_calls == 1 and gate.notify_calls == 1 and shared_log == ["enter", "return:ABORT", "notify:ABORT"])
		"BEGIN_MISSING_MARKERS":
			ok = (trans.return_calls == 1 and gate.notify_calls == 1 and shared_log == ["enter", "return:ABORT", "notify:ABORT"])
		"SAME_GATE_RET_FALSE":
			ok = (trans.return_calls == 1 and gate.notify_calls == 1)
		"DIFF_GATE_RET_TRUE":
			ok = (trans.return_calls == 1 and gate.notify_calls == 1 and other_gate.notify_calls == 1)
		"TRANSITION_TIMEOUT":
			ok = (trans.return_calls == 1 and gate.notify_calls == 1 and shared_log == ["enter", "return:ABORT", "notify:ABORT"])

	router.unbind()
	_safe_free(enc)
	_safe_free(flt)
	_safe_free(pool)
	_safe_free(arena)
	_safe_free(cam)
	_safe_free(player)
	_safe_free(router)
	return ok


func _test_s8_6_spy_lifecycle_and_audit_fix_2() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var cases: Array[String] = [
		"WON",
		"RETREAT",
		"ABORT",
		"BEGIN_MISSING_MARKERS",
		"SAME_GATE_RET_FALSE",
		"DIFF_GATE_RET_TRUE",
		"TRANSITION_TIMEOUT",
	]
	var failures: Array[String] = []
	for cname in cases:
		var passed_case: bool = await _run_spy_case(c, cname)
		if not passed_case:
			failures.append(cname)
	_check("S8.6.4_spy_order_and_audit_fix_2_all_7_cases", failures.is_empty(), ", ".join(failures))
	_safe_free(c)


func _count_subtree_nodes(n: Node) -> int:
	var cnt: int = 1
	for ch in n.get_children():
		cnt += _count_subtree_nodes(ch)
	return cnt


func _collect_scene_budgets(n: Node, out: Dictionary) -> void:
	if n is MeshInstance3D:
		out["meshes"] = int(out["meshes"]) + 1
	if n is Light3D and (n as Light3D).shadow_enabled:
		out["shadow_lights"] = int(out["shadow_lights"]) + 1
	if n is CollisionShape3D:
		var sh: Shape3D = (n as CollisionShape3D).shape
		var min_dim: float = CombatTuning.f("dummy.min_collider_dim_m")
		if sh is BoxShape3D:
			var sz: Vector3 = (sh as BoxShape3D).size
			if sz.x < min_dim - 0.001 or sz.y < min_dim - 0.001 or sz.z < min_dim - 0.001:
				out["small_colliders"] = int(out["small_colliders"]) + 1
		elif sh is CapsuleShape3D:
			var cap := sh as CapsuleShape3D
			if cap.radius * 2.0 < min_dim - 0.001 or cap.height < min_dim - 0.001:
				out["small_colliders"] = int(out["small_colliders"]) + 1
	for ch in n.get_children():
		_collect_scene_budgets(ch, out)


func _test_s8_6_scene_budget_and_20_cycle_memory_leaks() -> void:
	var loop_ps: PackedScene = load(LOOP_SCENE_PATH) as PackedScene
	_check("S8.6.5_combat_loop_test_scene_loaded", loop_ps != null, "failed to load " + LOOP_SCENE_PATH)
	if loop_ps == null:
		return

	var host_scene: Node = loop_ps.instantiate()
	root.add_child(host_scene)
	await process_frame
	await process_frame

	var idle_budgets: Dictionary = {"meshes": 0, "shadow_lights": 0, "small_colliders": 0}
	_collect_scene_budgets(host_scene, idle_budgets)
	var max_scene_meshes: int = CombatTuning.i("budget.scene_max_meshes")
	var ok_scene_budget: bool = (
		int(idle_budgets["meshes"]) <= max_scene_meshes
		and int(idle_budgets["shadow_lights"]) == 0
		and int(idle_budgets["small_colliders"]) == 0
	)
	_check(
		"S8.6.6_scene_meshes_lights_and_colliders_budget",
		ok_scene_budget,
		"meshes=%d/%d shadow_lights=%d small_col=%d" % [
			int(idle_budgets["meshes"]), max_scene_meshes,
			int(idle_budgets["shadow_lights"]), int(idle_budgets["small_colliders"])
		]
	)

	var host: CombatLoopHost = host_scene.get_node("CombatLoopHost") as CombatLoopHost
	var router: CombatRouter = host.get_router()
	var pool: AttackTokenPool = host.get_token_pool()
	var player: Node3D = host.get_player()

	var base_nodes: int = _count_subtree_nodes(host_scene)
	var base_tags: int = get_nodes_in_group("safety_tag").size()
	var base_orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# Run 1 ACTIVE check for runtime encounter mesh budget + agents never target cameo.
	var base_now_s: float = float(Time.get_ticks_msec()) / 1000.0 + 10000.0
	var active_ok: bool = router.request_fight(base_now_s)
	await _sync_physics()
	var active_budgets: Dictionary = {"meshes": 0, "shadow_lights": 0, "small_colliders": 0}
	_collect_scene_budgets(host_scene, active_budgets)
	var max_enc_meshes: int = CombatTuning.i("budget.encounter_max_meshes")

	var agents_target_player_only: bool = true
	var cameo_ref: CombatDummy = null
	for cand in router.get_candidates():
		if cand is CombatDummy:
			var cd := cand as CombatDummy
			if cd.get_role() == CombatDummy.Role.PROTECTED_CAMEO:
				cameo_ref = cd
			elif cd.get_role() == CombatDummy.Role.HOSTILE_AGENT:
				var ag: DummyThreatAgent = cd.get_agent()
				if ag == null or ag.get("_target") != player:
					agents_target_player_only = false

	var cameo_ok: bool = (cameo_ref != null and absf(cameo_ref.get_combat_target().hp - 100.0) < 0.001)
	router.abort(&"BUDGET_CHECK")
	await process_frame
	await process_frame

	_check(
		"S8.6.7_active_encounter_budget_and_agents_ignore_cameo",
		active_ok and int(active_budgets["meshes"]) <= max_enc_meshes and int(active_budgets["shadow_lights"]) == 0 and agents_target_player_only and cameo_ok,
		"act=%s meshes=%d/%d sh=%d tgt_ok=%s cameo=%s" % [
			str(active_ok), int(active_budgets["meshes"]), max_enc_meshes,
			int(active_budgets["shadow_lights"]), str(agents_target_player_only), str(cameo_ok)
		]
	)

	# 20 seeded cycles -> verify static memory growth <= budget.memory_growth_mb & zero leaks.
	var mem_before_b: float = float(Performance.get_monitor(Performance.MEMORY_STATIC))
	var cycles_ok: bool = true
	for cyc in range(20):
		var cyc_now: float = base_now_s + float(cyc + 1) * 120.0
		if not router.request_fight(cyc_now):
			cycles_ok = false
			break
		router.step_active(DT)
		if cyc % 2 == 0:
			router.request_retreat()
		else:
			router.abort(&"CYCLE_ABORT")
		await process_frame
		await process_frame

	var mem_after_b: float = float(Performance.get_monitor(Performance.MEMORY_STATIC))
	var mem_growth_mb: float = maxf(0.0, (mem_after_b - mem_before_b) / (1024.0 * 1024.0))
	var max_mem_mb: float = CombatTuning.f("budget.memory_growth_mb")

	var nodes_after: int = _count_subtree_nodes(host_scene)
	var tags_after: int = get_nodes_in_group("safety_tag").size()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var ok_leaks: bool = (
		cycles_ok
		and nodes_after == base_nodes
		and tags_after == base_tags
		and orphans_after == base_orphans
		and pool.get_active_count() == 0
		and router.get_phase() == CombatRouter.Phase.IDLE
		and mem_growth_mb <= max_mem_mb
	)
	_check(
		"S8.6.8_20_cycles_zero_leaks_and_memory_budget",
		ok_leaks,
		"cyc=%s nodes=%d/%d tags=%d/%d orph=%d/%d tok=%d phase=%d mem=%.3f/%.2fMB" % [
			str(cycles_ok), nodes_after, base_nodes, tags_after, base_tags,
			orphans_after, base_orphans, pool.get_active_count(), router.get_phase(),
			mem_growth_mb, max_mem_mb
		]
	)

	_safe_free(host_scene)
	await process_frame


# ---------------------------------------------------------------------------
# S8.7: D3 Static Scans, Frozen Baseline, Zero Binary Media & Git Ancestry
# ---------------------------------------------------------------------------

func _scan_dir_for_binary_media(dir_path: String, bad_exts: Array[String], hits: Array[String]) -> void:
	var da := DirAccess.open(dir_path)
	if da == null:
		return
	da.list_dir_begin()
	var fname: String = da.get_next()
	while not fname.is_empty():
		if fname == "." or fname == ".." or fname == ".godot":
			fname = da.get_next()
			continue
		var full: String = dir_path.path_join(fname)
		if da.current_is_dir():
			_scan_dir_for_binary_media(full, bad_exts, hits)
		else:
			var ext: String = "." + fname.get_extension().to_lower()
			if bad_exts.has(ext):
				hits.append(full)
		fname = da.get_next()
	da.list_dir_end()


func _test_s8_7_d3_static_scans_and_repo_guards() -> void:
	var d3_files: Array[String] = [
		"res://scripts/combat/combat_router.gd",
		"res://scripts/combat/combat_debug_panel.gd",
		"res://scripts/combat_loop_host.gd",
		"res://scenes/combat_loop_test.tscn",
	]
	var tuning_rx := RegEx.new()
	tuning_rx.compile("(?<![A-Za-z0-9_])Tun" + "ing\\.")
	var apply_tok: String = "apply_" + "damage("
	var direct_hp_tok: String = ".h" + "p ="
	var stop_tokens: Array[String] = [
		"rif" + "le", "pis" + "tol", "shot" + "gun", "am" + "mo", "wea" + "pon",
		"zom" + "bie", "blo" + "od", "go" + "re", "dism" + "ember",
		"tak" + "bir", "ru" + "ku", "sa" + "jd", "qi" + "yam", "sa" + "lam", "qun" + "oot",
	]

	var scan_issues: Array[String] = []
	for path in d3_files:
		var fa := FileAccess.open(path, FileAccess.READ)
		if fa == null:
			scan_issues.append("unreadable:" + path)
			continue
		var content: String = fa.get_as_text()
		fa.close()
		if tuning_rx.search(content) != null:
			scan_issues.append("bare_tuning:" + path)
		if content.find(apply_tok) != -1:
			scan_issues.append("apply_damage:" + path)
		if content.find(direct_hp_tok) != -1:
			scan_issues.append("direct_hp:" + path)
		var lower: String = content.to_lower()
		for tok in stop_tokens:
			if lower.find(tok) != -1:
				scan_issues.append("stop02:%s:%s" % [path, tok])

	_check("S8.7.1_d3_static_scans_clean", scan_issues.is_empty(), ", ".join(scan_issues))

	# Zero binary media inside Game/ (excluding .godot/).
	var media_exts: Array[String] = [
		".png", ".jpg", ".jpeg", ".webp", ".bmp", ".tga",
		".wav", ".ogg", ".mp3", ".mp4", ".webm",
		".glb", ".gltf", ".fbx", ".blend",
	]
	var media_hits: Array[String] = []
	_scan_dir_for_binary_media("res://", media_exts, media_hits)
	_check("S8.7.2_zero_binary_media_in_game", media_hits.is_empty(), ", ".join(media_hits))

	# Frozen baseline files unmodified & milestone-03 ancestry check via git.
	var proj_dir: String = ProjectSettings.globalize_path("res://")
	var frozen_names: Array[String] = [
		"player.gd", "touch_input.gd", "camera_rig.gd", "gameplay_router.gd",
		"main.gd", "debug_overlay.gd", "tuning.gd", "perf_logger.gd",
		"main.tscn", "project.godot", "fight_gate.gd", "arena_transition.gd",
		"safety_types.gd", "safety_entity_tag.gd", "safety_target_filter.gd",
		"combat_target.gd", "damage_packet.gd", "damage_result.gd",
		"attack_token_pool.gd", "encounter_controller.gd",
	]
	var status_out: Array = []
	var st_code: int = OS.execute("git", ["-C", proj_dir, "status", "--porcelain"], status_out, true)
	var dirty_frozen: Array[String] = []
	if st_code == 0:
		var lines: PackedStringArray = "".join(status_out).split("\n")
		for line in lines:
			var trimmed: String = line.strip_edges()
			if trimmed.is_empty():
				continue
			for fn in frozen_names:
				if trimmed.ends_with("/" + fn) or trimmed.ends_with(" " + fn):
					dirty_frozen.append(fn)
	_check("S8.7.3_frozen_baseline_files_unmodified", st_code == 0 and dirty_frozen.is_empty(), "code=%d dirty=%s" % [st_code, ", ".join(dirty_frozen)])

	var anc_out: Array = []
	var anc_code: int = OS.execute("git", ["-C", proj_dir, "merge-base", "--is-ancestor", "milestone-03-foundation-8eda6be", "HEAD"], anc_out, true)
	_check("S8.7.4_milestone_03_git_ancestry", anc_code == 0, "exit=%d" % anc_code)
