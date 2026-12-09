extends SceneTree

const TEST_SCENE_PATH: String = "res://scenes/combat_foundation_test.tscn"
const ARENA_SCENE_PATH: String = "res://scenes/fight_test_arena.tscn"
const SAFETY_FILTER_PATH: String = "res://scripts/combat/safety_target_filter.gd"
const SAFETY_TAG_PATH: String = "res://scripts/combat/safety_entity_tag.gd"
const DAMAGE_PACKET_PATH: String = "res://resources/damage_packet.gd"
const DAMAGE_RESULT_PATH: String = "res://scripts/combat/damage_result.gd"
const COMBAT_TARGET_PATH: String = "res://scripts/combat/combat_target.gd"
const ATTACK_TOKEN_POOL_PATH: String = "res://scripts/combat/attack_token_pool.gd"
const ENCOUNTER_CONTROLLER_PATH: String = "res://scripts/combat/encounter_controller.gd"
const FIGHT_ELIG_PATH: String = "res://resources/fight_eligibility.gd"
const FIGHT_GATE_PATH: String = "res://scripts/fight/fight_gate.gd"
const ARENA_TRANSITION_PATH: String = "res://scripts/fight/arena_transition.gd"
const PLAYER_SCRIPT_PATH: String = "res://scripts/player.gd"
const SELF_TEST_PATH: String = "res://tests/test_combat_foundation.gd"

var _passed: int = 0
var _failed: int = 0


class CountingFightGate:
	extends FightGate

	var notify_count: int = 0
	var last_outcome: StringName = &""

	func notify_returned(outcome: StringName, now_s: float = -1.0) -> void:
		notify_count += 1
		last_outcome = outcome
		super.notify_returned(outcome, now_s)


func _init() -> void:
	call_deferred("_run_all")


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("PASS: %s" % label)
	else:
		_failed += 1
		if detail.is_empty():
			print("FAIL: %s" % label)
		else:
			print("FAIL: %s (%s)" % [label, detail])


func _pump_process(frames: int) -> void:
	for _i in range(frames):
		await process_frame


func _make_packet(
	amount: float,
	stagger_s: float = 0.0,
	impulse: Vector3 = Vector3.ZERO,
	hit_point: Vector3 = Vector3.ZERO,
	hit_normal: Vector3 = Vector3.UP,
	source_kind: int = DamagePacket.SourceKind.RANGED
) -> DamagePacket:
	var pkt: DamagePacket = DamagePacket.new()
	pkt.amount = amount
	pkt.stagger_s = stagger_s
	pkt.impulse = impulse
	pkt.hit_point = hit_point
	pkt.hit_normal = hit_normal
	pkt.source_kind = source_kind as DamagePacket.SourceKind
	return pkt


func _make_dummy(entity_id: StringName, faction: int, max_hp: float = 100.0) -> Node3D:
	var body: Node3D = Node3D.new()
	body.name = String(entity_id)

	var tag: SafetyEntityTag = SafetyEntityTag.new()
	tag.name = "SafetyTag"
	tag.entity_id = entity_id
	tag.faction = faction as SafetyTypes.Faction
	tag.fear_enabled = (faction == int(SafetyTypes.Faction.PROTECTED_CAMEO))
	body.add_child(tag)

	var ct: CombatTarget = CombatTarget.new()
	ct.name = "CombatTarget"
	ct.max_hp = max_hp
	body.add_child(ct)

	return body


func _run_all() -> void:
	await _pump_process(2)

	var baseline_root_children: int = root.get_child_count()

	var filter_script: GDScript = load(SAFETY_FILTER_PATH) as GDScript
	var packet_script: GDScript = load(DAMAGE_PACKET_PATH) as GDScript
	var result_script: GDScript = load(DAMAGE_RESULT_PATH) as GDScript
	var target_script: GDScript = load(COMBAT_TARGET_PATH) as GDScript
	var pool_script: GDScript = load(ATTACK_TOKEN_POOL_PATH) as GDScript
	var enc_script: GDScript = load(ENCOUNTER_CONTROLLER_PATH) as GDScript
	var scene_packed: PackedScene = ResourceLoader.load(TEST_SCENE_PATH) as PackedScene

	_check(
		filter_script != null
		and packet_script != null
		and result_script != null
		and target_script != null
		and pool_script != null
		and enc_script != null
		and scene_packed != null,
		"S7_0_combat_foundation_scripts_loaded"
	)
	if (
		filter_script == null
		or packet_script == null
		or result_script == null
		or target_script == null
		or pool_script == null
		or enc_script == null
		or scene_packed == null
	):
		_finish()
		return

	_run_s7_1_damage_packet_validation()

	var scene_root: Node3D = scene_packed.instantiate() as Node3D
	root.add_child(scene_root)
	await physics_frame

	var filt: SafetyTargetFilter = filter_script.new() as SafetyTargetFilter
	filt.setup(self)

	_run_s7_2_combat_target_and_f1(scene_root, target_script, filt)
	_run_s7_11_scene_budget(scene_root)

	root.remove_child(scene_root)
	scene_root.queue_free()
	await _pump_process(2)

	await _run_s7_3_token_cap(pool_script)
	await _run_s7_4_auto_prune_and_f2(pool_script, filt)
	await _run_s7_5_to_7_7_encounter_lifecycles(scene_packed, filt, pool_script, enc_script)
	await _run_s7_8_stage_b_gate_integration(filt, pool_script, enc_script)
	await _run_s7_9_protected_in_arena(scene_packed, filt, pool_script, enc_script)
	await _run_s7_10_20_seeded_cycles(scene_packed, filt, pool_script, enc_script, baseline_root_children)

	var root_children_after: int = root.get_child_count()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(
		root_children_after == baseline_root_children and orphans_after == 0,
		"S7_cleanup_zero_orphan_nodes",
		"children=%d/%d orphans=%d" % [root_children_after, baseline_root_children, orphans_after]
	)

	_run_s7_13_source_hygiene()
	_finish()


