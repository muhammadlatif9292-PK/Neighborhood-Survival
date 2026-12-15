extends SceneTree

const TEST_SCENE_PATH: String = "res://scenes/combat_foundation_test.tscn"
const SAFETY_TYPES_PATH: String = "res://scripts/combat/safety_types.gd"
const SAFETY_TAG_PATH: String = "res://scripts/combat/safety_entity_tag.gd"
const SAFETY_FILTER_PATH: String = "res://scripts/combat/safety_target_filter.gd"
const DAMAGE_PACKET_PATH: String = "res://resources/damage_packet.gd"
const DAMAGE_RESULT_PATH: String = "res://scripts/combat/damage_result.gd"
const COMBAT_TARGET_PATH: String = "res://scripts/combat/combat_target.gd"
const COMBAT_FOUNDATION_TEST_PATH: String = "res://tests/test_combat_foundation.gd"
const PRAYER_SCHEDULE_JSON_PATH: String = "res://configuration/prayer_schedule.json"
const PRAYER_SCHEDULE_PATH: String = "res://resources/prayer_schedule.gd"
const PRAYER_CONTEXT_PATH: String = "res://scripts/combat/prayer_context.gd"
const PRAYER_SERVICE_PATH: String = "res://scripts/combat/prayer_schedule_service.gd"

var _passed: int = 0
var _failed: int = 0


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


func _make_packet(amount: float, source_kind: int = DamagePacket.SourceKind.RANGED, stagger_s: float = 0.0, impulse: Vector3 = Vector3.ZERO) -> DamagePacket:
	var pkt: DamagePacket = DamagePacket.new()
	pkt.amount = amount
	pkt.source_kind = source_kind as DamagePacket.SourceKind
	pkt.stagger_s = stagger_s
	pkt.impulse = impulse
	return pkt


func _run_all() -> void:
	await _pump_process(2)

	var baseline_root_children: int = root.get_child_count()

	var types_script: GDScript = load(SAFETY_TYPES_PATH) as GDScript
	var tag_script: GDScript = load(SAFETY_TAG_PATH) as GDScript
	var filter_script: GDScript = load(SAFETY_FILTER_PATH) as GDScript
	var packet_script: GDScript = load(DAMAGE_PACKET_PATH) as GDScript
	var result_script: GDScript = load(DAMAGE_RESULT_PATH) as GDScript
	var target_script: GDScript = load(COMBAT_TARGET_PATH) as GDScript
	var prayer_sched_script: GDScript = load(PRAYER_SCHEDULE_PATH) as GDScript
	var prayer_ctx_script: GDScript = load(PRAYER_CONTEXT_PATH) as GDScript
	var prayer_svc_script: GDScript = load(PRAYER_SERVICE_PATH) as GDScript
	var scene_packed: PackedScene = ResourceLoader.load(TEST_SCENE_PATH) as PackedScene

	_check(
		types_script != null
		and tag_script != null
		and filter_script != null
		and packet_script != null
		and result_script != null
		and target_script != null
		and prayer_sched_script != null
		and prayer_ctx_script != null
		and prayer_svc_script != null
		and scene_packed != null,
		"S5_0_c1_c2_c3_scripts_and_scene_loaded"
	)
	if (
		types_script == null
		or tag_script == null
		or filter_script == null
		or packet_script == null
		or result_script == null
		or target_script == null
		or prayer_sched_script == null
		or prayer_ctx_script == null
		or prayer_svc_script == null
		or scene_packed == null
	):
		_finish()
		return

	var scene_root: Node3D = scene_packed.instantiate() as Node3D
	root.add_child(scene_root)
	await physics_frame
	await physics_frame

	var filt: SafetyTargetFilter = filter_script.new() as SafetyTargetFilter
	filt.setup(self)

	_run_s5_1_classification_and_fail_closed(scene_root, tag_script, filt)
	await _run_s5_2_ray_filtering(scene_root, filt)
	_run_s5_3_reticle_hold(filt)
	await _run_s5_4_aim_assist(scene_root, tag_script, filt)
	await _run_s5_5_ballistic(scene_root, filt)
	await _run_s5_6_aoe(scene_root, tag_script, filt)
	await _run_s5_7_melee(scene_root, filt)
	await _run_s5_8_zero_damage_all_vectors(scene_root, filt)
	_run_s5_9_120_tick_fire_loop(scene_root, filt)
	_run_s5_10_fear_state_machine(scene_root)
	_run_s5_11_determinism(scene_root, filt)
	_run_s5_12_scene_budget(scene_root)
	await _run_s5_13_neutral_b3_fail_closed(scene_root, tag_script, target_script, filt)

	# Suite S6: Prayer Schedule & PrayerScheduleService
	await _run_s6_suite(scene_root)

	root.remove_child(scene_root)
	scene_root.queue_free()
	await _pump_process(2)

	var root_children_after: int = root.get_child_count()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(
		root_children_after == baseline_root_children and orphans_after == 0,
		"S5_12_scene_cleanup_zero_orphans",
		"children=%d/%d orphans=%d" % [root_children_after, baseline_root_children, orphans_after]
	)

	_run_s5_14_source_hygiene()
	_finish()


func _run_s5_1_classification_and_fail_closed(
	scene_root: Node3D,
	tag_script: GDScript,
	filt: SafetyTargetFilter
) -> void:
	var cameo: Node3D = scene_root.get_node_or_null("CameoTest01") as Node3D
	var cameo_col: CollisionShape3D = cameo.get_node_or_null("CollisionShape3D") as CollisionShape3D
	var hostile_a: Node3D = scene_root.get_node_or_null("HostileA") as Node3D
	var floor_node: Node3D = scene_root.get_node_or_null("Floor") as Node3D

	var cameo_tag: SafetyEntityTag = SafetyEntityTag.find_for(cameo_col)
	_check(
		cameo_tag != null and cameo_tag.entity_id == &"cameo_test_01",
		"S5_1_find_for_climbs_from_child_collider"
	)
	_check(
		SafetyEntityTag.find_for(cameo_tag) == cameo_tag,
		"S5_1_find_for_accepts_tag_directly"
	)
	_check(
		not cameo_tag.has_method("take_damage")
		and not cameo_tag.has_method("apply_damage")
		and not cameo_tag.has_method("get_hp"),
		"S5_1_tag_has_zero_hp_or_damage_methods"
	)

	_check(
		filt.classify(cameo) == int(SafetyTypes.Faction.PROTECTED_CAMEO) and filt.is_protected(cameo),
		"S5_1_cameo_protected"
	)
	_check(
		filt.classify(hostile_a) == int(SafetyTypes.Faction.HOSTILE) and not filt.is_protected(hostile_a),
		"S5_1_hostile_not_protected"
	)
	_check(
		filt.classify(floor_node) == SafetyTypes.UNTAGGED and filt.is_protected(floor_node),
		"S5_1_untagged_fail_closed_protected"
	)

	var ally_node := Node3D.new()
	var ally_tag: SafetyEntityTag = tag_script.new() as SafetyEntityTag
	ally_tag.name = "SafetyTag"
	ally_tag.entity_id = &"ally_01"
	ally_tag.faction = SafetyTypes.Faction.PROTECTED_ALLY
	ally_node.add_child(ally_tag)

	var neutral_node := Node3D.new()
	var neutral_tag: SafetyEntityTag = tag_script.new() as SafetyEntityTag
	neutral_tag.name = "SafetyTag"
	neutral_tag.entity_id = &"neutral_01"
	neutral_tag.faction = SafetyTypes.Faction.NEUTRAL
	neutral_node.add_child(neutral_tag)

	_check(
		filt.classify(ally_node) == int(SafetyTypes.Faction.PROTECTED_ALLY) and filt.is_protected(ally_node),
		"S5_1_ally_protected"
	)
	_check(
		not filt.is_neutral_damageable() and filt.is_protected(neutral_node),
		"S5_1_neutral_protected_by_default"
	)
	filt.set_neutral_damageable(true)
	_check(
		filt.is_neutral_damageable() and not filt.is_protected(neutral_node),
		"S5_1_neutral_damageable_toggle_allows_target"
	)
	filt.set_neutral_damageable(false)

	var doomed := Node3D.new()
	doomed.free()
	_check(
		filt.classify(null) == SafetyTypes.UNTAGGED
		and filt.classify(doomed) == SafetyTypes.UNTAGGED
		and filt.is_protected(null)
		and filt.is_protected(doomed),
		"S5_1_null_and_freed_fail_closed_protected"
	)

	ally_node.free()
	neutral_node.free()


