extends SceneTree

const LIBRARY_PATH := "res://chunks/chunk_library.tres"
const PAIRS_JSON_PATH := "res://configuration/chunk_pairs.json"
const PLAYER_SCENE_PATH := "res://scenes/player.tscn"
const ARENA_SCENE_PATH := "res://scenes/fight_test_arena.tscn"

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


func _run_all() -> void:
	await _pump_process(2)

	var baseline_root_children: int = root.get_child_count()

	var tuning: Node = root.get_node_or_null("Tuning")
	var owns_tuning: bool = false
	if tuning == null:
		var tuning_script: GDScript = load("res://scripts/tuning.gd") as GDScript
		tuning = tuning_script.new() as Node
		tuning.call("reload")
		owns_tuning = true

	var elig_script: GDScript = load("res://resources/fight_eligibility.gd") as GDScript
	var gate_script: GDScript = load("res://scripts/fight/fight_gate.gd") as GDScript
	var transition_script: GDScript = load("res://scripts/fight/arena_transition.gd") as GDScript
	var validator_script: GDScript = load("res://scripts/chunks/chunk_pair_validator.gd") as GDScript
	var director_script: GDScript = load("res://scripts/chunks/run_director.gd") as GDScript
	var manager_script: GDScript = load("res://scripts/chunks/chunk_manager.gd") as GDScript
	var player_script: GDScript = load("res://scripts/player.gd") as GDScript
	var constraint_script: GDScript = load("res://resources/movement_constraint.gd") as GDScript

	_run_s4_1_eligibility_cases(elig_script, gate_script)
	_run_s4_2_cooldown_lifecycle(elig_script, gate_script)
	await _run_s4_3_arena_transition_roundtrip(
		tuning,
		gate_script,
		transition_script,
		validator_script,
		director_script,
		manager_script,
		player_script,
		constraint_script,
		baseline_root_children
	)
	await _run_s4_4_arena_scene_audit(baseline_root_children)

	if owns_tuning and tuning != null:
		tuning.free()

	_finish()


func _run_s4_1_eligibility_cases(elig_script: GDScript, gate_script: GDScript) -> void:
	# F1: Eligible -> 10 rapid calls in 1 tick => 1 fight_requested + 9 fight_rejected(ALREADY_TRIGGERED)
	var gate_f1: FightGate = gate_script.new() as FightGate
	var f1_req: Array[StringName] = []
	var f1_rej: Array[PackedStringArray] = []
	gate_f1.fight_requested.connect(func(aid: StringName) -> void: f1_req.append(aid))
	gate_f1.fight_rejected.connect(func(rs: PackedStringArray) -> void: f1_rej.append(rs))

	var e_f1: FightEligibility = elig_script.call("make", true, 12, 15.0, true, false, false, &"ESCAPE") as FightEligibility
	var f1_true_count: int = 0
	for _i in range(10):
		var ok: bool = gate_f1.request_fight(e_f1, 100.0)
		if ok:
			f1_true_count += 1
	var f1_all_already: bool = (f1_rej.size() == 9)
	for rs in f1_rej:
		if not rs.has("ALREADY_TRIGGERED"):
			f1_all_already = false
	_check(
		f1_true_count == 1
		and f1_req.size() == 1
		and f1_req[0] == &"fight_test_arena"
		and f1_rej.size() == 9
		and f1_all_already,
		"S4_1_F1_eligible_10_rapid_calls_single_trigger",
		"true=%d req=%d rej=%d" % [f1_true_count, f1_req.size(), f1_rej.size()]
	)

	# F2: NO_WEAPON
	var e_f2: FightEligibility = elig_script.call("make", false, 12, 15.0, true, false, false, &"ESCAPE") as FightEligibility
	_verify_rejected_case(gate_script, e_f2, PackedStringArray(["NO_WEAPON"]), "S4_1_F2_no_weapon_10_rapid_calls")

	# F3: NO_AMMO
	var e_f3: FightEligibility = elig_script.call("make", true, 0, 15.0, true, false, false, &"ESCAPE") as FightEligibility
	_verify_rejected_case(gate_script, e_f3, PackedStringArray(["NO_AMMO"]), "S4_1_F3_no_ammo_10_rapid_calls")

	# F4: GAP_TOO_SMALL (14.99 < 15.0)
	var e_f4: FightEligibility = elig_script.call("make", true, 12, 14.99, true, false, false, &"ESCAPE") as FightEligibility
	_verify_rejected_case(gate_script, e_f4, PackedStringArray(["GAP_TOO_SMALL"]), "S4_1_F4_gap_too_small_10_rapid_calls")

	# F5: NO_ARENA
	var e_f5: FightEligibility = elig_script.call("make", true, 12, 15.0, false, false, false, &"ESCAPE") as FightEligibility
	_verify_rejected_case(gate_script, e_f5, PackedStringArray(["NO_ARENA"]), "S4_1_F5_no_arena_10_rapid_calls")

	# F6: MODE_FORBIDS across EXPLORATION, COMBAT, HORROR
	var forbidden_modes: Array[StringName] = [&"EXPLORATION", &"COMBAT", &"HORROR"]
	for m in forbidden_modes:
		var e_f6: FightEligibility = elig_script.call("make", true, 12, 15.0, true, false, false, m) as FightEligibility
		_verify_rejected_case(gate_script, e_f6, PackedStringArray(["MODE_FORBIDS"]), "S4_1_F6_mode_forbids_%s" % String(m))

	# F7: VAULTING + STAGGERED together (both reported, never short-circuited)
	var e_f7: FightEligibility = elig_script.call("make", true, 12, 15.0, true, true, true, &"ESCAPE") as FightEligibility
	_verify_rejected_case(
		gate_script,
		e_f7,
		PackedStringArray(["VAULTING", "STAGGERED"]),
		"S4_1_F7_vaulting_and_staggered_both_reported"
	)