func _run_s7_1_damage_packet_validation() -> void:
	var p_ok: DamagePacket = _make_packet(
		35.0,
		0.25,
		Vector3(1.5, 0.2, -3.0),
		Vector3(0.0, 1.1, -5.0),
		Vector3(0.0, 0.0, 1.0),
		DamagePacket.SourceKind.MELEE
	)
	_check(p_ok.is_valid(), "S7_1_valid_packet_passes")

	var p_zero: DamagePacket = _make_packet(0.0, 0.30)
	_check(p_zero.is_valid(), "S7_1_zero_amount_stagger_packet_passes")

	var p_max: DamagePacket = _make_packet(1000.0)
	_check(p_max.is_valid(), "S7_1_boundary_max_1000_passes")

	var p_over: DamagePacket = _make_packet(1000.01)
	_check(not p_over.is_valid(), "S7_1_over_max_amount_invalid")

	var p_neg: DamagePacket = _make_packet(-0.1)
	var p_neg_stagger: DamagePacket = _make_packet(10.0, -0.05)
	_check(not p_neg.is_valid() and not p_neg_stagger.is_valid(), "S7_1_negative_amount_or_stagger_invalid")

	var p_nan: DamagePacket = _make_packet(NAN)
	var p_inf: DamagePacket = _make_packet(INF)
	var p_ninf: DamagePacket = _make_packet(-INF)
	var p_stagger_inf: DamagePacket = _make_packet(10.0, INF)
	_check(
		not p_nan.is_valid()
		and not p_inf.is_valid()
		and not p_ninf.is_valid()
		and not p_stagger_inf.is_valid(),
		"S7_1_nan_and_inf_scalars_invalid"
	)

	var p_bad_imp: DamagePacket = _make_packet(10.0, 0.0, Vector3(NAN, 0.0, 0.0))
	var p_bad_pt: DamagePacket = _make_packet(10.0, 0.0, Vector3.ZERO, Vector3(0.0, INF, 0.0))
	var p_bad_norm: DamagePacket = _make_packet(10.0, 0.0, Vector3.ZERO, Vector3.ZERO, Vector3(0.0, 0.0, -INF))
	_check(
		not p_bad_imp.is_valid()
		and not p_bad_pt.is_valid()
		and not p_bad_norm.is_valid(),
		"S7_1_nan_and_inf_vectors_invalid"
	)

	var dup: DamagePacket = p_ok.duplicate() as DamagePacket
	_check(
		dup != null
		and dup != p_ok
		and is_equal_approx(dup.amount, p_ok.amount)
		and dup.impulse.is_equal_approx(p_ok.impulse)
		and is_equal_approx(dup.stagger_s, p_ok.stagger_s)
		and dup.hit_point.is_equal_approx(p_ok.hit_point)
		and dup.hit_normal.is_equal_approx(p_ok.hit_normal)
		and dup.source_kind == p_ok.source_kind,
		"S7_1_duplicate_preserves_all_fields"
	)