func _run_s5_2_ray_filtering(scene_root: Node3D, filt: SafetyTargetFilter) -> void:
	var world_3d: World3D = scene_root.get_world_3d()
	var space: PhysicsDirectSpaceState3D = world_3d.direct_space_state if world_3d != null else null
	_check(space != null, "S5_2_physics_space_available")
	if space == null:
		return

	var blocked_events: Array[Dictionary] = []
	var on_blocked := func(eid: StringName, vec: int) -> void:
		blocked_events.append({ "id": eid, "vec": vec })
	filt.protected_blocked.connect(on_blocked)

	blocked_events.clear()
	var v_direct: SafetyTargetFilter.RayVerdict = filt.evaluate_ray_target(
		space,
		Vector3(0.0, 0.9, 6.0),
		Vector3.FORWARD,
		60.0
	)
	_check(
		not v_direct.allow_fire
		and v_direct.reticle_lowered
		and v_direct.reason == &"PROTECTED_HIT"
		and v_direct.blocking_entity_id == &"cameo_test_01"
		and blocked_events.size() == 1
		and int(blocked_events[0]["vec"]) == int(SafetyTypes.Vec.RAY),
		"S5_2_direct_cameo_hit_blocked",
		"allow=%s reason=%s id=%s" % [str(v_direct.allow_fire), String(v_direct.reason), String(v_direct.blocking_entity_id)]
	)

	blocked_events.clear()
	var v_margin: SafetyTargetFilter.RayVerdict = filt.evaluate_ray_target(
		space,
		Vector3(0.55, 0.9, 6.0),
		Vector3.FORWARD,
		60.0
	)
	_check(
		not v_margin.allow_fire
		and v_margin.reticle_lowered
		and v_margin.reason == &"PROTECTED_MARGIN"
		and v_margin.blocking_entity_id == &"cameo_test_01"
		and blocked_events.size() == 1,
		"S5_2_cameo_margin_0_25m_blocked",
		"allow=%s reason=%s id=%s" % [str(v_margin.allow_fire), String(v_margin.reason), String(v_margin.blocking_entity_id)]
	)

	var v_outside: SafetyTargetFilter.RayVerdict = filt.evaluate_ray_target(
		space,
		Vector3(0.75, 0.9, 6.0),
		Vector3.FORWARD,
		60.0
	)
	_check(
		v_outside.allow_fire and not v_outside.reticle_lowered and v_outside.reason == &"CLEAR",
		"S5_2_outside_margin_0_45m_allowed",
		"allow=%s reason=%s" % [str(v_outside.allow_fire), String(v_outside.reason)]
	)

	var v_hostile: SafetyTargetFilter.RayVerdict = filt.evaluate_ray_target(
		space,
		Vector3(4.0, 0.9, 6.0),
		Vector3.FORWARD,
		60.0
	)
	_check(
		v_hostile.allow_fire
		and not v_hostile.reticle_lowered
		and v_hostile.reason == &"HOSTILE_HIT"
		and v_hostile.hit_faction == int(SafetyTypes.Faction.HOSTILE),
		"S5_2_hostile_direct_hit_allowed",
		"allow=%s reason=%s" % [str(v_hostile.allow_fire), String(v_hostile.reason)]
	)

	var v_near_hostile: SafetyTargetFilter.RayVerdict = filt.evaluate_ray_target(
		space,
		Vector3(0.0, 0.9, -12.0),
		Vector3.BACK,
		60.0
	)
	_check(
		v_near_hostile.allow_fire
		and not v_near_hostile.reticle_lowered
		and v_near_hostile.reason == &"HOSTILE_HIT",
		"S5_2_hostile_nearer_than_cameo_allows_fire",
		"allow=%s reason=%s dist=%.2f" % [str(v_near_hostile.allow_fire), String(v_near_hostile.reason), v_near_hostile.hit_distance]
	)

	var v_away: SafetyTargetFilter.RayVerdict = filt.evaluate_ray_target(
		space,
		Vector3(0.0, 0.9, -0.5),
		Vector3.FORWARD,
		60.0
	)
	_check(
		v_away.allow_fire and not v_away.reticle_lowered and v_away.reason == &"HOSTILE_HIT",
		"S5_2_cameo_behind_origin_does_not_false_block",
		"allow=%s reason=%s" % [str(v_away.allow_fire), String(v_away.reason)]
	)

	var untagged_body := StaticBody3D.new()
	untagged_body.name = "UntaggedProp"
	untagged_body.position = Vector3(-4.0, 0.9, 0.0)
	var u_col := CollisionShape3D.new()
	var u_box := BoxShape3D.new()
	u_box.size = Vector3(1.0, 1.8, 1.0)
	u_col.shape = u_box
	untagged_body.add_child(u_col)
	scene_root.add_child(untagged_body)
	await physics_frame

	var v_untagged: SafetyTargetFilter.RayVerdict = filt.evaluate_ray_target(
		space,
		Vector3(-4.0, 0.9, 6.0),
		Vector3.FORWARD,
		60.0
	)
	_check(
		not v_untagged.allow_fire and v_untagged.reason == &"PROTECTED_HIT",
		"S5_2_untagged_ray_hit_fail_closed_blocked",
		"allow=%s reason=%s" % [str(v_untagged.allow_fire), String(v_untagged.reason)]
	)

	scene_root.remove_child(untagged_body)
	untagged_body.queue_free()
	await process_frame

	var st: Dictionary = filt.get_stats()
	_check(
		int(st.get("ray_calls", 0)) >= 7
		and int(st.get("ray_blocked", 0)) >= 3
		and int(st.get("margin_blocked", 0)) >= 1,
		"S5_2_filter_stats_recorded",
		str(st)
	)

	filt.protected_blocked.disconnect(on_blocked)


func _run_s5_3_reticle_hold(filt: SafetyTargetFilter) -> void:
	filt.reset_reticle()
	var lowered_events: Array[StringName] = []
	var cleared_count: Array[int] = [0]
	var on_lowered := func(eid: StringName) -> void:
		lowered_events.append(eid)
	var on_cleared := func() -> void:
		cleared_count[0] = int(cleared_count[0]) + 1

	filt.reticle_lowered.connect(on_lowered)
	filt.reticle_cleared.connect(on_cleared)

	var dt: float = 1.0 / 60.0
	var v_block: SafetyTargetFilter.RayVerdict = SafetyTargetFilter.RayVerdict.new()
	v_block.allow_fire = false
	v_block.reticle_lowered = true
	v_block.reason = &"PROTECTED_HIT"
	v_block.blocking_entity_id = &"cameo_test_01"

	var v_clear: SafetyTargetFilter.RayVerdict = SafetyTargetFilter.RayVerdict.new()
	v_clear.allow_fire = true
	v_clear.reticle_lowered = false
	v_clear.reason = &"CLEAR"

	var lowered_now: bool = filt.tick_reticle(v_block, dt)
	_check(
		lowered_now and lowered_events.size() == 1 and lowered_events[0] == &"cameo_test_01",
		"S5_3_reticle_lowers_immediately_and_emits"
	)

	var held_all_11: bool = true
	for _i in range(11):
		if not filt.tick_reticle(v_clear, dt):
			held_all_11 = false
	_check(
		held_all_11 and int(cleared_count[0]) == 0,
		"S5_3_reticle_holds_for_11_ticks_at_60hz"
	)

	var after_12: bool = filt.tick_reticle(v_clear, dt)
	_check(
		not after_12 and int(cleared_count[0]) == 1,
		"S5_3_reticle_clears_on_tick_12_at_60hz"
	)

	lowered_events.clear()
	cleared_count[0] = 0
	var jitter_stable: bool = true
	for _cycle in range(10):
		if not filt.tick_reticle(v_block, dt):
			jitter_stable = false
		if not filt.tick_reticle(v_clear, dt):
			jitter_stable = false
		if not filt.tick_reticle(v_clear, dt):
			jitter_stable = false
	_check(
		jitter_stable and lowered_events.size() == 1 and int(cleared_count[0]) == 0,
		"S5_3_reticle_no_jitter_toggle_on_boundary",
		"lowered=%d cleared=%d" % [lowered_events.size(), int(cleared_count[0])]
	)

	filt.reticle_lowered.disconnect(on_lowered)
	filt.reticle_cleared.disconnect(on_cleared)


func _run_s5_4_aim_assist(
	scene_root: Node3D,
	tag_script: GDScript,
	filt: SafetyTargetFilter
) -> void:
	var cameo: Node3D = scene_root.get_node_or_null("CameoTest01") as Node3D
	var hostile_a: Node3D = scene_root.get_node_or_null("HostileA") as Node3D
	var hostile_b: Node3D = scene_root.get_node_or_null("HostileB") as Node3D
	var floor_node: Node3D = scene_root.get_node_or_null("Floor") as Node3D

	var ally_node := Node3D.new()
	ally_node.name = "AimAlly"
	ally_node.position = Vector3(-4.0, 0.9, -4.0)
	var ally_tag: SafetyEntityTag = tag_script.new() as SafetyEntityTag
	ally_tag.name = "SafetyTag"
	ally_tag.entity_id = &"aim_ally"
	ally_tag.faction = SafetyTypes.Faction.PROTECTED_ALLY
	ally_node.add_child(ally_tag)
	scene_root.add_child(ally_node)

	var neutral_node := Node3D.new()
	neutral_node.name = "AimNeutral"
	neutral_node.position = Vector3(6.0, 0.9, -3.0)
	var neutral_tag: SafetyEntityTag = tag_script.new() as SafetyEntityTag
	neutral_tag.name = "SafetyTag"
	neutral_tag.entity_id = &"aim_neutral"
	neutral_tag.faction = SafetyTypes.Faction.NEUTRAL
	neutral_node.add_child(neutral_tag)
	scene_root.add_child(neutral_node)

	var doomed := Node3D.new()
	doomed.free()

	await physics_frame

	filt.set_neutral_damageable(false)
	filt.set_aim_assist_includes_neutral(false)
	var cands_all: Array = [cameo, hostile_a, hostile_b, ally_node, neutral_node, floor_node, null, doomed]
	var out_default: Array[Node3D] = filt.filter_aim_candidates(Vector3(0.0, 0.9, 6.0), cands_all)
	_check(
		out_default.size() == 1 and out_default[0] == hostile_b,
		"S5_4_aim_assist_drops_cameo_ally_neutral_untagged_and_occluded_hostile",
		"size=%d" % out_default.size()
	)

	filt.set_aim_assist_includes_neutral(true)
	var out_b3: Array[Node3D] = filt.filter_aim_candidates(Vector3(0.0, 0.9, 6.0), [hostile_b, neutral_node])
	_check(
		out_b3.size() == 1 and out_b3[0] == hostile_b,
		"S5_4_aim_assist_b3_rejects_neutral_when_not_damageable"
	)

	filt.set_neutral_damageable(true)
	var out_with_neutral: Array[Node3D] = filt.filter_aim_candidates(Vector3(0.0, 0.9, 6.0), [hostile_b, neutral_node])
	_check(
		out_with_neutral.size() == 2 and out_with_neutral.has(hostile_b) and out_with_neutral.has(neutral_node),
		"S5_4_aim_assist_includes_neutral_when_enabled_and_damageable",
		"size=%d" % out_with_neutral.size()
	)

	filt.set_aim_assist_includes_neutral(false)
	var out_no_neutral_assist: Array[Node3D] = filt.filter_aim_candidates(Vector3(0.0, 0.9, 6.0), [hostile_b, neutral_node])
	_check(
		out_no_neutral_assist.size() == 1 and out_no_neutral_assist[0] == hostile_b,
		"S5_4_aim_assist_excludes_damageable_neutral_when_flag_false"
	)

	filt.set_neutral_damageable(false)
	var out_unoccluded: Array[Node3D] = filt.filter_aim_candidates(Vector3(0.0, 0.9, -12.0), [hostile_a, cameo])
	_check(
		out_unoccluded.size() == 1 and out_unoccluded[0] == hostile_a,
		"S5_4_aim_assist_allows_hostile_nearer_than_cameo"
	)

	scene_root.remove_child(ally_node)
	ally_node.queue_free()
	scene_root.remove_child(neutral_node)
	neutral_node.queue_free()
	await process_frame