func _verify_rejected_case(
	gate_script: GDScript,
	elig: FightEligibility,
	expected_reasons: PackedStringArray,
	label: String
) -> void:
	var gate: FightGate = gate_script.new() as FightGate
	var req_count: Array[int] = [0]
	var rej_list: Array[PackedStringArray] = []
	gate.fight_requested.connect(func(_aid: StringName) -> void: req_count[0] += 1)
	gate.fight_rejected.connect(func(rs: PackedStringArray) -> void: rej_list.append(rs))

	var any_true: bool = false
	for _i in range(10):
		var ok: bool = gate.request_fight(elig, 100.0)
		if ok:
			any_true = true

	var all_match: bool = (rej_list.size() == 10)
	var sample_reasons: String = ""
	if not rej_list.is_empty():
		sample_reasons = str(rej_list[0])
	for rs in rej_list:
		for exp_r in expected_reasons:
			if not rs.has(exp_r):
				all_match = false
		if rs.size() != expected_reasons.size():
			all_match = false

	_check(
		not any_true and req_count[0] == 0 and all_match,
		label,
		"req=%d rej=%d sample=%s expected=%s" % [req_count[0], rej_list.size(), sample_reasons, str(expected_reasons)]
	)


func _run_s4_2_cooldown_lifecycle(elig_script: GDScript, gate_script: GDScript) -> void:
	var gate: FightGate = gate_script.new() as FightGate
	var req_count: Array[int] = [0]
	var last_rej: Array[PackedStringArray] = [PackedStringArray()]
	gate.fight_requested.connect(func(_aid: StringName) -> void: req_count[0] += 1)
	gate.fight_rejected.connect(func(rs: PackedStringArray) -> void: last_rej[0] = rs)

	var e_ok: FightEligibility = elig_script.call("make", true, 12, 15.0, true, false, false, &"ESCAPE") as FightEligibility
	var t0: float = 200.0

	var first_ok: bool = gate.request_fight(e_ok, t0)
	_check(first_ok and gate.is_triggered() and req_count[0] == 1, "S4_2_initial_trigger_succeeds")

	var dup_ok: bool = gate.request_fight(e_ok, t0)
	var dup_rs: PackedStringArray = last_rej[0]
	_check(
		not dup_ok and dup_rs.has("ALREADY_TRIGGERED"),
		"S4_2_retrigger_while_active_returns_ALREADY_TRIGGERED",
		"reasons=%s" % str(dup_rs)
	)

	gate.notify_returned(&"ABORT", t0)
	_check(not gate.is_triggered(), "S4_2_notify_returned_clears_triggered_flag")

	var mid_cd_ok: bool = gate.request_fight(e_ok, t0 + 0.5)
	var cd_rs: PackedStringArray = last_rej[0]
	_check(
		not mid_cd_ok and cd_rs.has("COOLDOWN"),
		"S4_2_request_at_t0_plus_0_5_returns_COOLDOWN",
		"reasons=%s" % str(cd_rs)
	)

	var post_cd_ok: bool = gate.request_fight(e_ok, t0 + 1.05)
	_check(
		post_cd_ok and gate.is_triggered() and req_count[0] == 2,
		"S4_2_request_at_t0_plus_1_05_succeeds"
	)