func _run_s7_2_combat_target_and_f1(
	scene_root: Node3D,
	target_script: GDScript,
	filt: SafetyTargetFilter
) -> void:
	var cameo: Node3D = scene_root.get_node_or_null("CameoTest01") as Node3D
	var cameo_ct: CombatTarget = cameo.get_node_or_null("CombatTarget") as CombatTarget
	var hostile: Node3D = scene_root.get_node_or_null("HostileA") as Node3D
	var hostile_ct: CombatTarget = hostile.get_node_or_null("CombatTarget") as CombatTarget

	_check(
		cameo_ct != null
		and hostile_ct != null
		and cameo_ct.entity_id == &"cameo_test_01"
		and cameo_ct.faction == int(SafetyTypes.Faction.PROTECTED_CAMEO)
		and hostile_ct.entity_id == &"hostile_a"
		and hostile_ct.faction == int(SafetyTypes.Faction.HOSTILE),
		"S7_2_combat_target_reads_sibling_safety_tag_properties"
	)

	cameo_ct.reset()
	var cameo_events: Dictionary = { "damaged": 0, "stagger": 0, "died": 0, "rejected": [] }
	var on_c_dmg := func(_p: DamagePacket, _a: float, _hp: float) -> void:
		cameo_events["damaged"] = int(cameo_events["damaged"]) + 1
	var on_c_stag := func(_s: float, _imp: Vector3) -> void:
		cameo_events["stagger"] = int(cameo_events["stagger"]) + 1
	var on_c_died := func(_eid: StringName) -> void:
		cameo_events["died"] = int(cameo_events["died"]) + 1
	var on_c_rej := func(_eid: StringName, reason: StringName) -> void:
		(cameo_events["rejected"] as Array).append(reason)

	cameo_ct.damaged.connect(on_c_dmg)
	cameo_ct.stagger_requested.connect(on_c_stag)
	cameo_ct.died.connect(on_c_died)
	cameo_ct.damage_rejected.connect(on_c_rej)

	var heavy_pkt: DamagePacket = _make_packet(250.0, 0.8, Vector3(0.0, 2.0, -10.0), Vector3.ZERO, Vector3.UP, DamagePacket.SourceKind.AOE)
	var r_cameo: DamageResult = cameo_ct.apply_damage(heavy_pkt, filt)
	var c_rej_list: Array = cameo_events["rejected"] as Array
	_check(
		r_cameo.rejected
		and is_equal_approx(r_cameo.applied, 0.0)
		and not r_cameo.killed
		and r_cameo.reason == &"PROTECTED"
		and is_equal_approx(cameo_ct.hp, 100.0)
		and int(cameo_events["damaged"]) == 0
		and int(cameo_events["stagger"]) == 0
		and int(cameo_events["died"]) == 0
		and c_rej_list.size() == 1
		and c_rej_list[0] == &"PROTECTED",
		"S7_2_cameo_zero_damage_and_zero_stagger_signals"
	)

	var bad_pkt: DamagePacket = _make_packet(NAN)
	var r_cameo_bad: DamageResult = cameo_ct.apply_damage(bad_pkt, filt)
	_check(
		r_cameo_bad.rejected and r_cameo_bad.reason == &"PROTECTED",
		"S7_2_cameo_protected_precedes_invalid_packet"
	)

	hostile_ct.reset()
	var h_events: Dictionary = { "damaged": 0, "stagger": 0, "died": 0, "rejected": [] }
	var on_h_dmg := func(_p: DamagePacket, _a: float, _hp: float) -> void:
		h_events["damaged"] = int(h_events["damaged"]) + 1
	var on_h_stag := func(_s: float, _imp: Vector3) -> void:
		h_events["stagger"] = int(h_events["stagger"]) + 1
	var on_h_died := func(_eid: StringName) -> void:
		h_events["died"] = int(h_events["died"]) + 1
	var on_h_rej := func(_eid: StringName, reason: StringName) -> void:
		(h_events["rejected"] as Array).append(reason)

	hostile_ct.damaged.connect(on_h_dmg)
	hostile_ct.stagger_requested.connect(on_h_stag)
	hostile_ct.died.connect(on_h_died)
	hostile_ct.damage_rejected.connect(on_h_rej)

	var h1: DamageResult = hostile_ct.apply_damage(_make_packet(40.0, 0.2, Vector3(0.0, 0.0, -2.0)), filt)
	var h2: DamageResult = hostile_ct.apply_damage(_make_packet(40.0, 0.0, Vector3.ZERO), filt)
	var h3: DamageResult = hostile_ct.apply_damage(_make_packet(30.0, 0.3, Vector3.ZERO), filt)
	var h4_dead: DamageResult = hostile_ct.apply_damage(_make_packet(10.0), filt)

	_check(
		not h1.rejected and is_equal_approx(h1.applied, 40.0) and not h1.killed
		and not h2.rejected and is_equal_approx(h2.applied, 40.0) and not h2.killed
		and not h3.rejected and is_equal_approx(h3.applied, 20.0) and h3.killed
		and is_equal_approx(hostile_ct.hp, 0.0)
		and not hostile_ct.is_alive()
		and int(h_events["damaged"]) == 3
		and int(h_events["stagger"]) == 2
		and int(h_events["died"]) == 1,
		"S7_2_hostile_kill_sequence_clamps_applied_and_emits_signals"
	)
	_check(
		h4_dead.rejected and is_equal_approx(h4_dead.applied, 0.0) and h4_dead.reason == &"DEAD",
		"S7_2_dead_hostile_rejects_further_damage"
	)

	hostile_ct.reset()
	_check(
		hostile_ct.is_alive()
		and is_equal_approx(hostile_ct.hp, 100.0)
		and is_equal_approx(hostile_ct.get_hp_fraction(), 1.0),
		"S7_2_reset_restores_full_hp"
	)

	var r_h_bad: DamageResult = hostile_ct.apply_damage(bad_pkt, filt)
	var r_h_null_pkt: DamageResult = hostile_ct.apply_damage(null, filt)
	_check(
		r_h_bad.rejected and r_h_bad.reason == &"INVALID_PACKET"
		and r_h_null_pkt.rejected and r_h_null_pkt.reason == &"INVALID_PACKET"
		and is_equal_approx(hostile_ct.hp, 100.0),
		"S7_2_invalid_and_null_packets_rejected_on_hostile"
	)

	var r_f1_hostile: DamageResult = hostile_ct.apply_damage(_make_packet(25.0), null)
	var r_f1_cameo: DamageResult = cameo_ct.apply_damage(_make_packet(25.0), null)
	_check(
		r_f1_hostile.rejected and r_f1_hostile.reason == &"NO_FILTER" and is_equal_approx(hostile_ct.hp, 100.0)
		and r_f1_cameo.rejected and r_f1_cameo.reason == &"NO_FILTER" and is_equal_approx(cameo_ct.hp, 100.0),
		"S7_2b_f1_null_filter_rejected_on_both_hostile_and_cameo"
	)

	var untagged_host: Node3D = Node3D.new()
	untagged_host.name = "UntaggedHost"
	var untagged_ct: CombatTarget = target_script.new() as CombatTarget
	untagged_ct.name = "CombatTarget"
	untagged_ct.max_hp = 100.0
	untagged_host.add_child(untagged_ct)
	var r_untagged: DamageResult = untagged_ct.apply_damage(_make_packet(25.0), filt)
	_check(
		r_untagged.rejected and r_untagged.reason == &"UNTAGGED" and is_equal_approx(untagged_ct.hp, 100.0),
		"S7_2_untagged_combat_target_rejected_UNTAGGED"
	)
	untagged_host.free()

	cameo_ct.damaged.disconnect(on_c_dmg)
	cameo_ct.stagger_requested.disconnect(on_c_stag)
	cameo_ct.died.disconnect(on_c_died)
	cameo_ct.damage_rejected.disconnect(on_c_rej)
	hostile_ct.damaged.disconnect(on_h_dmg)
	hostile_ct.stagger_requested.disconnect(on_h_stag)
	hostile_ct.died.disconnect(on_h_died)
	hostile_ct.damage_rejected.disconnect(on_h_rej)