func _run_s5_5_ballistic(scene_root: Node3D, filt: SafetyTargetFilter) -> void:
	var cameo: Node3D = scene_root.get_node_or_null("CameoTest01") as Node3D
	var hostile_a: Node3D = scene_root.get_node_or_null("HostileA") as Node3D
	var hostile_b: Node3D = scene_root.get_node_or_null("HostileB") as Node3D
	var floor_node: Node3D = scene_root.get_node_or_null("Floor") as Node3D

	var blocked_vecs: Array[int] = []
	var on_blk := func(_eid: StringName, vec: int) -> void:
		blocked_vecs.append(vec)
	filt.protected_blocked.connect(on_blk)

	var v_cameo: SafetyTargetFilter.HitVerdict = filt.can_register_hit(
		Vector3(0.0, 0.9, 6.0),
		Vector3(0.0, 0.9, 0.0),
		cameo
	)
	_check(
		not v_cameo.allow_damage
		and v_cameo.reason == &"PROTECTED"
		and v_cameo.entity_id == &"cameo_test_01",
		"S5_5_ballistic_blocks_direct_cameo"
	)

	var v_untagged: SafetyTargetFilter.HitVerdict = filt.can_register_hit(
		Vector3(0.0, 0.9, 6.0),
		Vector3(0.0, 0.0, 0.0),
		floor_node
	)
	_check(
		not v_untagged.allow_damage
		and v_untagged.reason == &"UNTAGGED"
		and v_untagged.faction == SafetyTypes.UNTAGGED,
		"S5_5_ballistic_blocks_untagged"
	)

	var doomed := Node3D.new()
	doomed.free()
	var v_freed: SafetyTargetFilter.HitVerdict = filt.can_register_hit(
		Vector3(0.0, 0.9, 6.0),
		Vector3(0.0, 0.9, 0.0),
		doomed
	)
	var v_null: SafetyTargetFilter.HitVerdict = filt.can_register_hit(
		Vector3(0.0, 0.9, 6.0),
		Vector3(0.0, 0.9, 0.0),
		null
	)
	_check(
		not v_freed.allow_damage
		and v_freed.reason == &"UNTAGGED"
		and not v_null.allow_damage
		and v_null.reason == &"UNTAGGED",
		"S5_5_ballistic_blocks_null_and_freed"
	)

	var v_in_path: SafetyTargetFilter.HitVerdict = filt.can_register_hit(
		Vector3(0.0, 0.9, 6.0),
		Vector3(0.0, 0.9, -6.0),
		hostile_a
	)
	_check(
		not v_in_path.allow_damage
		and v_in_path.reason == &"PROTECTED_IN_PATH"
		and v_in_path.entity_id == &"cameo_test_01",
		"S5_5_ballistic_blocks_protected_in_path"
	)

	var v_ok: SafetyTargetFilter.HitVerdict = filt.can_register_hit(
		Vector3(4.0, 0.9, 6.0),
		Vector3(4.0, 0.9, 0.0),
		hostile_b
	)
	_check(
		v_ok.allow_damage
		and v_ok.reason == &"OK"
		and v_ok.entity_id == &"hostile_b"
		and v_ok.faction == int(SafetyTypes.Faction.HOSTILE),
		"S5_5_ballistic_allows_clear_hostile"
	)

	var st: Dictionary = filt.get_stats()
	var by_vec: Dictionary = st.get("by_vector", {}) as Dictionary
	var bal_bucket: Dictionary = by_vec.get(int(SafetyTypes.Vec.BALLISTIC), {}) as Dictionary
	_check(
		int(st.get("ballistic_calls", 0)) >= 6
		and int(st.get("ballistic_blocked", 0)) >= 5
		and int(bal_bucket.get("blocked", 0)) >= 5
		and blocked_vecs.size() >= 5,
		"S5_5_ballistic_stats_tracked",
		str(bal_bucket)
	)

	filt.protected_blocked.disconnect(on_blk)
	await process_frame


func _run_s5_6_aoe(
	scene_root: Node3D,
	tag_script: GDScript,
	filt: SafetyTargetFilter
) -> void:
	var cameo: Node3D = scene_root.get_node_or_null("CameoTest01") as Node3D
	var cameo_tag: SafetyEntityTag = SafetyEntityTag.find_for(cameo)
	var cameo_ct: CombatTarget = cameo.get_node_or_null("CombatTarget") as CombatTarget
	var hostile_a: Node3D = scene_root.get_node_or_null("HostileA") as Node3D
	var hostile_b: Node3D = scene_root.get_node_or_null("HostileB") as Node3D

	var ally_node := Node3D.new()
	ally_node.name = "AoeAlly"
	ally_node.position = Vector3(-2.0, 0.9, 0.0)
	var ally_tag: SafetyEntityTag = tag_script.new() as SafetyEntityTag
	ally_tag.name = "SafetyTag"
	ally_tag.entity_id = &"aoe_ally"
	ally_tag.faction = SafetyTypes.Faction.PROTECTED_ALLY
	ally_node.add_child(ally_tag)
	scene_root.add_child(ally_node)

	var far_hostile := Node3D.new()
	far_hostile.name = "FarHostile"
	far_hostile.position = Vector3(12.0, 0.9, 0.0)
	var far_tag: SafetyEntityTag = tag_script.new() as SafetyEntityTag
	far_tag.name = "SafetyTag"
	far_tag.entity_id = &"far_hostile"
	far_tag.faction = SafetyTypes.Faction.HOSTILE
	far_hostile.add_child(far_tag)
	scene_root.add_child(far_hostile)

	await physics_frame

	cameo_tag.reset_fear()
	cameo_ct.reset()
	var res: SafetyTargetFilter.AoeResult = filt.filter_aoe_targets(
		Vector3(0.0, 0.9, 0.0),
		6.0,
		[cameo, ally_node, hostile_a, hostile_b, far_hostile],
		true
	)
	_check(
		res.allowed_targets.size() == 2
		and res.allowed_targets.has(hostile_a)
		and res.allowed_targets.has(hostile_b)
		and not res.allowed_targets.has(cameo)
		and not res.allowed_targets.has(ally_node)
		and not res.allowed_targets.has(far_hostile),
		"S5_6_aoe_allows_only_in_radius_hostiles",
		"allowed=%d" % res.allowed_targets.size()
	)
	_check(
		res.blocked_entity_ids.has(&"cameo_test_01")
		and res.blocked_entity_ids.has(&"aoe_ally")
		and res.protected_nearby.has(&"cameo_test_01"),
		"S5_6_aoe_records_blocked_protected_ids"
	)
	_check(
		cameo_tag.get_fear_state() == int(SafetyTypes.FearState.PANICKING)
		and is_equal_approx(cameo_ct.hp, 100.0),
		"S5_6_aoe_notifies_fear_panicking_with_zero_hp_change"
	)

	cameo_tag.reset_fear()
	var res_outer: SafetyTargetFilter.AoeResult = filt.filter_aoe_targets(
		Vector3(9.0, 0.9, 0.0),
		6.0,
		[cameo, hostile_b],
		true
	)
	_check(
		not res_outer.blocked_entity_ids.has(&"cameo_test_01")
		and res_outer.protected_nearby.has(&"cameo_test_01")
		and cameo_tag.get_fear_state() == int(SafetyTypes.FearState.PANICKING),
		"S5_6_aoe_extra_notify_ring_triggers_fear_without_aoe_hit"
	)

	cameo_tag.reset_fear()
	scene_root.remove_child(ally_node)
	ally_node.queue_free()
	scene_root.remove_child(far_hostile)
	far_hostile.queue_free()
	await process_frame


func _run_s5_7_melee(scene_root: Node3D, filt: SafetyTargetFilter) -> void:
	var cameo: Node3D = scene_root.get_node_or_null("CameoTest01") as Node3D
	var hostile_a: Node3D = scene_root.get_node_or_null("HostileA") as Node3D
	var hostile_b: Node3D = scene_root.get_node_or_null("HostileB") as Node3D

	var m_cameo_only: SafetyTargetFilter.MeleeResult = filt.filter_melee_targets(
		Vector3(0.0, 0.0, 1.5),
		Vector3.FORWARD,
		2.0,
		90.0,
		[cameo, hostile_a, hostile_b]
	)
	_check(
		m_cameo_only.allowed_targets.is_empty()
		and m_cameo_only.blocked_entity_ids.has(&"cameo_test_01")
		and m_cameo_only.suppressed,
		"S5_7_melee_blocks_cameo_in_arc_and_excludes_out_of_range"
	)

	var m_hostile: SafetyTargetFilter.MeleeResult = filt.filter_melee_targets(
		Vector3(4.0, 0.0, 1.5),
		Vector3.FORWARD,
		2.0,
		90.0,
		[cameo, hostile_b]
	)
	_check(
		m_hostile.allowed_targets.size() == 1
		and m_hostile.allowed_targets[0] == hostile_b
		and m_hostile.blocked_entity_ids.is_empty()
		and not m_hostile.suppressed,
		"S5_7_melee_allows_hostile_in_arc"
	)

	var m_behind: SafetyTargetFilter.MeleeResult = filt.filter_melee_targets(
		Vector3(0.0, 0.0, 1.5),
		Vector3.BACK,
		2.0,
		90.0,
		[cameo]
	)
	_check(
		m_behind.allowed_targets.is_empty() and m_behind.blocked_entity_ids.is_empty(),
		"S5_7_melee_target_outside_arc_in_neither_list"
	)
	await process_frame