func _run_s4_3_arena_transition_roundtrip(
	tuning: Node,
	gate_script: GDScript,
	transition_script: GDScript,
	validator_script: GDScript,
	director_script: GDScript,
	manager_script: GDScript,
	player_script: GDScript,
	constraint_script: GDScript,
	baseline_root_children: int
) -> void:
	var lib_res: Resource = ResourceLoader.load(LIBRARY_PATH)
	var lib: ChunkLibrary = lib_res as ChunkLibrary
	_check(lib != null, "S4_3_chunk_library_loaded")
	if lib == null:
		return

	var host := Node3D.new()
	host.name = "S43TransitionHost"
	root.add_child(host)
	await physics_frame

	var expected_hash: String = str(validator_script.call("compute_library_hash", lib, tuning))
	var pairs: ChunkPairValidator.PairMatrix = ChunkPairValidator.PairMatrix.load_json(PAIRS_JSON_PATH, lib, expected_hash)
	if pairs == null:
		var val: ChunkPairValidator = validator_script.new() as ChunkPairValidator
		pairs = await val.validate_library(lib, host)
	_check(pairs != null, "S4_3_pair_matrix_loaded")
	if pairs == null:
		root.remove_child(host)
		host.queue_free()
		await _pump_process(2)
		return

	var director: RunDirector = director_script.new() as RunDirector
	director.setup(lib, pairs, tuning)
	director.reset(1001)

	var chunk_mgr: ChunkManager = manager_script.new() as ChunkManager
	chunk_mgr.name = "ChunkManager"
	host.add_child(chunk_mgr)
	var cm_setup_ok: bool = chunk_mgr.setup(director, pairs, lib)
	_check(cm_setup_ok, "S4_3_chunk_manager_setup_ok")

	var player_scene: PackedScene = ResourceLoader.load(PLAYER_SCENE_PATH) as PackedScene
	var player: Player = player_scene.instantiate() as Player
	player.name = "Player"
	host.add_child(player)
	await physics_frame

	chunk_mgr.start_run(Transform3D.IDENTITY)
	chunk_mgr.update_progress(65.0)
	await _pump_process(1)

	var mode_escape: int = int(player_script.GameplayMode.ESCAPE)
	var mode_combat: int = int(player_script.GameplayMode.COMBAT)
	player.set_gameplay_mode(mode_escape)

	var c_orig: MovementConstraint = constraint_script.new() as MovementConstraint
	c_orig.lock_heading = true
	c_orig.use_lateral_bounds = true
	c_orig.forward_axis = Vector3.FORWARD
	c_orig.forward_speed = 6.0
	c_orig.lateral_axis = Vector3.RIGHT
	c_orig.lateral_speed = 5.0
	c_orig.lateral_min = -7.0
	c_orig.lateral_max = 7.0
	var orig_path_origin := Vector3(0.0, 0.0, -65.0)
	c_orig.path_origin = orig_path_origin
	player.set_movement_constraint(c_orig)
	player.teleport(Vector3(0.5, 0.1, -65.0), 0.0)

	var idx_before: int = chunk_mgr.get_current_index()
	_check(idx_before >= 1, "S4_3_run_advanced_to_index_ge_1", "index=%d" % idx_before)

	var snap_before: Dictionary = chunk_mgr.snapshot()
	var dist_before: float = float(snap_before.get("distance_m", 0.0))

	var fight_gate: FightGate = gate_script.new() as FightGate
	var transition: ArenaTransition = transition_script.new() as ArenaTransition
	transition.bind(host, player, chunk_mgr, null, fight_gate, ARENA_SCENE_PATH)

	var entered_events: Array[StringName] = []
	var returned_events: Array[StringName] = []
	transition.entered_arena.connect(func(aid: StringName) -> void: entered_events.append(aid))
	transition.returned_to_run.connect(func(out: StringName) -> void: returned_events.append(out))

	var enter_ok: bool = transition.enter()
	var arena_node: Node3D = transition.get_active_arena()
	_check(
		enter_ok
		and transition.is_in_arena()
		and arena_node != null
		and is_instance_valid(arena_node)
		and entered_events.size() == 1
		and player.get_gameplay_mode() == mode_combat
		and chunk_mgr.is_paused(),
		"S4_3_arena_entered_and_chunk_manager_paused",
		"enter_ok=%s in_arena=%s mode=%d paused=%s" % [
			str(enter_ok),
			str(transition.is_in_arena()),
			player.get_gameplay_mode(),
			str(chunk_mgr.is_paused()),
		]
	)

	var return_ok: bool = transition.return_to_run(&"ABORT", 300.0)
	await _pump_process(2)

	var snap_after: Dictionary = chunk_mgr.snapshot()
	var dist_after: float = float(snap_after.get("distance_m", -999.0))
	var dist_diff: float = absf(dist_after - dist_before)

	_check(return_ok and not transition.is_in_arena() and returned_events.size() == 1, "S4_3_return_to_run_completed")
	_check(
		player.get_gameplay_mode() == mode_escape,
		"S4_3_player_mode_restored_to_ESCAPE",
		"mode=%d" % player.get_gameplay_mode()
	)
	_check(
		player.get_movement_constraint() == c_orig and c_orig.path_origin.is_equal_approx(orig_path_origin),
		"S4_3_movement_constraint_exact_same_instance_and_origin"
	)
	_check(
		chunk_mgr.get_current_index() == int(snap_before.get("current_index", -1)),
		"S4_3_chunk_index_restored",
		"before=%d after=%d" % [int(snap_before.get("current_index", -1)), chunk_mgr.get_current_index()]
	)
	_check(
		dist_diff <= 0.5,
		"S4_3_distance_restored_within_0_5m",
		"before=%.2f after=%.2f diff=%.4f" % [dist_before, dist_after, dist_diff]
	)
	_check(not chunk_mgr.is_paused(), "S4_3_chunk_manager_resumed_not_paused")
	_check(not is_instance_valid(arena_node), "S4_3_arena_node_freed_on_return")

	chunk_mgr.stop_run()
	root.remove_child(host)
	host.queue_free()
	await _pump_process(2)

	var root_children_after: int = root.get_child_count()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(
		root_children_after == baseline_root_children,
		"S4_3_root_child_count_equals_baseline",
		"baseline=%d after=%d" % [baseline_root_children, root_children_after]
	)
	_check(orphans_after == 0, "S4_3_zero_orphan_nodes_after_cleanup", "orphans=%d" % orphans_after)