func _run_s7_3_token_cap(pool_script: GDScript) -> void:
	var pool: AttackTokenPool = pool_script.new() as AttackTokenPool
	pool.setup(-1, -1.0)
	_check(pool.get_max_active() == 2, "S7_3_pool_default_max_active_is_2", "max=%d" % pool.get_max_active())

	var host: Node3D = Node3D.new()
	host.name = "S73TokenHost"
	root.add_child(host)

	var attackers: Array[Node3D] = [
		_make_dummy(&"att_0", int(SafetyTypes.Faction.HOSTILE)),
		_make_dummy(&"att_1", int(SafetyTypes.Faction.HOSTILE)),
		_make_dummy(&"att_2", int(SafetyTypes.Faction.HOSTILE)),
	]
	for a in attackers:
		host.add_child(a)

	var grant_counts: Dictionary = { &"att_0": 0, &"att_1": 0, &"att_2": 0 }
	var total_grants: Array[int] = [0]
	var on_grant := func(aid: StringName) -> void:
		total_grants[0] = int(total_grants[0]) + 1
		grant_counts[aid] = int(grant_counts.get(aid, 0)) + 1
	pool.token_granted.connect(on_grant)

	# Verify idempotent re-request does not double-count or double-emit
	var g0: bool = pool.request_token(attackers[0])
	var g0_again: bool = pool.request_token(attackers[0])
	_check(
		g0 and g0_again and pool.get_active_count() == 1 and int(total_grants[0]) == 1,
		"S7_3_rerequest_idempotent_no_double_count_or_signal"
	)
	pool.clear()
	total_grants[0] = 0
	grant_counts[&"att_0"] = 0
	grant_counts[&"att_1"] = 0
	grant_counts[&"att_2"] = 0

	# 720 ticks (12.0s at 60Hz): all 3 request every tick; release after holding 1.0s
	var dt: float = 1.0 / 60.0
	var hold_times: Array[float] = [0.0, 0.0, 0.0]
	var cap_ever_exceeded: bool = false

	for tick_i in range(720):
		var just_released: Array[bool] = [false, false, false]
		for idx in range(3):
			if pool.has_token(attackers[idx]):
				hold_times[idx] += dt
				if hold_times[idx] >= 1.0 - 0.0001:
					pool.release_token(attackers[idx])
					hold_times[idx] = 0.0
					just_released[idx] = true

		# Rotate request priority; attackers that just finished holding yield on their release tick
		var start_idx: int = tick_i % 3
		for step in range(3):
			var idx: int = (start_idx + step) % 3
			if just_released[idx]:
				continue
			pool.request_token(attackers[idx])
			if pool.get_active_count() > 2:
				cap_ever_exceeded = true

		pool.tick(dt)
		if pool.get_active_count() > 2:
			cap_ever_exceeded = true

	var all_three_granted: bool = (
		int(grant_counts[&"att_0"]) >= 1
		and int(grant_counts[&"att_1"]) >= 1
		and int(grant_counts[&"att_2"]) >= 1
	)
	_check(not cap_ever_exceeded, "S7_3_active_tokens_never_exceed_2_over_720_ticks")
	_check(
		all_three_granted,
		"S7_3_all_3_attackers_granted_over_12s",
		str(grant_counts)
	)

	pool.clear()
	pool.token_granted.disconnect(on_grant)
	root.remove_child(host)
	host.queue_free()
	await _pump_process(2)


func _run_s7_4_auto_prune_and_f2(pool_script: GDScript, filt: SafetyTargetFilter) -> void:
	var pool: AttackTokenPool = pool_script.new() as AttackTokenPool
	pool.setup(2, 6.0)

	var host: Node3D = Node3D.new()
	host.name = "S74PruneHost"
	root.add_child(host)

	var release_log: Array[Dictionary] = []
	var on_rel := func(aid: StringName, reason: StringName) -> void:
		release_log.append({ "id": aid, "reason": reason })
	pool.token_released.connect(on_rel)

	# 1) Freed holder auto-pruned within 1 tick with FREED, slot immediately reusable
	var a_free: Node3D = _make_dummy(&"att_free", int(SafetyTypes.Faction.HOSTILE))
	var a_keep: Node3D = _make_dummy(&"att_keep", int(SafetyTypes.Faction.HOSTILE))
	var a_next: Node3D = _make_dummy(&"att_next", int(SafetyTypes.Faction.HOSTILE))
	host.add_child(a_free)
	host.add_child(a_keep)
	host.add_child(a_next)

	pool.request_token(a_free)
	pool.request_token(a_keep)
	var denied_before_free: bool = not pool.request_token(a_next)

	host.remove_child(a_free)
	a_free.queue_free()
	await _pump_process(2)

	release_log.clear()
	var pruned_freed: int = pool.tick(0.016)
	var reused_ok: bool = pool.request_token(a_next)
	_check(
		denied_before_free
		and pruned_freed == 1
		and release_log.size() == 1
		and release_log[0]["id"] == &"att_free"
		and release_log[0]["reason"] == &"FREED"
		and reused_ok
		and pool.get_active_count() == 2,
		"S7_4_freed_holder_pruned_FREED_and_slot_reusable",
		"pruned=%d log=%s" % [pruned_freed, str(release_log)]
	)

	# 2) Dead CombatTarget pruned within 1 tick with DEAD
	var ct_keep: CombatTarget = a_keep.get_node_or_null("CombatTarget") as CombatTarget
	ct_keep.apply_damage(_make_packet(100.0), filt)
	release_log.clear()
	var pruned_dead: int = pool.tick(0.016)
	_check(
		pruned_dead == 1
		and release_log.size() == 1
		and release_log[0]["id"] == &"att_keep"
		and release_log[0]["reason"] == &"DEAD"
		and pool.get_active_count() == 1,
		"S7_4_dead_holder_pruned_DEAD",
		"pruned=%d log=%s" % [pruned_dead, str(release_log)]
	)

	# 3) TTL expiry at 6.0s gives EXPIRED
	pool.clear()
	release_log.clear()
	pool.request_token(a_next)
	for _s in range(59):
		pool.tick(0.1)
	var still_before_6s: bool = pool.has_token(a_next)
	var pruned_exp: int = pool.tick(0.1)
	_check(
		still_before_6s
		and pruned_exp == 1
		and not pool.has_token(a_next)
		and release_log.size() == 1
		and release_log[0]["reason"] == &"EXPIRED",
		"S7_4_ttl_expiry_at_6s_gives_EXPIRED",
		"still=%s pruned=%d log=%s" % [str(still_before_6s), pruned_exp, str(release_log)]
	)

	# 4) set_max_active(1) revokes newest holder; set_max_active(0) clamps to 1
	var a_old: Node3D = _make_dummy(&"att_old", int(SafetyTypes.Faction.HOSTILE))
	var a_new: Node3D = _make_dummy(&"att_new", int(SafetyTypes.Faction.HOSTILE))
	host.add_child(a_old)
	host.add_child(a_new)
	pool.clear()
	release_log.clear()
	pool.request_token(a_old)
	pool.request_token(a_new)
	pool.set_max_active(1)
	var revoked_newest: bool = (
		pool.get_active_count() == 1
		and pool.has_token(a_old)
		and not pool.has_token(a_new)
		and release_log.size() == 1
		and release_log[0]["id"] == &"att_new"
		and release_log[0]["reason"] == &"REVOKED"
	)
	pool.set_max_active(0)
	_check(
		revoked_newest and pool.get_max_active() == 1,
		"S7_4_set_max_active_revokes_newest_and_clamps_zero_to_1",
		"revoked=%s max=%d" % [str(revoked_newest), pool.get_max_active()]
	)

	# 5) S7.4b (F2): refresh_token extends active holder past 8.0s, never resurrects expired/non-holder
	pool.setup(2, 6.0)
	release_log.clear()
	pool.request_token(a_old)
	pool.request_token(a_new)
	var non_holder_ref: bool = pool.refresh_token(a_next)
	var null_ref: bool = pool.refresh_token(null)

	# Step 8.0s (80 x 0.1s), refreshing a_old every 2.0s; a_new is NOT refreshed
	var refresh_calls_ok: bool = true
	for step_i in range(1, 81):
		pool.tick(0.1)
		if step_i % 20 == 0:
			if not pool.refresh_token(a_old):
				refresh_calls_ok = false

	var old_survived: bool = pool.has_token(a_old)
	var new_expired: bool = (not pool.has_token(a_new)) and release_log.size() == 1 and release_log[0]["id"] == &"att_new" and release_log[0]["reason"] == &"EXPIRED"
	var resurrect_attempt: bool = pool.refresh_token(a_new)
	var still_expired: bool = not pool.has_token(a_new)

	_check(
		not non_holder_ref
		and not null_ref
		and refresh_calls_ok
		and old_survived
		and new_expired
		and not resurrect_attempt
		and still_expired,
		"S7_4b_f2_refresh_extends_active_and_never_resurrects",
		"old=%s new_exp=%s resur=%s" % [str(old_survived), str(new_expired), str(resurrect_attempt)]
	)

	pool.clear()
	pool.token_released.disconnect(on_rel)
	root.remove_child(host)
	host.queue_free()
	await _pump_process(2)