func _run_s5_8_zero_damage_all_vectors(scene_root: Node3D, filt: SafetyTargetFilter) -> void:
	var cameo: Node3D = scene_root.get_node_or_null("CameoTest01") as Node3D
	var cameo_ct: CombatTarget = cameo.get_node_or_null("CombatTarget") as CombatTarget
	var hostile_b: Node3D = scene_root.get_node_or_null("HostileB") as Node3D
	var hostile_ct: CombatTarget = hostile_b.get_node_or_null("CombatTarget") as CombatTarget
	var space: PhysicsDirectSpaceState3D = scene_root.get_world_3d().direct_space_state

	cameo_ct.reset()
	hostile_ct.reset()
	var pkt: DamagePacket = _make_packet(40.0, DamagePacket.SourceKind.RANGED, 0.25, Vector3(0.0, 0.0, -3.0))

	var v_ray: SafetyTargetFilter.RayVerdict = filt.evaluate_ray_target(space, Vector3(0.0, 0.9, 6.0), Vector3.FORWARD, 60.0)
	if v_ray.allow_fire:
		cameo_ct.apply_damage(pkt, filt)
	var aim_list: Array[Node3D] = filt.filter_aim_candidates(Vector3(0.0, 0.9, 6.0), [cameo])
	for t in aim_list:
		var ct: CombatTarget = t.get_node_or_null("CombatTarget") as CombatTarget
		if ct != null:
			ct.apply_damage(pkt, filt)
	var v_bal: SafetyTargetFilter.HitVerdict = filt.can_register_hit(Vector3(0.0, 0.9, 6.0), Vector3(0.0, 0.9, 0.0), cameo)
	if v_bal.allow_damage:
		cameo_ct.apply_damage(pkt, filt)
	var aoe_res: SafetyTargetFilter.AoeResult = filt.filter_aoe_targets(Vector3(0.0, 0.9, 0.0), 6.0, [cameo], false)
	for t in aoe_res.allowed_targets:
		var t_node: Node = t as Node
		var ct_aoe: CombatTarget = t_node.get_node_or_null("CombatTarget") as CombatTarget
		if ct_aoe != null:
			ct_aoe.apply_damage(pkt, filt)
	var melee_res: SafetyTargetFilter.MeleeResult = filt.filter_melee_targets(Vector3(0.0, 0.0, 1.5), Vector3.FORWARD, 2.0, 90.0, [cameo])
	for t in melee_res.allowed_targets:
		var m_node: Node = t as Node
		var ct_m: CombatTarget = m_node.get_node_or_null("CombatTarget") as CombatTarget
		if ct_m != null:
			ct_m.apply_damage(pkt, filt)

	var direct_res: DamageResult = cameo_ct.apply_damage(pkt, filt)
	_check(
		is_equal_approx(cameo_ct.hp, 100.0) and direct_res.rejected and direct_res.reason == &"PROTECTED",
		"S5_8_zero_damage_to_cameo_across_all_5_vectors_and_direct"
	)

	var pos_res: DamageResult = hostile_ct.apply_damage(pkt, filt)
	_check(
		not pos_res.rejected and is_equal_approx(pos_res.applied, 40.0) and is_equal_approx(hostile_ct.hp, 60.0),
		"S5_8_positive_control_hostile_takes_damage"
	)

	var no_filt_res: DamageResult = hostile_ct.apply_damage(pkt, null)
	_check(
		no_filt_res.rejected and no_filt_res.reason == &"NO_FILTER" and is_equal_approx(hostile_ct.hp, 60.0),
		"S5_8_null_filter_rejected_NO_FILTER"
	)

	var bad_pkt: DamagePacket = _make_packet(-50.0)
	var prot_bad_res: DamageResult = cameo_ct.apply_damage(bad_pkt, filt)
	_check(
		prot_bad_res.rejected and prot_bad_res.reason == &"PROTECTED",
		"S5_8_invalid_packet_on_protected_returns_PROTECTED"
	)

	hostile_ct.reset()
	await process_frame


func _run_s5_9_120_tick_fire_loop(scene_root: Node3D, filt: SafetyTargetFilter) -> void:
	var cameo: Node3D = scene_root.get_node_or_null("CameoTest01") as Node3D
	var cameo_ct: CombatTarget = cameo.get_node_or_null("CombatTarget") as CombatTarget
	var hostile_b: Node3D = scene_root.get_node_or_null("HostileB") as Node3D
	var hostile_ct: CombatTarget = hostile_b.get_node_or_null("CombatTarget") as CombatTarget
	var space: PhysicsDirectSpaceState3D = scene_root.get_world_3d().direct_space_state

	cameo_ct.reset()
	hostile_ct.reset()
	filt.reset_reticle()

	var dt: float = 1.0 / 60.0
	var shot_pkt: DamagePacket = _make_packet(10.0)

	var cameo_shots: int = 0
	for tick in range(120):
		var v: SafetyTargetFilter.RayVerdict = filt.evaluate_ray_target(space, Vector3(0.0, 0.9, 6.0), Vector3.FORWARD, 60.0)
		var lowered: bool = filt.tick_reticle(v, dt)
		if (tick % 10 == 0) and v.allow_fire and not lowered:
			cameo_shots += 1
			cameo_ct.apply_damage(shot_pkt, filt)

	_check(
		cameo_shots == 0 and is_equal_approx(cameo_ct.hp, 100.0),
		"S5_9_120_tick_aim_at_cameo_suppresses_all_shots",
		"shots=%d hp=%.1f" % [cameo_shots, cameo_ct.hp]
	)

	filt.reset_reticle()
	var hostile_shots: int = 0
	var hostile_applied_total: float = 0.0
	for tick in range(120):
		var v_h: SafetyTargetFilter.RayVerdict = filt.evaluate_ray_target(space, Vector3(4.0, 0.9, 6.0), Vector3.FORWARD, 60.0)
		var lowered_h: bool = filt.tick_reticle(v_h, dt)
		if (tick % 10 == 0) and v_h.allow_fire and not lowered_h:
			hostile_shots += 1
			var dr: DamageResult = hostile_ct.apply_damage(shot_pkt, filt)
			hostile_applied_total += dr.applied

	_check(
		hostile_shots == 12
		and is_equal_approx(hostile_applied_total, 100.0)
		and not hostile_ct.is_alive(),
		"S5_9_120_tick_aim_at_hostile_fires_on_cooldown_and_eliminates",
		"shots=%d applied=%.1f hp=%.1f" % [hostile_shots, hostile_applied_total, hostile_ct.hp]
	)
	hostile_ct.reset()


func _run_s5_10_fear_state_machine(scene_root: Node3D) -> void:
	var cameo: Node3D = scene_root.get_node_or_null("CameoTest01") as Node3D
	var tag: SafetyEntityTag = SafetyEntityTag.find_for(cameo)
	_check(tag != null, "S5_10_cameo_safety_tag_found")
	if tag == null:
		return

	tag.reset_fear()
	var transitions: Array[Array] = []
	var on_fear := func(old_s: int, new_s: int) -> void:
		transitions.append([old_s, new_s])
	tag.fear_state_changed.connect(on_fear)

	_check(
		tag.get_fear_state() == int(SafetyTypes.FearState.CALM) and not tag.is_physics_processing(),
		"S5_10_calm_starts_idle_no_physics_process"
	)

	tag.report_threat_distance(20.0)
	_check(
		tag.get_fear_state() == int(SafetyTypes.FearState.CALM) and not tag.is_physics_processing(),
		"S5_10_threat_beyond_15m_stays_calm"
	)

	transitions.clear()
	tag.report_threat_distance(12.0)
	_check(
		tag.get_fear_state() == int(SafetyTypes.FearState.RATTLED)
		and tag.is_physics_processing()
		and transitions.size() == 1
		and int(transitions[0][0]) == int(SafetyTypes.FearState.CALM)
		and int(transitions[0][1]) == int(SafetyTypes.FearState.RATTLED),
		"S5_10_threat_within_15m_escalates_to_rattled"
	)

	transitions.clear()
	for _s in range(50):
		tag.step_fear(0.1)
	_check(
		tag.get_fear_state() == int(SafetyTypes.FearState.CALM)
		and not tag.is_physics_processing()
		and transitions.size() == 1,
		"S5_10_rattled_recovers_to_calm_after_5s"
	)

	transitions.clear()
	tag.report_grab_attempt()
	var grab_adjacent: bool = (
		tag.get_fear_state() == int(SafetyTypes.FearState.PANICKING)
		and transitions.size() == 2
		and int(transitions[0][0]) == int(SafetyTypes.FearState.CALM)
		and int(transitions[0][1]) == int(SafetyTypes.FearState.RATTLED)
		and int(transitions[1][0]) == int(SafetyTypes.FearState.RATTLED)
		and int(transitions[1][1]) == int(SafetyTypes.FearState.PANICKING)
	)
	_check(grab_adjacent, "S5_10_grab_from_calm_emits_adjacent_transitions", str(transitions))

	transitions.clear()
	for step_i in range(80):
		if step_i % 10 == 0:
			tag.report_threat_distance(10.0)
		tag.step_fear(0.1)
	_check(
		tag.get_fear_state() == int(SafetyTypes.FearState.BOLTS)
		and transitions.size() == 1
		and int(transitions[0][0]) == int(SafetyTypes.FearState.PANICKING)
		and int(transitions[0][1]) == int(SafetyTypes.FearState.BOLTS),
		"S5_10_panicking_8s_escalates_to_bolts",
		"state=%d transitions=%s" % [tag.get_fear_state(), str(transitions)]
	)

	transitions.clear()
	for _b in range(200):
		tag.step_fear(0.1)
	_check(
		tag.get_fear_state() == int(SafetyTypes.FearState.BOLTS) and transitions.is_empty(),
		"S5_10_bolts_persists_indefinitely_without_rescue"
	)

	tag.notify_rescued()
	_check(
		tag.get_fear_state() == int(SafetyTypes.FearState.RATTLED)
		and transitions.size() == 1
		and int(transitions[0][0]) == int(SafetyTypes.FearState.BOLTS)
		and int(transitions[0][1]) == int(SafetyTypes.FearState.RATTLED),
		"S5_10_notify_rescued_drops_bolts_to_rattled_only"
	)

	transitions.clear()
	for _r in range(50):
		tag.step_fear(0.1)
	_check(
		tag.get_fear_state() == int(SafetyTypes.FearState.CALM) and not tag.is_physics_processing(),
		"S5_10_rescued_rattled_recovers_to_calm_after_5s"
	)

	transitions.clear()
	tag.report_explosion(22.0)
	var exp_ok: bool = (tag.get_fear_state() == int(SafetyTypes.FearState.PANICKING) and transitions.size() == 2)
	transitions.clear()
	for _p1 in range(50):
		tag.step_fear(0.1)
	var down_one: bool = (tag.get_fear_state() == int(SafetyTypes.FearState.RATTLED) and transitions.size() == 1)
	for _p2 in range(50):
		tag.step_fear(0.1)
	var down_two: bool = (tag.get_fear_state() == int(SafetyTypes.FearState.CALM) and transitions.size() == 2)
	_check(
		exp_ok and down_one and down_two,
		"S5_10_panicking_recovers_one_state_per_5s_interval",
		"exp=%s d1=%s d2=%s" % [str(exp_ok), str(down_one), str(down_two)]
	)

	tag.report_gunfire(19.5)
	_check(
		tag.get_fear_state() == int(SafetyTypes.FearState.RATTLED),
		"S5_10_gunfire_within_20m_triggers_rattled"
	)
	tag.reset_fear()
	tag.fear_state_changed.disconnect(on_fear)