func _run_s4_4_arena_scene_audit(baseline_root_children: int) -> void:
	var arena_res: Resource = ResourceLoader.load(ARENA_SCENE_PATH)
	var arena_packed: PackedScene = arena_res as PackedScene
	_check(arena_packed != null, "S4_4_arena_scene_loaded", ARENA_SCENE_PATH)
	if arena_packed == null:
		return

	var arena_inst: Node3D = arena_packed.instantiate() as Node3D
	_check(arena_inst != null, "S4_4_arena_scene_instantiated")
	if arena_inst == null:
		return

	root.add_child(arena_inst)
	await _pump_process(1)

	var counts: Dictionary = {
		"meshes": 0,
		"shadow_lights": 0,
		"thin_colliders": 0,
	}
	_walk_arena_node(arena_inst, counts)

	var mesh_count: int = int(counts["meshes"])
	var shadow_lights: int = int(counts["shadow_lights"])
	var thin_colliders: int = int(counts["thin_colliders"])

	_check(mesh_count > 0 and mesh_count <= 20, "S4_4_arena_mesh_count_le_20", "meshes=%d" % mesh_count)
	_check(shadow_lights == 0, "S4_4_arena_zero_shadow_lights", "shadow_lights=%d" % shadow_lights)
	_check(thin_colliders == 0, "S4_4_arena_all_box_colliders_ge_0_5m", "thin=%d" % thin_colliders)

	var req_markers: Array[String] = [
		"PlayerSpawn",
		"ReturnMarker",
		"SpawnPoint_01",
		"SpawnPoint_02",
		"SpawnPoint_03",
	]
	var missing_markers := PackedStringArray()
	for m_name in req_markers:
		var marker: Marker3D = arena_inst.get_node_or_null(m_name) as Marker3D
		if marker == null:
			missing_markers.append(m_name)
	_check(missing_markers.is_empty(), "S4_4_arena_all_5_required_markers_present", "missing=%s" % str(missing_markers))

	root.remove_child(arena_inst)
	arena_inst.queue_free()
	await _pump_process(2)

	var root_children_after: int = root.get_child_count()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(
		root_children_after == baseline_root_children and orphans_after == 0,
		"S4_4_arena_freed_with_zero_orphans",
		"children=%d/%d orphans=%d" % [root_children_after, baseline_root_children, orphans_after]
	)


func _walk_arena_node(node: Node, counts: Dictionary) -> void:
	if node is MeshInstance3D:
		counts["meshes"] = int(counts["meshes"]) + 1
	elif node is Light3D:
		var light := node as Light3D
		if light.shadow_enabled:
			counts["shadow_lights"] = int(counts["shadow_lights"]) + 1
	elif node is CollisionShape3D:
		var col := node as CollisionShape3D
		if col.shape is BoxShape3D:
			var box := col.shape as BoxShape3D
			var min_dim: float = minf(box.size.x, minf(box.size.y, box.size.z))
			if min_dim < 0.5 - 0.0001:
				counts["thin_colliders"] = int(counts["thin_colliders"]) + 1

	for child in node.get_children():
		_walk_arena_node(child, counts)


func _finish() -> void:
	var total: int = _passed + _failed
	print("TEST_FIGHT_GATE SUMMARY: %d/%d passed (%d failed)" % [_passed, total, _failed])
	quit(0 if _failed == 0 else 1)