func _run_s7_5_to_7_7_encounter_lifecycles(
	scene_packed: PackedScene,
	filt: SafetyTargetFilter,
	pool_script: GDScript,
	enc_script: GDScript
) -> void:
	var arena: Node3D = scene_packed.instantiate() as Node3D
	arena.name = "S75Arena"
	root.add_child(arena)
	await physics_frame

	var pool: AttackTokenPool = pool_script.new() as AttackTokenPool
	pool.setup(2, 6.0)

	var enc: EncounterController = enc_script.new() as EncounterController
	enc.name = "S75Encounter"
	root.add_child(enc)

	var spawned_refs: Array[Node3D] = []
	var factory := func(index: int, _marker: Marker3D) -> Node3D:
		var d: Node3D = _make_dummy(StringName("enc_hostile_%d" % index), int(SafetyTypes.Faction.HOSTILE), 100.0)
		spawned_refs.append(d)
		return d

	enc.configure(factory, filt, pool)

	var started_counts: Array[int] = []
	var defeated_rem: Array[int] = []
	var ended_outcomes: Array[StringName] = []
	var on_started := func(cnt: int) -> void: started_counts.append(cnt)
	var on_defeated := func(_eid: StringName, rem: int) -> void: defeated_rem.append(rem)
	var on_ended := func(out: StringName) -> void: ended_outcomes.append(out)

	enc.encounter_started.connect(on_started)
	enc.target_defeated.connect(on_defeated)
	enc.ended.connect(on_ended)

	# --- S7.5: Lifecycle WON ---
	spawned_refs.clear()
	var began_1: bool = enc.begin(arena)
	var began_dup: bool = enc.begin(arena)
	var max_marker_err: float = 0.0
	var marker_names: Array[String] = ["SpawnPoint_01", "SpawnPoint_02", "SpawnPoint_03"]
	for i in range(mini(spawned_refs.size(), marker_names.size())):
		var mk: Marker3D = arena.get_node_or_null(marker_names[i]) as Marker3D
		var err: float = spawned_refs[i].global_position.distance_to(mk.global_position)
		if err > max_marker_err:
			max_marker_err = err

	for d in spawned_refs:
		var ct: CombatTarget = d.get_node_or_null("CombatTarget") as CombatTarget
		ct.apply_damage(_make_packet(100.0), filt)

	await _pump_process(2)
	var all_freed_won: bool = true
	for d in spawned_refs:
		if is_instance_valid(d):
			all_freed_won = false

	_check(
		began_1
		and not began_dup
		and started_counts == [3]
		and max_marker_err <= 0.001
		and defeated_rem == [2, 1, 0]
		and ended_outcomes == [&"WON"]
		and enc.get_outcome() == &"WON"
		and not enc.is_running()
		and all_freed_won,
		"S7_5_encounter_won_lifecycle_and_cleanup",
		"err=%.5f def=%s end=%s freed=%s" % [max_marker_err, str(defeated_rem), str(ended_outcomes), str(all_freed_won)]
	)

	# --- S7.6: Lifecycle RETREAT ---
	spawned_refs.clear()
	started_counts.clear()
	defeated_rem.clear()
	ended_outcomes.clear()
	var cleared_reasons: Array[StringName] = []
	var on_tok_rel := func(_aid: StringName, reason: StringName) -> void:
		cleared_reasons.append(reason)
	pool.token_released.connect(on_tok_rel)

	enc.begin(arena)
	enc.request_attack_token(spawned_refs[0])
	enc.request_attack_token(spawned_refs[1])
	var ct_r0: CombatTarget = spawned_refs[0].get_node_or_null("CombatTarget") as CombatTarget
	ct_r0.apply_damage(_make_packet(100.0), filt)

	var rem_before_retreat: int = enc.get_hostile_remaining()
	cleared_reasons.clear()
	var ret_ok: bool = enc.request_retreat()
	await _pump_process(2)

	var all_freed_ret: bool = true
	for d in spawned_refs:
		if is_instance_valid(d):
			all_freed_ret = false

	_check(
		ret_ok
		and rem_before_retreat == 2
		and defeated_rem == [2]
		and ended_outcomes == [&"RETREAT"]
		and enc.get_outcome() == &"RETREAT"
		and pool.get_active_count() == 0
		and cleared_reasons == [&"CLEARED", &"CLEARED"]
		and all_freed_ret,
		"S7_6_encounter_retreat_clears_tokens_and_frees_spawns",
		"def=%s end=%s rel=%s freed=%s" % [str(defeated_rem), str(ended_outcomes), str(cleared_reasons), str(all_freed_ret)]
	)

	# --- S7.7: ABORT & single-shot idempotency ---
	spawned_refs.clear()
	ended_outcomes.clear()
	cleared_reasons.clear()
	enc.begin(arena)
	enc.request_attack_token(spawned_refs[0])
	for _t in range(5):
		await physics_frame

	var abort_ok: bool = enc.abort(&"ABORT")
	var second_abort: bool = enc.abort(&"ABORT")
	var after_retreat: bool = enc.request_retreat()
	await _pump_process(2)

	var all_freed_abort: bool = true
	for d in spawned_refs:
		if is_instance_valid(d):
			all_freed_abort = false

	_check(
		abort_ok
		and not second_abort
		and not after_retreat
		and ended_outcomes == [&"ABORT"]
		and enc.get_outcome() == &"ABORT"
		and pool.get_active_count() == 0
		and cleared_reasons == [&"CLEARED"]
		and all_freed_abort,
		"S7_7_encounter_abort_and_single_shot_idempotency"
	)

	pool.token_released.disconnect(on_tok_rel)
	enc.encounter_started.disconnect(on_started)
	enc.target_defeated.disconnect(on_defeated)
	enc.ended.disconnect(on_ended)

	root.remove_child(enc)
	enc.queue_free()
	root.remove_child(arena)
	arena.queue_free()
	await _pump_process(2)