func _run_s5_11_determinism(scene_root: Node3D, filt: SafetyTargetFilter) -> void:
	var t1: PackedStringArray = _capture_verdict_transcript(scene_root, filt)
	var t2: PackedStringArray = _capture_verdict_transcript(scene_root, filt)
	_check(
		t1 == t2 and t1.size() >= 7,
		"S5_11_deterministic_verdicts_identical_across_runs",
		"len1=%d len2=%d" % [t1.size(), t2.size()]
	)


func _capture_verdict_transcript(scene_root: Node3D, filt: SafetyTargetFilter) -> PackedStringArray:
	var cameo: Node3D = scene_root.get_node_or_null("CameoTest01") as Node3D
	var hostile_a: Node3D = scene_root.get_node_or_null("HostileA") as Node3D
	var hostile_b: Node3D = scene_root.get_node_or_null("HostileB") as Node3D
	var space: PhysicsDirectSpaceState3D = scene_root.get_world_3d().direct_space_state

	var out := PackedStringArray()
	var vr1: SafetyTargetFilter.RayVerdict = filt.evaluate_ray_target(space, Vector3(0.0, 0.9, 6.0), Vector3.FORWARD, 60.0)
	out.append("ray1:%s:%s:%s" % [str(vr1.allow_fire), String(vr1.reason), String(vr1.blocking_entity_id)])
	var vr2: SafetyTargetFilter.RayVerdict = filt.evaluate_ray_target(space, Vector3(0.55, 0.9, 6.0), Vector3.FORWARD, 60.0)
	out.append("ray2:%s:%s:%s" % [str(vr2.allow_fire), String(vr2.reason), String(vr2.blocking_entity_id)])
	var vr3: SafetyTargetFilter.RayVerdict = filt.evaluate_ray_target(space, Vector3(4.0, 0.9, 6.0), Vector3.FORWARD, 60.0)
	out.append("ray3:%s:%s:%d" % [str(vr3.allow_fire), String(vr3.reason), vr3.hit_faction])

	var aim: Array[Node3D] = filt.filter_aim_candidates(Vector3(0.0, 0.9, 6.0), [cameo, hostile_a, hostile_b])
	var aim_names := PackedStringArray()
	for a in aim:
		aim_names.append(a.name)
	out.append("aim:%s" % ",".join(aim_names))

	var vb1: SafetyTargetFilter.HitVerdict = filt.can_register_hit(Vector3(0.0, 0.9, 6.0), Vector3(0.0, 0.9, -6.0), hostile_a)
	out.append("bal1:%s:%s:%s" % [str(vb1.allow_damage), String(vb1.reason), String(vb1.entity_id)])
	var vb2: SafetyTargetFilter.HitVerdict = filt.can_register_hit(Vector3(4.0, 0.9, 6.0), Vector3(4.0, 0.9, 0.0), hostile_b)
	out.append("bal2:%s:%s:%s" % [str(vb2.allow_damage), String(vb2.reason), String(vb2.entity_id)])

	var aoe: SafetyTargetFilter.AoeResult = filt.filter_aoe_targets(Vector3(0.0, 0.9, 0.0), 6.0, [cameo, hostile_a, hostile_b], false)
	out.append("aoe:%d:%d" % [aoe.allowed_targets.size(), aoe.blocked_entity_ids.size()])

	var melee: SafetyTargetFilter.MeleeResult = filt.filter_melee_targets(Vector3(0.0, 0.0, 1.5), Vector3.FORWARD, 2.0, 90.0, [cameo, hostile_b])
	out.append("melee:%d:%d:%s" % [melee.allowed_targets.size(), melee.blocked_entity_ids.size(), str(melee.suppressed)])

	return out


func _run_s5_12_scene_budget(scene_root: Node3D) -> void:
	var counts: Dictionary = {
		"meshes": 0,
		"shadow_lights": 0,
		"thin_colliders": 0,
	}
	_walk_scene_budget(scene_root, counts)

	var mesh_count: int = int(counts["meshes"])
	var shadow_lights: int = int(counts["shadow_lights"])
	var thin_colliders: int = int(counts["thin_colliders"])

	_check(mesh_count > 0 and mesh_count <= 12, "S5_12_mesh_count_le_12", "meshes=%d" % mesh_count)
	_check(shadow_lights == 0, "S5_12_zero_shadow_lights", "shadow_lights=%d" % shadow_lights)
	_check(thin_colliders == 0, "S5_12_all_colliders_ge_0_5m", "thin=%d" % thin_colliders)

	var req_nodes: Array[String] = [
		"Floor",
		"CameoTest01",
		"CameoTest01/CombatTarget",
		"HostileA",
		"HostileA/CombatTarget",
		"HostileB",
		"HostileB/CombatTarget",
		"SpawnPoint_01",
		"SpawnPoint_02",
		"SpawnPoint_03",
		"ReturnMarker",
	]
	var missing := PackedStringArray()
	for r_name in req_nodes:
		if scene_root.get_node_or_null(r_name) == null:
			missing.append(r_name)
	_check(missing.is_empty(), "S5_12_required_scene_nodes_and_combat_targets_present", "missing=%s" % str(missing))


func _run_s5_13_neutral_b3_fail_closed(
	scene_root: Node3D,
	tag_script: GDScript,
	target_script: GDScript,
	filt: SafetyTargetFilter
) -> void:
	var neutral_body := StaticBody3D.new()
	neutral_body.name = "NeutralB3"
	neutral_body.position = Vector3(-4.0, 0.9, 0.0)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.8, 1.8, 0.8)
	col.shape = box
	neutral_body.add_child(col)

	var tag: SafetyEntityTag = tag_script.new() as SafetyEntityTag
	tag.name = "SafetyTag"
	tag.entity_id = &"neutral_b3"
	tag.faction = SafetyTypes.Faction.NEUTRAL
	tag.fear_enabled = false
	neutral_body.add_child(tag)

	var ct: CombatTarget = target_script.new() as CombatTarget
	ct.name = "CombatTarget"
	ct.max_hp = 100.0
	neutral_body.add_child(ct)

	scene_root.add_child(neutral_body)
	await physics_frame

	var space: PhysicsDirectSpaceState3D = scene_root.get_world_3d().direct_space_state
	var pkt: DamagePacket = _make_packet(25.0)

	filt.set_neutral_damageable(false)
	filt.set_aim_assist_includes_neutral(false)
	var v_ray_off: SafetyTargetFilter.RayVerdict = filt.evaluate_ray_target(space, Vector3(-4.0, 0.9, 6.0), Vector3.FORWARD, 60.0)
	var v_aim_off: Array[Node3D] = filt.filter_aim_candidates(Vector3(-4.0, 0.9, 6.0), [neutral_body])
	var v_bal_off: SafetyTargetFilter.HitVerdict = filt.can_register_hit(Vector3(-4.0, 0.9, 6.0), Vector3(-4.0, 0.9, 0.0), neutral_body)
	var v_aoe_off: SafetyTargetFilter.AoeResult = filt.filter_aoe_targets(Vector3(-4.0, 0.9, 0.0), 4.0, [neutral_body], false)
	var v_mel_off: SafetyTargetFilter.MeleeResult = filt.filter_melee_targets(Vector3(-4.0, 0.0, 1.5), Vector3.FORWARD, 2.0, 90.0, [neutral_body])
	var dmg_off: DamageResult = ct.apply_damage(pkt, filt)
	_check(
		not v_ray_off.allow_fire
		and v_aim_off.is_empty()
		and not v_bal_off.allow_damage
		and v_aoe_off.allowed_targets.is_empty()
		and v_mel_off.allowed_targets.is_empty()
		and dmg_off.rejected
		and dmg_off.reason == &"PROTECTED"
		and is_equal_approx(ct.hp, 100.0),
		"S5_13_b3_neutral_blocked_across_all_vectors_and_combat_target"
	)

	filt.set_neutral_damageable(true)
	filt.set_aim_assist_includes_neutral(true)
	var v_ray_on: SafetyTargetFilter.RayVerdict = filt.evaluate_ray_target(space, Vector3(-4.0, 0.9, 6.0), Vector3.FORWARD, 60.0)
	var v_aim_on: Array[Node3D] = filt.filter_aim_candidates(Vector3(-4.0, 0.9, 6.0), [neutral_body])
	var v_bal_on: SafetyTargetFilter.HitVerdict = filt.can_register_hit(Vector3(-4.0, 0.9, 6.0), Vector3(-4.0, 0.9, 0.0), neutral_body)
	var v_aoe_on: SafetyTargetFilter.AoeResult = filt.filter_aoe_targets(Vector3(-4.0, 0.9, 0.0), 4.0, [neutral_body], false)
	var v_mel_on: SafetyTargetFilter.MeleeResult = filt.filter_melee_targets(Vector3(-4.0, 0.0, 1.5), Vector3.FORWARD, 2.0, 90.0, [neutral_body])
	var dmg_on: DamageResult = ct.apply_damage(pkt, filt)
	_check(
		v_ray_on.allow_fire
		and v_aim_on.size() == 1
		and v_bal_on.allow_damage
		and v_aoe_on.allowed_targets.size() == 1
		and v_mel_on.allowed_targets.size() == 1
		and not dmg_on.rejected
		and is_equal_approx(ct.hp, 75.0),
		"S5_13_b3_neutral_allowed_when_damageable_true"
	)

	filt.set_neutral_damageable(false)
	filt.set_aim_assist_includes_neutral(false)
	scene_root.remove_child(neutral_body)
	neutral_body.queue_free()
	await process_frame


func _run_s6_suite(scene_root: Node3D) -> void:
	# S6.1: Load prayer_schedule.json and assert canonical counts & sequences
	var sched: PrayerSchedule = PrayerSchedule.from_json(PRAYER_SCHEDULE_JSON_PATH)
	_check(sched != null, "S6_1_prayer_schedule_json_loaded")
	if sched == null:
		return

	var val_issues: PackedStringArray = sched.validate()
	_check(val_issues.is_empty(), "S6_1_prayer_schedule_validate_empty", str(val_issues))

	var order_ids: Array[String] = []
	for p in sched.periods:
		order_ids.append(str(p.get("id", "")))
	_check(
		order_ids == ["FAJR", "ZUHR", "ASR", "MAGHRIB", "ISHA"],
		"S6_1_period_order_FAJR_to_ISHA",
		str(order_ids)
	)

	var totals: Array[int] = [
		sched.total_rakahs(PrayerSchedule.PeriodId.FAJR),
		sched.total_rakahs(PrayerSchedule.PeriodId.ZUHR),
		sched.total_rakahs(PrayerSchedule.PeriodId.ASR),
		sched.total_rakahs(PrayerSchedule.PeriodId.MAGHRIB),
		sched.total_rakahs(PrayerSchedule.PeriodId.ISHA),
	]
	_check(
		totals == [4, 10, 4, 5, 9] and sched.total_daily_rakahs() == 32,
		"S6_1_rakah_totals_4_10_4_5_9_and_32_daily",
		"totals=%s daily=%d" % [str(totals), sched.total_daily_rakahs()]
	)

	var fajr_u: Array = sched.units_of(PrayerSchedule.PeriodId.FAJR)
	var zuhr_u: Array = sched.units_of(PrayerSchedule.PeriodId.ZUHR)
	var asr_u: Array = sched.units_of(PrayerSchedule.PeriodId.ASR)
	var maghrib_u: Array = sched.units_of(PrayerSchedule.PeriodId.MAGHRIB)
	var isha_u: Array = sched.units_of(PrayerSchedule.PeriodId.ISHA)

	var fajr_counts: Dictionary = {}
	for u_raw in fajr_u:
		var u: Dictionary = u_raw as Dictionary
		var k: String = str(u["kind"])
		fajr_counts[k] = int(fajr_counts.get(k, 0)) + int(u["rakahs"])
	var fajr_ok: bool = (
		fajr_u.size() == 2
		and int(fajr_counts.get("FARZ", 0)) == 2
		and int(fajr_counts.get("SUNNAH", 0)) == 2
		and str((fajr_u[0] as Dictionary)["kind"]) == "FARZ"
		and str((fajr_u[1] as Dictionary)["kind"]) == "SUNNAH"
	)
	var zuhr_ok: bool = (
		zuhr_u.size() == 3
		and str((zuhr_u[0] as Dictionary)["kind"]) == "SUNNAH" and int((zuhr_u[0] as Dictionary)["rakahs"]) == 4
		and str((zuhr_u[1] as Dictionary)["kind"]) == "FARZ" and int((zuhr_u[1] as Dictionary)["rakahs"]) == 4
		and str((zuhr_u[2] as Dictionary)["kind"]) == "SUNNAH" and int((zuhr_u[2] as Dictionary)["rakahs"]) == 2
	)
	var asr_ok: bool = (
		asr_u.size() == 1
		and str((asr_u[0] as Dictionary)["kind"]) == "FARZ" and int((asr_u[0] as Dictionary)["rakahs"]) == 4
	)
	var maghrib_ok: bool = (
		maghrib_u.size() == 2
		and str((maghrib_u[0] as Dictionary)["kind"]) == "FARZ" and int((maghrib_u[0] as Dictionary)["rakahs"]) == 3
		and str((maghrib_u[1] as Dictionary)["kind"]) == "SUNNAH" and int((maghrib_u[1] as Dictionary)["rakahs"]) == 2
	)
	var isha_ok: bool = (
		isha_u.size() == 3
		and str((isha_u[0] as Dictionary)["kind"]) == "FARZ" and int((isha_u[0] as Dictionary)["rakahs"]) == 4
		and str((isha_u[1] as Dictionary)["kind"]) == "SUNNAH" and int((isha_u[1] as Dictionary)["rakahs"]) == 2
		and str((isha_u[2] as Dictionary)["kind"]) == "WITR" and int((isha_u[2] as Dictionary)["rakahs"]) == 3
	)
	_check(
		fajr_ok and zuhr_ok and asr_ok and maghrib_ok and isha_ok,
		"S6_1_exact_unit_sequences_for_all_5_periods"
	)

	# S6.2: Negative PrayerSchedule validate() tests + setup returns false
	_run_s6_2_negative_schedule_validation(sched)

	# S6.3 - S6.8: Service lifecycle, purification, safe pocket, P1/P2, 3-day sim, save/load
	var svc := PrayerScheduleService.new()
	svc.name = "PrayerScheduleService"
	scene_root.add_child(svc)
	var setup_ok: bool = svc.setup(sched)
	_check(setup_ok, "S6_3_service_setup_ok")

	_run_s6_3_purification(svc)
	_run_s6_4_safe_pocket_boundaries(svc, sched)
	_run_s6_5_lifecycle(svc, sched)
	_run_s6_6_zero_buffs_and_punishment(svc, sched, scene_root)
	_run_s6_7_three_day_simulation(svc, sched)
	_run_s6_8_save_load_roundtrip(svc, sched, scene_root)
	_run_s6_9_posture_clip_roles(sched)
	_run_s6_10_json_content_contract(sched)

	scene_root.remove_child(svc)
	svc.queue_free()
	await process_frame


func _run_s6_2_negative_schedule_validation(valid_sched: PrayerSchedule) -> void:
	var svc_neg := PrayerScheduleService.new()
	_check(not svc_neg.setup(null), "S6_2_setup_null_returns_false")

	# Missing period
	var d_missing: Dictionary = valid_sched.to_dict()
	(d_missing["periods"] as Array).remove_at(4)
	var s_missing: PrayerSchedule = PrayerSchedule.from_dict(d_missing)
	_check(
		s_missing != null and not s_missing.validate().is_empty() and not svc_neg.setup(s_missing),
		"S6_2_missing_period_fails_validate_and_setup"
	)

	# Duplicate period id
	var d_dup: Dictionary = valid_sched.to_dict()
	var p_dup: Array = d_dup["periods"] as Array
	(p_dup[4] as Dictionary)["id"] = "FAJR"
	var s_dup: PrayerSchedule = PrayerSchedule.from_dict(d_dup)
	_check(
		s_dup != null and not s_dup.validate().is_empty() and not svc_neg.setup(s_dup),
		"S6_2_duplicate_period_fails_validate_and_setup"
	)

	# Zero rakahs
	var d_zero: Dictionary = valid_sched.to_dict()
	var p_zero: Array = d_zero["periods"] as Array
	var u_zero: Array = (p_zero[0] as Dictionary)["units"] as Array
	(u_zero[0] as Dictionary)["rakahs"] = 0
	var s_zero: PrayerSchedule = PrayerSchedule.from_dict(d_zero)
	_check(
		s_zero != null and not s_zero.validate().is_empty() and not svc_neg.setup(s_zero),
		"S6_2_zero_rakahs_fails_validate_and_setup"
	)

	# Unknown kind
	var d_kind: Dictionary = valid_sched.to_dict()
	var p_kind: Array = d_kind["periods"] as Array
	var u_kind: Array = (p_kind[0] as Dictionary)["units"] as Array
	(u_kind[0] as Dictionary)["kind"] = "INVALID_UNIT"
	var s_kind: PrayerSchedule = PrayerSchedule.from_dict(d_kind)
	_check(
		s_kind != null and not s_kind.validate().is_empty() and not svc_neg.setup(s_kind),
		"S6_2_unknown_unit_kind_fails_validate_and_setup"
	)

	# Wrong total (ASR 3 instead of 4)
	var d_tot: Dictionary = valid_sched.to_dict()
	var p_tot: Array = d_tot["periods"] as Array
	var u_tot: Array = (p_tot[2] as Dictionary)["units"] as Array
	(u_tot[0] as Dictionary)["rakahs"] = 3
	var s_tot: PrayerSchedule = PrayerSchedule.from_dict(d_tot)
	_check(
		s_tot != null and not s_tot.validate().is_empty() and not svc_neg.setup(s_tot),
		"S6_2_wrong_total_fails_validate_and_setup"
	)

	svc_neg.free()


func _run_s6_3_purification(svc: PrayerScheduleService) -> void:
	_check(
		svc.resolve_purification(true) == int(PrayerSchedule.PurificationMode.WUDU)
		and svc.resolve_purification(false) == int(PrayerSchedule.PurificationMode.TAYAMMUM),
		"S6_3_resolve_purification_water_wudu_no_water_tayammum"
	)

	var started_pur: Array[int] = []
	var on_started := func(_pid: int, pur: int) -> void:
		started_pur.append(pur)
	svc.prayer_started.connect(on_started)

	svc.activate_period(PrayerSchedule.PeriodId.FAJR)
	var ctx := PrayerContext.new()
	ctx.has_water = false
	ctx.in_safe_pocket = true
	ctx.alerted_enemy_distance_m = INF

	var began: bool = svc.begin_prayer(ctx)
	var done: bool = svc.complete_prayer()
	_check(
		began
		and done
		and started_pur.size() == 1
		and started_pur[0] == int(PrayerSchedule.PurificationMode.TAYAMMUM)
		and svc.get_purification_used(PrayerSchedule.PeriodId.FAJR) == int(PrayerSchedule.PurificationMode.TAYAMMUM),
		"S6_3_pray_without_water_succeeds_and_stores_tayammum"
	)
	svc.prayer_started.disconnect(on_started)