func _run_s7_8_stage_b_gate_integration(
	filt: SafetyTargetFilter,
	pool_script: GDScript,
	enc_script: GDScript
) -> void:
	var elig_script: GDScript = load(FIGHT_ELIG_PATH) as GDScript
	var transition_script: GDScript = load(ARENA_TRANSITION_PATH) as GDScript
	var player_script: GDScript = load(PLAYER_SCRIPT_PATH) as GDScript

	var world_parent: Node3D = Node3D.new()
	world_parent.name = "S78WorldParent"
	root.add_child(world_parent)

	var player: Player = player_script.new() as Player
	player.name = "S78Player"
	world_parent.add_child(player)
	player.set_gameplay_mode(Player.GameplayMode.ESCAPE)

	var gate: CountingFightGate = CountingFightGate.new()
	var transition: ArenaTransition = transition_script.new() as ArenaTransition
	transition.bind(world_parent, player, null, null, gate, ARENA_SCENE_PATH)

	var pool: AttackTokenPool = pool_script.new() as AttackTokenPool
	pool.setup(2, 6.0)

	var enc: EncounterController = enc_script.new() as EncounterController
	enc.name = "S78Encounter"
	world_parent.add_child(enc)

	var spawned_refs: Array[Node3D] = []
	var factory := func(index: int, _marker: Marker3D) -> Node3D:
		var d: Node3D = _make_dummy(StringName("s78_h_%d" % index), int(SafetyTypes.Faction.HOSTILE), 100.0)
		spawned_refs.append(d)
		return d

	enc.configure(factory, filt, pool)
	enc.attach(gate, transition)

	var elig: FightEligibility = elig_script.call("make", true, 12, 15.0, true, false, false, &"ESCAPE") as FightEligibility

	# Cycle 1: Real FightGate + ArenaTransition + fight_test_arena.tscn -> WON
	var t_start: float = float(Time.get_ticks_msec()) / 1000.0
	var req1: bool = gate.request_fight(elig, t_start)
	var ent1: bool = transition.enter()
	var arena1: Node3D = transition.get_active_arena()
	var markers_ok: bool = (
		arena1 != null
		and arena1.get_node_or_null("SpawnPoint_01") is Marker3D
		and arena1.get_node_or_null("SpawnPoint_02") is Marker3D
		and arena1.get_node_or_null("SpawnPoint_03") is Marker3D
	)
	spawned_refs.clear()
	var beg1: bool = enc.begin(arena1)
	for d in spawned_refs:
		var ct: CombatTarget = d.get_node_or_null("CombatTarget") as CombatTarget
		ct.apply_damage(_make_packet(100.0), filt)
	await _pump_process(2)

	var now_after_won: float = float(Time.get_ticks_msec()) / 1000.0
	var cd_reasons_won: PackedStringArray = gate.evaluate(elig, now_after_won)
	var retrigger_after_cd: bool = gate.request_fight(elig, now_after_won + 1.15)

	_check(
		req1 and ent1 and markers_ok and beg1
		and not transition.is_in_arena()
		and player.get_gameplay_mode() == Player.GameplayMode.ESCAPE
		and not is_instance_valid(arena1)
		and cd_reasons_won.has("COOLDOWN")
		and gate.notify_count == 1
		and gate.last_outcome == &"WON"
		and retrigger_after_cd,
		"S7_8_stage_b_won_cycle_returns_and_cooldown_enforced",
		"notify=%d cd=%s retrig=%s" % [gate.notify_count, str(cd_reasons_won), str(retrigger_after_cd)]
	)

	# Cycle 2: RETREAT cycle via real ArenaTransition + FightGate
	var ent2: bool = transition.enter()
	var arena2: Node3D = transition.get_active_arena()
	spawned_refs.clear()
	var beg2: bool = enc.begin(arena2)
	var ret2: bool = enc.request_retreat()
	await _pump_process(2)

	var now_after_ret: float = float(Time.get_ticks_msec()) / 1000.0
	var cd_reasons_ret: PackedStringArray = gate.evaluate(elig, now_after_ret)
	var retrigger_after_ret: bool = gate.request_fight(elig, now_after_ret + 1.15)

	_check(
		ent2 and beg2 and ret2
		and not transition.is_in_arena()
		and player.get_gameplay_mode() == Player.GameplayMode.ESCAPE
		and cd_reasons_ret.has("COOLDOWN")
		and gate.notify_count == 2
		and gate.last_outcome == &"RETREAT"
		and retrigger_after_ret,
		"S7_8_stage_b_retreat_cycle_returns_and_cooldown_enforced",
		"notify=%d cd=%s retrig=%s" % [gate.notify_count, str(cd_reasons_ret), str(retrigger_after_ret)]
	)

	# S7.8b: Idempotency check (double abort / retreat after abort -> notify_returned called EXACTLY ONCE)
	var ent3: bool = transition.enter()
	var arena3: Node3D = transition.get_active_arena()
	spawned_refs.clear()
	enc.begin(arena3)
	var notify_before_s78b: int = gate.notify_count
	enc.abort(&"ABORT")
	enc.request_retreat()
	enc.abort(&"ABORT")
	await _pump_process(2)
	var notify_delta_bound: int = gate.notify_count - notify_before_s78b

	# Standalone gate (no transition) idempotency
	var gate_solo: CountingFightGate = CountingFightGate.new()
	gate_solo.request_fight(elig, 500.0)
	enc.attach(gate_solo, null)
	var solo_arena: Node3D = (ResourceLoader.load(ARENA_SCENE_PATH) as PackedScene).instantiate() as Node3D
	world_parent.add_child(solo_arena)
	spawned_refs.clear()
	enc.begin(solo_arena)
	enc.abort(&"ABORT")
	enc.request_retreat()
	await _pump_process(2)

	_check(
		ent3 and notify_delta_bound == 1 and gate_solo.notify_count == 1,
		"S7_8b_notify_returned_invoked_exactly_once_per_encounter",
		"bound_delta=%d solo=%d" % [notify_delta_bound, gate_solo.notify_count]
	)

	root.remove_child(world_parent)
	world_parent.queue_free()
	await _pump_process(2)