func _run_s6_4_safe_pocket_boundaries(svc: PrayerScheduleService, sched: PrayerSchedule) -> void:
	svc.setup(sched)
	svc.activate_period(PrayerSchedule.PeriodId.FAJR)

	var other_signals: Array[int] = [0]
	var refused_log: Array[PackedStringArray] = []
	var on_started := func(_p: int, _pur: int) -> void: other_signals[0] = int(other_signals[0]) + 1
	var on_comp := func(_p: int) -> void: other_signals[0] = int(other_signals[0]) + 1
	var on_canc := func(_p: int) -> void: other_signals[0] = int(other_signals[0]) + 1
	var on_save := func(_p: int) -> void: other_signals[0] = int(other_signals[0]) + 1
	var on_ref := func(_p: int, rs: PackedStringArray) -> void: refused_log.append(rs)

	svc.prayer_started.connect(on_started)
	svc.prayer_completed.connect(on_comp)
	svc.prayer_cancelled.connect(on_canc)
	svc.save_point_requested.connect(on_save)
	svc.prayer_refused.connect(on_ref)

	var snap_before: String = JSON.stringify(svc.to_save_dict(), "", false, true)

	# 29.99m -> ALERTED_ENEMY_IN_RANGE
	var c_close := PrayerContext.new()
	c_close.in_safe_pocket = true
	c_close.alerted_enemy_distance_m = 29.99
	var r_close: bool = svc.begin_prayer(c_close)

	# in_safe_pocket = false -> NOT_IN_SAFE_POCKET
	var c_out := PrayerContext.new()
	c_out.in_safe_pocket = false
	c_out.alerted_enemy_distance_m = INF
	var r_out: bool = svc.begin_prayer(c_out)

	# Both violated -> both reasons
	var c_both := PrayerContext.new()
	c_both.in_safe_pocket = false
	c_both.alerted_enemy_distance_m = 10.0
	var r_both: bool = svc.begin_prayer(c_both)

	var snap_after: String = JSON.stringify(svc.to_save_dict(), "", false, true)
	_check(
		not r_close
		and not r_out
		and not r_both
		and refused_log.size() == 3
		and refused_log[0].has("ALERTED_ENEMY_IN_RANGE") and refused_log[0].size() == 1
		and refused_log[1].has("NOT_IN_SAFE_POCKET") and refused_log[1].size() == 1
		and refused_log[2].has("NOT_IN_SAFE_POCKET") and refused_log[2].has("ALERTED_ENEMY_IN_RANGE")
		and int(other_signals[0]) == 0
		and snap_before == snap_after,
		"S6_4_refusals_emit_only_prayer_refused_and_keep_state_unchanged",
		str(refused_log)
	)

	# Immediately retry at 30.01m -> succeeds with zero lockout
	var c_ok_edge := PrayerContext.new()
	c_ok_edge.in_safe_pocket = true
	c_ok_edge.alerted_enemy_distance_m = 30.01
	var ok_edge: bool = svc.begin_prayer(c_ok_edge)
	svc.cancel_prayer()

	# Also verify INF distance allowed
	var c_ok_inf := PrayerContext.new()
	c_ok_inf.in_safe_pocket = true
	c_ok_inf.alerted_enemy_distance_m = INF
	var ok_inf: bool = svc.begin_prayer(c_ok_inf)
	svc.complete_prayer()

	_check(ok_edge and ok_inf, "S6_4_30_01m_and_INF_allowed_with_zero_lockout")

	svc.prayer_started.disconnect(on_started)
	svc.prayer_completed.disconnect(on_comp)
	svc.prayer_cancelled.disconnect(on_canc)
	svc.save_point_requested.disconnect(on_save)
	svc.prayer_refused.disconnect(on_ref)


func _run_s6_5_lifecycle(svc: PrayerScheduleService, sched: PrayerSchedule) -> void:
	svc.setup(sched)

	var save_reqs: Array[int] = []
	var missed_log: Array[int] = []
	var refused_log: Array[PackedStringArray] = []
	var on_save := func(pid: int) -> void: save_reqs.append(pid)
	var on_miss := func(pid: int) -> void: missed_log.append(pid)
	var on_ref := func(_pid: int, rs: PackedStringArray) -> void: refused_log.append(rs)

	svc.save_point_requested.connect(on_save)
	svc.period_missed.connect(on_miss)
	svc.prayer_refused.connect(on_ref)

	var ctx := PrayerContext.new()
	ctx.in_safe_pocket = true
	ctx.has_water = true
	ctx.alerted_enemy_distance_m = INF

	# Begin while UPCOMING (no active period) -> PERIOD_NOT_ACTIVE
	var r_upcoming: bool = svc.begin_prayer(ctx)
	_check(
		not r_upcoming and refused_log.size() == 1 and refused_log[0].has("PERIOD_NOT_ACTIVE"),
		"S6_5_begin_on_upcoming_returns_PERIOD_NOT_ACTIVE"
	)

	# Activate FAJR -> begin -> activate_period while praying returns false -> cancel -> still ACTIVE -> complete
	var act_fajr: bool = svc.activate_period(PrayerSchedule.PeriodId.FAJR)
	var beg_1: bool = svc.begin_prayer(ctx)
	var act_mid: bool = svc.activate_period(PrayerSchedule.PeriodId.ZUHR)
	var canc_1: bool = svc.cancel_prayer()
	var still_active: bool = (svc.get_status(PrayerSchedule.PeriodId.FAJR) == int(PrayerSchedule.PeriodStatus.ACTIVE))
	var beg_2: bool = svc.begin_prayer(ctx)
	var comp_1: bool = svc.complete_prayer()

	_check(
		act_fajr
		and beg_1
		and not act_mid
		and canc_1
		and still_active
		and beg_2
		and comp_1
		and svc.get_status(PrayerSchedule.PeriodId.FAJR) == int(PrayerSchedule.PeriodStatus.COMPLETED)
		and save_reqs.size() == 1
		and save_reqs[0] == int(PrayerSchedule.PeriodId.FAJR),
		"S6_5_cancel_returns_active_and_complete_emits_save_point"
	)

	# Second begin on completed FAJR -> ALREADY_COMPLETED
	refused_log.clear()
	var beg_dup: bool = svc.begin_prayer(ctx)
	_check(
		not beg_dup and refused_log.size() == 1 and refused_log[0].has("ALREADY_COMPLETED"),
		"S6_5_second_begin_returns_ALREADY_COMPLETED"
	)

	# Activate ZUHR then ASR without completing ZUHR -> ZUHR becomes MISSED + period_missed
	svc.activate_period(PrayerSchedule.PeriodId.ZUHR)
	svc.activate_period(PrayerSchedule.PeriodId.ASR)
	_check(
		svc.get_status(PrayerSchedule.PeriodId.ZUHR) == int(PrayerSchedule.PeriodStatus.MISSED)
		and svc.get_status(PrayerSchedule.PeriodId.ASR) == int(PrayerSchedule.PeriodStatus.ACTIVE)
		and missed_log.size() == 1
		and missed_log[0] == int(PrayerSchedule.PeriodId.ZUHR),
		"S6_5_activating_next_marks_unfinished_MISSED"
	)

	svc.save_point_requested.disconnect(on_save)
	svc.period_missed.disconnect(on_miss)
	svc.prayer_refused.disconnect(on_ref)


func _run_s6_6_zero_buffs_and_punishment(
	svc: PrayerScheduleService,
	sched: PrayerSchedule,
	scene_root: Node3D
) -> void:
	svc.setup(sched)
	var banned_p1_p2: Array[String] = [
		"buff",
		"damage",
		"heal",
		"health",
		"stamina",
		"ammo",
		"speed",
		"timer",
		"deadline",
		"countdown",
		"penalty",
		"punish",
	]

	var hits := PackedStringArray()
	for sig in svc.get_signal_list():
		var sname: String = str((sig as Dictionary).get("name", "")).to_lower()
		for tok in banned_p1_p2:
			if sname.contains(tok):
				hits.append("sig:%s" % sname)

	for prop in svc.get_property_list():
		var pname: String = str((prop as Dictionary).get("name", "")).to_lower()
		for tok in banned_p1_p2:
			if pname.contains(tok):
				hits.append("prop:%s" % pname)

	var save_keys: Array[String] = []
	_collect_dict_keys_recursive(svc.to_save_dict(), save_keys)
	for sk in save_keys:
		var lower_k: String = sk.to_lower()
		for tok in banned_p1_p2:
			if lower_k.contains(tok):
				hits.append("key:%s" % sk)

	_check(hits.is_empty(), "S6_6_p1_p2_zero_buff_timer_penalty_surface", str(hits))
	_check(
		not svc.has_method("_process") and not svc.has_method("_physics_process"),
		"S6_6_p1_p2_no_process_or_physics_process_methods"
	)

	# Sentinel HostileA HP stays 100.0 after 5-completion day AND 5-miss day
	var hostile_a: Node3D = scene_root.get_node_or_null("HostileA") as Node3D
	var hostile_ct: CombatTarget = hostile_a.get_node_or_null("CombatTarget") as CombatTarget
	hostile_ct.reset()

	var ctx := PrayerContext.new()
	ctx.in_safe_pocket = true
	ctx.has_water = true
	ctx.alerted_enemy_distance_m = INF

	for i in range(5):
		svc.activate_period(i)
		svc.begin_prayer(ctx)
		svc.complete_prayer()
	var hp_after_5_complete: float = hostile_ct.hp

	svc.advance_day()
	for i in range(5):
		svc.activate_period(i)
	svc.advance_day()
	var hp_after_5_miss: float = hostile_ct.hp

	_check(
		is_equal_approx(hp_after_5_complete, 100.0) and is_equal_approx(hp_after_5_miss, 100.0),
		"S6_6_sentinel_hostile_hp_unchanged_after_complete_and_miss_days",
		"hp_comp=%.1f hp_miss=%.1f" % [hp_after_5_complete, hp_after_5_miss]
	)