func _run_s7_9_protected_in_arena(
	scene_packed: PackedScene,
	filt: SafetyTargetFilter,
	pool_script: GDScript,
	enc_script: GDScript
) -> void:
	var arena: Node3D = scene_packed.instantiate() as Node3D
	arena.name = "S79Arena"
	root.add_child(arena)
	await physics_frame

	var pool: AttackTokenPool = pool_script.new() as AttackTokenPool
	pool.setup(2, 6.0)

	var enc: EncounterController = enc_script.new() as EncounterController
	enc.name = "S79Encounter"
	root.add_child(enc)

	var cameo_holder: Array[Node3D] = []
	var hostiles: Array[Node3D] = []
	var factory := func(index: int, _marker: Marker3D) -> Node3D:
		if index == 0:
			var c: Node3D = _make_dummy(&"arena_cameo", int(SafetyTypes.Faction.PROTECTED_CAMEO), 100.0)
			cameo_holder.append(c)
			return c
		var h: Node3D = _make_dummy(StringName("arena_hostile_%d" % index), int(SafetyTypes.Faction.HOSTILE), 100.0)
		hostiles.append(h)
		return h

	enc.configure(factory, filt, pool)
	var outcomes: Array[StringName] = []
	var on_end := func(o: StringName) -> void: outcomes.append(o)
	enc.ended.connect(on_end)

	enc.begin(arena)
	var cameo: Node3D = cameo_holder[0]
	var cameo_ct: CombatTarget = cameo.get_node_or_null("CombatTarget") as CombatTarget

	var cameo_granted_count: int = 0
	for _t in range(600):
		if enc.request_attack_token(cameo):
			cameo_granted_count += 1
		pool.tick(1.0 / 60.0)

	# Attempt to damage cameo (blocked) and defeat the 2 hostiles -> WON fires with cameo alive & 100 HP
	cameo_ct.apply_damage(_make_packet(100.0), filt)
	var cameo_hp_before_end: float = cameo_ct.hp
	var rem_initial: int = enc.get_hostile_remaining()

	for h in hostiles:
		var h_ct: CombatTarget = h.get_node_or_null("CombatTarget") as CombatTarget
		h_ct.apply_damage(_make_packet(100.0), filt)

	_check(
		cameo_granted_count == 0
		and rem_initial == 2
		and is_equal_approx(cameo_hp_before_end, 100.0)
		and outcomes == [&"WON"],
		"S7_9_cameo_never_granted_token_excluded_from_completion_zero_damage",
		"grants=%d rem=%d hp=%.1f out=%s" % [cameo_granted_count, rem_initial, cameo_hp_before_end, str(outcomes)]
	)

	enc.ended.disconnect(on_end)
	root.remove_child(enc)
	enc.queue_free()
	root.remove_child(arena)
	arena.queue_free()
	await _pump_process(2)