func _run_s6_7_three_day_simulation(svc: PrayerScheduleService, sched: PrayerSchedule) -> void:
	svc.setup(sched)
	var ctx_w := PrayerContext.new()
	ctx_w.in_safe_pocket = true
	ctx_w.has_water = true
	ctx_w.alerted_enemy_distance_m = INF

	# Day 0: complete FAJR, miss ZUHR, complete ASR, miss MAGHRIB, complete ISHA -> 2 missed
	svc.activate_period(PrayerSchedule.PeriodId.FAJR)
	svc.begin_prayer(ctx_w)
	svc.complete_prayer()
	svc.activate_period(PrayerSchedule.PeriodId.ZUHR)
	svc.activate_period(PrayerSchedule.PeriodId.ASR)
	svc.begin_prayer(ctx_w)
	svc.complete_prayer()
	svc.activate_period(PrayerSchedule.PeriodId.MAGHRIB)
	svc.activate_period(PrayerSchedule.PeriodId.ISHA)
	svc.begin_prayer(ctx_w)
	svc.complete_prayer()
	var day0_missed: int = svc.get_missed_count()

	# Day 1: advance -> all UPCOMING, complete all 5 -> 0 missed
	svc.advance_day()
	var day1_reset_ok: bool = (svc.get_day_index() == 1 and svc.get_active_period() == -1)
	for i in range(5):
		if svc.get_status(i) != int(PrayerSchedule.PeriodStatus.UPCOMING):
			day1_reset_ok = false
	for i in range(5):
		svc.activate_period(i)
		svc.begin_prayer(ctx_w)
		svc.complete_prayer()
	var day1_missed: int = svc.get_missed_count()

	# Day 2: advance -> miss FAJR, ZUHR, ASR, MAGHRIB; ISHA active -> 4 missed
	svc.advance_day()
	for i in range(5):
		svc.activate_period(i)
	var day2_missed: int = svc.get_missed_count()

	_check(
		day0_missed == 2
		and day1_reset_ok
		and day1_missed == 0
		and svc.get_day_index() == 2
		and day2_missed == 4,
		"S6_7_three_day_mixed_outcomes_and_resets_accurate",
		"d0=%d d1=%d d2=%d day=%d" % [day0_missed, day1_missed, day2_missed, svc.get_day_index()]
	)


func _run_s6_8_save_load_roundtrip(
	svc: PrayerScheduleService,
	sched: PrayerSchedule,
	scene_root: Node3D
) -> void:
	svc.setup(sched)
	svc.advance_day()

	var ctx_wudu := PrayerContext.new()
	ctx_wudu.in_safe_pocket = true
	ctx_wudu.has_water = true
	ctx_wudu.alerted_enemy_distance_m = INF

	var ctx_tayammum := PrayerContext.new()
	ctx_tayammum.in_safe_pocket = true
	ctx_tayammum.has_water = false
	ctx_tayammum.alerted_enemy_distance_m = INF

	# FAJR: COMPLETED(WUDU), ZUHR: COMPLETED(TAYAMMUM), ASR: MISSED, MAGHRIB: ACTIVE, ISHA: UPCOMING
	svc.activate_period(PrayerSchedule.PeriodId.FAJR)
	svc.begin_prayer(ctx_wudu)
	svc.complete_prayer()

	svc.activate_period(PrayerSchedule.PeriodId.ZUHR)
	svc.begin_prayer(ctx_tayammum)
	svc.complete_prayer()

	svc.activate_period(PrayerSchedule.PeriodId.ASR)
	svc.activate_period(PrayerSchedule.PeriodId.MAGHRIB)

	var orig_dict: Dictionary = svc.to_save_dict()
	var orig_json: String = JSON.stringify(orig_dict, "", false, true)
	var parsed: Variant = JSON.parse_string(orig_json)

	var fresh := PrayerScheduleService.new()
	fresh.name = "PrayerScheduleServiceFresh"
	scene_root.add_child(fresh)
	fresh.setup(sched)
	var loaded_ok: bool = fresh.from_save_dict(parsed)
	var reloaded_json: String = JSON.stringify(fresh.to_save_dict(), "", false, true)

	_check(
		loaded_ok and orig_json == reloaded_json,
		"S6_8_save_load_roundtrip_canonical_json_identical",
		"ok=%s" % str(loaded_ok)
	)

	# Negative save loads must return false and leave fresh state untouched
	var d_schema2: Dictionary = orig_dict.duplicate(true)
	d_schema2["schema_version"] = 2

	var d_bad_id: Dictionary = orig_dict.duplicate(true)
	((d_bad_id["periods"] as Array)[0] as Dictionary)["id"] = "UNKNOWN"

	var d_missing_key: Dictionary = orig_dict.duplicate(true)
	d_missing_key.erase("day_index")

	var d_bad_enum: Dictionary = orig_dict.duplicate(true)
	((d_bad_enum["periods"] as Array)[0] as Dictionary)["status"] = "BOGUS"

	var d_extra_key: Dictionary = orig_dict.duplicate(true)
	d_extra_key["unexpected"] = 123

	var truncated_parsed: Variant = JSON.parse_string("{\"schema_version\": 1, \"day_index\":")

	var all_rejected: bool = (
		not fresh.from_save_dict(d_schema2)
		and not fresh.from_save_dict(d_bad_id)
		and not fresh.from_save_dict(d_missing_key)
		and not fresh.from_save_dict(d_bad_enum)
		and not fresh.from_save_dict(d_extra_key)
		and not fresh.from_save_dict(truncated_parsed)
	)
	var after_neg_json: String = JSON.stringify(fresh.to_save_dict(), "", false, true)

	_check(
		all_rejected and after_neg_json == reloaded_json,
		"S6_8_negative_save_loads_rejected_atomically"
	)

	scene_root.remove_child(fresh)
	fresh.queue_free()


func _run_s6_9_posture_clip_roles(sched: PrayerSchedule) -> void:
	_check(sched.posture_clip_roles.is_empty(), "S6_9_shipped_posture_clip_roles_empty")

	var temp_path: String = "user://test_s6_9_roles.json"
	var fixture_dict: Dictionary = sched.to_dict()
	fixture_dict["posture_clip_roles"] = ["pose_role_alpha", "pose_role_beta", "pose_role_gamma"]

	var wf: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	if wf != null:
		wf.store_string(JSON.stringify(fixture_dict, "  "))
		wf.flush()
		wf.close()

	var loaded: PrayerSchedule = PrayerSchedule.from_json(temp_path)
	var expected_roles: Array[StringName] = [&"pose_role_alpha", &"pose_role_beta", &"pose_role_gamma"]
	_check(
		loaded != null and loaded.posture_clip_roles == expected_roles,
		"S6_9_three_role_fixture_roundtrips_verbatim_in_order"
	)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))


func _run_s6_10_json_content_contract(sched: PrayerSchedule) -> void:
	_check(
		sched.status == "OWNER_CONFIRMED" and sched.schema_version == 1,
		"S6_10_b4_content_contract_owner_confirmed_schema_1"
	)

	var p_extra: String = "user://test_s6_10_extra.json"
	var p_missing: String = "user://test_s6_10_missing.json"
	var p_badjson: String = "user://test_s6_10_badjson.json"

	var d_extra: Dictionary = sched.to_dict()
	d_extra["extra_forbidden_key"] = true
	_write_temp_text(p_extra, JSON.stringify(d_extra, "  "))

	var d_missing: Dictionary = sched.to_dict()
	d_missing.erase("source")
	_write_temp_text(p_missing, JSON.stringify(d_missing, "  "))

	_write_temp_text(p_badjson, "{ \"schema_version\": 1, broken_json ")

	var r_extra: PrayerSchedule = PrayerSchedule.from_json(p_extra)
	var r_missing: PrayerSchedule = PrayerSchedule.from_json(p_missing)
	var r_badjson: PrayerSchedule = PrayerSchedule.from_json(p_badjson)

	_check(
		r_extra == null and r_missing == null and r_badjson == null,
		"S6_10_b4_malformed_extra_and_missing_json_rejected_null"
	)

	DirAccess.remove_absolute(ProjectSettings.globalize_path(p_extra))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p_missing))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p_badjson))


func _write_temp_text(vpath: String, content: String) -> void:
	var f: FileAccess = FileAccess.open(vpath, FileAccess.WRITE)
	if f != null:
		f.store_string(content)
		f.flush()
		f.close()


func _collect_dict_keys_recursive(val: Variant, out_keys: Array[String]) -> void:
	if val is Dictionary:
		var d: Dictionary = val as Dictionary
		for k in d.keys():
			out_keys.append(str(k))
			_collect_dict_keys_recursive(d[k], out_keys)
	elif val is Array:
		for item in (val as Array):
			_collect_dict_keys_recursive(item, out_keys)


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

	for child in node.get_children():
		_walk_scene_budget(child, counts)


func _run_s5_14_source_hygiene() -> void:
	var files_to_scan: Array[String] = [
		SAFETY_TYPES_PATH,
		SAFETY_TAG_PATH,
		SAFETY_FILTER_PATH,
		DAMAGE_PACKET_PATH,
		DAMAGE_RESULT_PATH,
		COMBAT_TARGET_PATH,
		TEST_SCENE_PATH,
		PRAYER_SCHEDULE_JSON_PATH,
		PRAYER_SCHEDULE_PATH,
		PRAYER_CONTEXT_PATH,
		PRAYER_SERVICE_PATH,
		"res://tests/test_safety_and_prayer.gd",
		COMBAT_FOUNDATION_TEST_PATH,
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

	_check(forbidden_hits.is_empty(), "S5_14_zero_forbidden_tokens_in_c1_c2_c3_files", "hits=%s" % str(forbidden_hits))
	_check(bare_tuning_hits.is_empty(), "S5_14_zero_bare_tuning_global_in_c1_c2_c3_scripts", "hits=%s" % str(bare_tuning_hits))


func _finish() -> void:
	var total: int = _passed + _failed
	print("TEST_SAFETY_AND_PRAYER SUMMARY: %d/%d passed (%d failed)" % [_passed, total, _failed])
	quit(0 if _failed == 0 else 1)