func _run_s7_10_20_seeded_cycles(
	scene_packed: PackedScene,
	filt: SafetyTargetFilter,
	pool_script: GDScript,
	enc_script: GDScript,
	baseline_root_children: int
) -> void:
	var arena: Node3D = scene_packed.instantiate() as Node3D
	arena.name = "S710Arena"
	root.add_child(arena)

	var pool: AttackTokenPool = pool_script.new() as AttackTokenPool
	pool.setup(2, 6.0)

	var enc: EncounterController = enc_script.new() as EncounterController
	enc.name = "S710Encounter"
	root.add_child(enc)

	var spawned_refs: Array[Node3D] = []
	var factory := func(index: int, _marker: Marker3D) -> Node3D:
		var d: Node3D = _make_dummy(StringName("s710_h_%d" % index), int(SafetyTypes.Faction.HOSTILE), 100.0)
		spawned_refs.append(d)
		return d
	enc.configure(factory, filt, pool)

	# Warmup 1 cycle to settle static buffers before measuring memory delta
	spawned_refs.clear()
	enc.begin(arena)
	enc.abort(&"ABORT")
	await _pump_process(2)

	var mem_before: int = OS.get_static_memory_usage()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2026003

	var cycles_ok: bool = true
	for cycle_i in range(20):
		spawned_refs.clear()
		if not enc.begin(arena):
			cycles_ok = false
			break
		enc.request_attack_token(spawned_refs[0])
		enc.request_attack_token(spawned_refs[1])

		var mode_roll: int = rng.randi_range(0, 2)
		if mode_roll == 0:
			for d in spawned_refs:
				var ct: CombatTarget = d.get_node_or_null("CombatTarget") as CombatTarget
				ct.apply_damage(_make_packet(100.0), filt)
			if enc.get_outcome() != &"WON":
				cycles_ok = false
		elif mode_roll == 1:
			enc.request_retreat()
			if enc.get_outcome() != &"RETREAT":
				cycles_ok = false
		else:
			enc.abort(&"ABORT")
			if enc.get_outcome() != &"ABORT":
				cycles_ok = false

		await _pump_process(2)

	root.remove_child(enc)
	enc.queue_free()
	root.remove_child(arena)
	arena.queue_free()
	await _pump_process(2)

	var mem_after: int = OS.get_static_memory_usage()
	var mem_delta: int = mem_after - mem_before
	var root_children_now: int = root.get_child_count()
	var orphans_now: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	print("S7_10_MEM_DELTA bytes=%d (%.3f MB)" % [mem_delta, float(mem_delta) / 1048576.0])

	_check(cycles_ok, "S7_10_20_seeded_mixed_cycles_succeeded")
	_check(
		root_children_now == baseline_root_children and orphans_now == 0,
		"S7_10_20_cycles_zero_orphans_and_baseline_node_count",
		"nodes=%d/%d orphans=%d" % [root_children_now, baseline_root_children, orphans_now]
	)
	_check(
		mem_delta <= 1048576,
		"S7_10_static_memory_growth_le_1mb",
		"delta_bytes=%d" % mem_delta
	)


func _run_s7_11_scene_budget(scene_root: Node3D) -> void:
	var counts: Dictionary = {
		"meshes": 0,
		"shadow_lights": 0,
		"thin_colliders": 0,
		"cameos": 0,
		"hostiles": 0,
	}
	_walk_scene_budget(scene_root, counts)

	var mesh_count: int = int(counts["meshes"])
	var shadow_lights: int = int(counts["shadow_lights"])
	var thin_colliders: int = int(counts["thin_colliders"])
	var cameo_count: int = int(counts["cameos"])
	var hostile_count: int = int(counts["hostiles"])

	_check(
		mesh_count > 0 and mesh_count <= 12 and shadow_lights == 0 and thin_colliders == 0,
		"S7_11_scene_budget_meshes_lights_colliders",
		"meshes=%d shadows=%d thin=%d" % [mesh_count, shadow_lights, thin_colliders]
	)
	_check(
		cameo_count == 1 and hostile_count == 2,
		"S7_11_scene_has_1_cameo_and_2_hostiles",
		"cameos=%d hostiles=%d" % [cameo_count, hostile_count]
	)


func _walk_scene_budget(node: Node, counts: Dictionary) -> void:
	if node is MeshInstance3D:
		counts["meshes"] = int(counts["meshes"]) + 1
	elif node is Light3D:
		var light: Light3D = node as Light3D
		if light.shadow_enabled:
			counts["shadow_lights"] = int(counts["shadow_lights"]) + 1
	elif node is CollisionShape3D:
		var col: CollisionShape3D = node as CollisionShape3D
		if col.shape is BoxShape3D:
			var box: BoxShape3D = col.shape as BoxShape3D
			var min_dim: float = minf(box.size.x, minf(box.size.y, box.size.z))
			if min_dim < 0.5 - 0.0001:
				counts["thin_colliders"] = int(counts["thin_colliders"]) + 1
	elif node is SafetyEntityTag:
		var tag: SafetyEntityTag = node as SafetyEntityTag
		if tag.faction == SafetyTypes.Faction.PROTECTED_CAMEO:
			counts["cameos"] = int(counts["cameos"]) + 1
		elif tag.faction == SafetyTypes.Faction.HOSTILE:
			counts["hostiles"] = int(counts["hostiles"]) + 1

	for child in node.get_children():
		_walk_scene_budget(child, counts)


func _run_s7_13_source_hygiene() -> void:
	var files_to_scan: Array[String] = [
		ATTACK_TOKEN_POOL_PATH,
		ENCOUNTER_CONTROLLER_PATH,
		SELF_TEST_PATH,
	]
	var forbidden_tokens: Array[String] = [
		"blo" + "od",
		"go" + "re",
		"dism" + "ember",
		"ri" + "fle",
		"pis" + "tol",
		"shot" + "gun",
		"zom" + "bie",
		"like" + "ness",
		"tak" + "bir",
		"ru" + "ku",
		"sa" + "jd",
		"qi" + "yam",
		"sa" + "lam",
		"qu" + "noot",
	]
	var bare_tuning_token: String = "Tun" + "ing."

	var forbidden_hits := PackedStringArray()
	var bare_tuning_hits := PackedStringArray()

	for path in files_to_scan:
		if not FileAccess.file_exists(path):
			forbidden_hits.append("missing:" + path)
			continue
		var f: FileAccess = FileAccess.open(path, FileAccess.READ)
		if f == null:
			forbidden_hits.append("unreadable:" + path)
			continue
		var src: String = f.get_as_text()
		f.close()

		var lower_src: String = src.to_lower()
		for tok in forbidden_tokens:
			if lower_src.contains(tok):
				forbidden_hits.append("%s:%s" % [path, tok])

		if path.ends_with(".gd") and src.contains(bare_tuning_token):
			bare_tuning_hits.append(path)

	_check(forbidden_hits.is_empty(), "S7_13_zero_forbidden_tokens_in_c4_files", "hits=%s" % str(forbidden_hits))
	_check(bare_tuning_hits.is_empty(), "S7_13_zero_bare_tuning_global_in_c4_scripts", "hits=%s" % str(bare_tuning_hits))


func _finish() -> void:
	var total: int = _passed + _failed
	print("TEST_COMBAT_FOUNDATION SUMMARY: %d/%d passed (%d failed)" % [_passed, total, _failed])
	quit(0 if _failed == 0 else 1)
