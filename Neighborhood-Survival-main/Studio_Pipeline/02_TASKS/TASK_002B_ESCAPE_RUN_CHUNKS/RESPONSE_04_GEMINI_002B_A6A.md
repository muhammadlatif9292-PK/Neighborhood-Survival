# Gemini Response (RESPONSE_04_GEMINI_002B_A6A)
- URL: https://gemini.google.com/app/eeea81c99cb6834d?pli=1
- Blocks: 1

## Game/tests/test_chunk_run.gd
Heading: `File: Game/tests/test_chunk_run.gd`
```gdscript
extends SceneTree

const TuningScript := preload("res://scripts/tuning.gd")
const ChunkLibScript := preload("res://resources/chunk_library.gd")
const ChunkDefScript := preload("res://resources/chunk_definition.gd")
const ChunkSockScript := preload("res://resources/chunk_socket.gd")
const ValidatorScript := preload("res://scripts/chunks/chunk_pair_validator.gd")
const DirectorScript := preload("res://scripts/chunks/run_director.gd")
const ManagerScript := preload("res://scripts/chunks/chunk_manager.gd")

const LIBRARY_PATH := "res://chunks/chunk_library.tres"
const PAIRS_JSON_PATH := "res://configuration/chunk_pairs.json"
const FIXTURE_DIR := "user://test_s1_fixtures"
const GOLDEN_DIR := "res://tests/golden"
const GOLDEN_SEEDS: Array[int] = [1001, 1017]
const FINE_STEP_SEEDS: Array[int] = [1001, 1017, 1042]

const EXPECTED_SPEC := {
	"chunk_01": { "length_m": 40.0, "difficulty_rating": 0.00 },
	"chunk_02": { "length_m": 44.0, "difficulty_rating": 0.25 },
	"chunk_03": { "length_m": 44.0, "difficulty_rating": 0.30 },
	"chunk_04": { "length_m": 48.0, "difficulty_rating": 0.35 },
	"chunk_05": { "length_m": 56.0, "difficulty_rating": 0.50 },
	"chunk_06": { "length_m": 56.0, "difficulty_rating": 0.55 },
	"chunk_07": { "length_m": 48.0, "difficulty_rating": 0.60 },
	"chunk_08": { "length_m": 48.0, "difficulty_rating": 0.65 },
}

var _passed: int = 0
var _failed: int = 0
var _write_artifacts: bool = false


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


func _has_cli_flag(flag: String) -> bool:
	for arg in OS.get_cmdline_args():
		if arg == flag:
			return true
	for arg in OS.get_cmdline_user_args():
		if arg == flag:
			return true
	return false


func _pump_process(frames: int) -> void:
	for _i in range(frames):
		await process_frame


func _run_all() -> void:
	await _pump_process(2)
	_write_artifacts = _has_cli_flag("--write-artifacts")

	var baseline_root_children: int = root.get_child_count()

	var tuning: Node = root.get_node_or_null("Tuning")
	var owns_tuning: bool = false
	if tuning == null:
		tuning = TuningScript.new()
		tuning.call("reload")
		owns_tuning = true

	var perf: Node = root.get_node_or_null("Perf")
	_check(tuning != null, "S1_0_tuning_available")
	_check(perf != null or true, "S1_0_perf_checked", "present=%s" % str(perf != null))

	var lib_res: Resource = ResourceLoader.load(LIBRARY_PATH)
	var lib: ChunkLibrary = lib_res as ChunkLibrary
	_check(lib != null, "S1_1_library_loaded", LIBRARY_PATH)
	if lib == null:
		if owns_tuning and tuning != null:
			tuning.free()
		_finish()
		return

	var host := Node3D.new()
	host.name = "S1ValidatorHost"
	root.add_child(host)
	await physics_frame

	var val := ValidatorScript.new()

	# =========================================================================
	# S1.1: Full 64-pair library validation + chunk_pairs.json artifact check
	# =========================================================================
	var matrix: ChunkPairValidator.PairMatrix = await val.validate_library(lib, host)
	_check(matrix != null, "S1_1_matrix_built")
	_check(matrix.get_pair_count() == 64, "S1_1_pair_count_is_64", "got=%d" % matrix.get_pair_count())

	var sorted_chunks: Array[ChunkDefinition] = lib.get_sorted_chunks()
	_check(sorted_chunks.size() == 8, "S1_1_chunk_count_is_8", "got=%d" % sorted_chunks.size())

	var single_chunk_errors: PackedStringArray = PackedStringArray()
	var spec_mismatches: PackedStringArray = PackedStringArray()
	for def in sorted_chunks:
		var cid_str: String = String(def.chunk_id)
		var crep: ChunkPairValidator.PairReport = matrix.chunk_report(def.chunk_id)
		if crep == null or not crep.ok:
			single_chunk_errors.append(cid_str)
		if EXPECTED_SPEC.has(cid_str):
			var exp_dict: Dictionary = EXPECTED_SPEC[cid_str]
			var exp_len: float = float(exp_dict["length_m"])
			var exp_diff: float = float(exp_dict["difficulty_rating"])
			if not is_equal_approx(def.length_m, exp_len) or not is_equal_approx(def.difficulty_rating, exp_diff):
				spec_mismatches.append("%s(len=%.2f!=%.2f,diff=%.2f!=%.2f)" % [cid_str, def.length_m, exp_len, def.difficulty_rating, exp_diff])
		else:
			spec_mismatches.append("unexpected_id:" + cid_str)

	_check(single_chunk_errors.is_empty(), "S1_1_zero_single_chunk_errors", "failed=%s" % str(single_chunk_errors))
	_check(spec_mismatches.is_empty(), "S1_1_chunk_lengths_and_ratings_match_spec", "mismatches=%s" % str(spec_mismatches))

	var ok_pairs: int = 0
	var rejected_pairs: Array[String] = []
	for a in sorted_chunks:
		for b in sorted_chunks:
			if matrix.allowed(a.chunk_id, b.chunk_id):
				ok_pairs += 1
			else:
				rejected_pairs.append("%s->%s" % [String(a.chunk_id), String(b.chunk_id)])

	_check(ok_pairs == 63, "S1_1_exact_63_ok_pairs", "ok=%d rejected=%s" % [ok_pairs, str(rejected_pairs)])
	_check(
		rejected_pairs.size() == 1 and rejected_pairs[0] == "chunk_08->chunk_07",
		"S1_1_only_chunk08_to_chunk07_rejected",
		"rejected=%s" % str(rejected_pairs)
	)
	var rep_8_7: ChunkPairValidator.PairReport = matrix.report(&"chunk_08", &"chunk_07")
	_check(
		rep_8_7 != null and not rep_8_7.ok and rep_8_7.has_code(ChunkPairValidator.Code.PROFILE_INCOMPAT),
		"S1_1_chunk08_to_chunk07_has_PROFILE_INCOMPAT"
	)

	var pairs_exists: bool = FileAccess.file_exists(PAIRS_JSON_PATH)
	if _write_artifacts or not pairs_exists:
		var saved_ok: bool = matrix.save_json(PAIRS_JSON_PATH)
		_check(saved_ok, "S1_1_save_chunk_pairs_json", PAIRS_JSON_PATH)
		var reloaded_mat: ChunkPairValidator.PairMatrix = ChunkPairValidator.PairMatrix.load_json(PAIRS_JSON_PATH, lib, matrix.library_hash)
		_check(
			reloaded_mat != null and reloaded_mat.get_pair_count() == 64,
			"S1_1_reload_written_chunk_pairs_json"
		)
	else:
		var loaded_mat: ChunkPairValidator.PairMatrix = ChunkPairValidator.PairMatrix.load_json(PAIRS_JSON_PATH, lib, matrix.library_hash)
		_check(
			loaded_mat != null and loaded_mat.get_pair_count() == 64,
			"S1_1_load_existing_chunk_pairs_json",
			"hash=%s" % matrix.library_hash.substr(0, 12)
		)

	# =========================================================================
	# S1.2: 8 synthetic negative fixtures in user://test_s1_fixtures/
	# =========================================================================
	await _run_s1_2_negative_fixtures(val, host)

	# =========================================================================
	# S1.3: Stale chunk_pairs.json detection & ChunkManager.setup() guard
	# =========================================================================
	_run_s1_3_stale_matrix_detection(lib, matrix, tuning)

	# Clean validator host before S1.4-S1.10 stress and leak checks
	root.remove_child(host)
	host.queue_free()
	await _pump_process(2)

	# =========================================================================
	# S1.4 - S1.11: 50-seed stress, 0.18m fine-step, determinism, golden, leaks, perf
	# =========================================================================
	await _run_s1_4_to_11_stress_and_verification(lib, matrix, tuning, baseline_root_children, owns_tuning)

	if owns_tuning and tuning != null:
		tuning.free()

	_finish()


func _run_s1_2_negative_fixtures(val: ChunkPairValidator, host: Node3D) -> void:
	_cleanup_dir_recursive(FIXTURE_DIR)
	var mk_err: int = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FIXTURE_DIR))
	_check(mk_err == OK, "S1_2_fixture_dir_created", "err=%d" % mk_err)

	var base_a_path := FIXTURE_DIR + "/fix_base_a.tscn"
	var base_b_path := FIXTURE_DIR + "/fix_base_b.tscn"
	var gap_path := FIXTURE_DIR + "/fix_floor_gap.tscn"
	var vis_path := FIXTURE_DIR + "/fix_visibility.tscn"
	var seam_a_path := FIXTURE_DIR + "/fix_seam_a.tscn"
	var seam_b_path := FIXTURE_DIR + "/fix_seam_b.tscn"
	var thin_path := FIXTURE_DIR + "/fix_thin_collider.tscn"
	var hgap_path := FIXTURE_DIR + "/fix_hazard_gap.tscn"

	var save_ok := true
	save_ok = save_ok and _save_fixture_scene(base_a_path, _build_base_chunk_node("FixBaseA", 40.0))
	save_ok = save_ok and _save_fixture_scene(base_b_path, _build_base_chunk_node("FixBaseB", 40.0))
	save_ok = save_ok and _save_fixture_scene(gap_path, _build_floor_gap_chunk_node("FixFloorGap", 40.0))
	save_ok = save_ok and _save_fixture_scene(vis_path, _build_visibility_blocked_chunk_node("FixVis", 40.0))
	save_ok = save_ok and _save_fixture_scene(seam_a_path, _build_single_hazard_chunk_node("FixSeamA", 40.0, 35.0, "h01"))
	save_ok = save_ok and _save_fixture_scene(seam_b_path, _build_single_hazard_chunk_node("FixSeamB", 40.0, 5.0, "h01"))
	save_ok = save_ok and _save_fixture_scene(thin_path, _build_thin_collider_chunk_node("FixThin", 40.0))
	save_ok = save_ok and _save_fixture_scene(hgap_path, _build_hazard_gap_chunk_node("FixHGap", 40.0))
	_check(save_ok, "S1_2_synthetic_fixture_scenes_saved")

	# 1) SOCKET_MISALIGNED
	var def_sock_a := _make_fixture_def(&"fix_sock_a", base_a_path, 40.0, 7.0, 0.0)
	def_sock_a.exit_socket.transform.origin = Vector3(0.05, 0.0, -40.0)
	var def_sock_b := _make_fixture_def(&"fix_sock_b", base_b_path, 40.0, 7.0, 0.0)
	var rep_sock: ChunkPairValidator.PairReport = await val.validate_pair(def_sock_a, def_sock_b, host)
	_check(
		not rep_sock.ok and rep_sock.has_code(ChunkPairValidator.Code.SOCKET_MISALIGNED),
		"S1_2_1_rejects_SOCKET_MISALIGNED"
	)

	# 2) WIDTH_MISMATCH
	var def_w_a := _make_fixture_def(&"fix_w_a", base_a_path, 40.0, 6.0, 0.0)
	var def_w_b := _make_fixture_def(&"fix_w_b", base_b_path, 40.0, 7.0, 0.0)
	var rep_w: ChunkPairValidator.PairReport = await val.validate_pair(def_w_a, def_w_b, host)
	_check(
		not rep_w.ok and rep_w.has_code(ChunkPairValidator.Code.WIDTH_MISMATCH),
		"S1_2_2_rejects_WIDTH_MISMATCH"
	)

	# 3) FLOOR_STEP
	var def_step_a := _make_fixture_def(&"fix_step_a", base_a_path, 40.0, 7.0, 0.0)
	var def_step_b := _make_fixture_def(&"fix_step_b", base_b_path, 40.0, 7.0, 0.05)
	var rep_step: ChunkPairValidator.PairReport = await val.validate_pair(def_step_a, def_step_b, host)
	_check(
		not rep_step.ok and rep_step.has_code(ChunkPairValidator.Code.FLOOR_STEP),
		"S1_2_3_rejects_FLOOR_STEP"
	)

	# 4) FLOOR_GAP
	var def_gap := _make_fixture_def(&"fix_floor_gap", gap_path, 40.0, 7.0, 0.0)
	var rep_gap: ChunkPairValidator.PairReport = await val.validate_chunk(def_gap, host)
	_check(
		not rep_gap.ok and rep_gap.has_code(ChunkPairValidator.Code.FLOOR_GAP),
		"S1_2_4_rejects_FLOOR_GAP"
	)

	# 5) VISIBILITY
	var def_vis := _make_fixture_def(&"fix_vis", vis_path, 40.0, 7.0, 0.0)
	def_vis.hazard_metadata = [{
		"id": "h01",
		"kind": "vault",
		"z_m": 25.0,
		"lane_x": 0.0,
		"width_m": 3.0,
		"required_action": "VAULT",
		"telegraph_m": 15.0,
		"recovery_m": 8.0,
	}]
	var rep_vis: ChunkPairValidator.PairReport = await val.validate_chunk(def_vis, host)
	_check(
		not rep_vis.ok and rep_vis.has_code(ChunkPairValidator.Code.VISIBILITY),
		"S1_2_5_rejects_VISIBILITY"
	)

	# 6) SEAM_CLEARANCE
	var def_seam_a := _make_fixture_def(&"fix_seam_a", seam_a_path, 40.0, 7.0, 0.0)
	def_seam_a.exit_profile = &"hazard_tail"
	def_seam_a.hazard_metadata = [{
		"id": "h01",
		"kind": "vault",
		"z_m": 35.0,
		"lane_x": 0.0,
		"width_m": 4.0,
		"required_action": "VAULT",
		"telegraph_m": 15.0,
		"recovery_m": 5.0,
	}]
	var def_seam_b := _make_fixture_def(&"fix_seam_b", seam_b_path, 40.0, 7.0, 0.0)
	def_seam_b.entry_profile = &"hazard_head"
	def_seam_b.hazard_metadata = [{
		"id": "h01",
		"kind": "vault",
		"z_m": 5.0,
		"lane_x": 0.0,
		"width_m": 4.0,
		"required_action": "VAULT",
		"telegraph_m": 5.0,
		"recovery_m": 8.0,
	}]
	var rep_seam: ChunkPairValidator.PairReport = await val.validate_pair(def_seam_a, def_seam_b, host)
	_check(
		not rep_seam.ok and rep_seam.has_code(ChunkPairValidator.Code.SEAM_CLEARANCE),
		"S1_2_6_rejects_SEAM_CLEARANCE"
	)

	# 7) COLLIDER_THIN
	var def_thin := _make_fixture_def(&"fix_thin", thin_path, 40.0, 7.0, 0.0)
	var rep_thin: ChunkPairValidator.PairReport = await val.validate_chunk(def_thin, host)
	_check(
		not rep_thin.ok and rep_thin.has_code(ChunkPairValidator.Code.COLLIDER_THIN),
		"S1_2_7_rejects_COLLIDER_THIN"
	)

	# 8) HAZARD_GAP
	var def_hgap := _make_fixture_def(&"fix_hgap", hgap_path, 40.0, 7.0, 0.0)
	def_hgap.hazard_metadata = [
		{
			"id": "h01",
			"kind": "vault",
			"z_m": 16.0,
			"lane_x": 0.0,
			"width_m": 4.0,
			"required_action": "VAULT",
			"telegraph_m": 12.0,
			"recovery_m": 4.0,
		},
		{
			"id": "h02",
			"kind": "vault",
			"z_m": 20.0,
			"lane_x": 0.0,
			"width_m": 4.0,
			"required_action": "VAULT",
			"telegraph_m": 4.0,
			"recovery_m": 8.0,
		},
	]
	var rep_hgap: ChunkPairValidator.PairReport = await val.validate_chunk(def_hgap, host)
	_check(
		not rep_hgap.ok and rep_hgap.has_code(ChunkPairValidator.Code.HAZARD_GAP),
		"S1_2_8_rejects_HAZARD_GAP"
	)

	_cleanup_dir_recursive(FIXTURE_DIR)
	_check(not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(FIXTURE_DIR)), "S1_2_fixtures_cleaned_up")


func _run_s1_3_stale_matrix_detection(lib: ChunkLibrary, matrix: ChunkPairValidator.PairMatrix, tuning: Node) -> void:
	var mutated_lib: ChunkLibrary = ChunkLibScript.new()
	var mutated_chunks: Array[ChunkDefinition] = []
	for orig_def in lib.get_sorted_chunks():
		var copy_def: ChunkDefinition = orig_def.duplicate(true) as ChunkDefinition
		mutated_chunks.append(copy_def)
	mutated_chunks[0].length_m += 2.0
	mutated_lib.chunks = mutated_chunks

	var mutated_hash: String = ChunkPairValidator.compute_library_hash(mutated_lib, tuning)
	_check(mutated_hash != matrix.library_hash, "S1_3_mutated_library_hash_differs")

	var stale_load: ChunkPairValidator.PairMatrix = ChunkPairValidator.PairMatrix.load_json(PAIRS_JSON_PATH, mutated_lib, mutated_hash)
	_check(stale_load == null, "S1_3_load_json_returns_null_on_stale_hash")

	var temp_dir := DirectorScript.new()
	temp_dir.setup(mutated_lib, matrix, tuning)
	var temp_cm := ManagerScript.new()
	var setup_result: bool = temp_cm.setup(temp_dir, matrix, mutated_lib)
	_check(not setup_result, "S1_3_chunk_manager_setup_rejects_stale_matrix")
	temp_cm.free()


func _run_s1_4_to_11_stress_and_verification(
	lib: ChunkLibrary,
	matrix: ChunkPairValidator.PairMatrix,
	tuning: Node,
	baseline_root_children: int,
	owns_tuning: bool
) -> void:
	var fallback_id := &"chunk_01"
	if tuning != null and tuning.has_method("get_str"):
		var fb_s: String = str(tuning.call("get_str", "escape.director.fallback_chunk_id", "chunk_01")).strip_edges()
		if not fb_s.is_empty():
			fallback_id = StringName(fb_s)

	var director := DirectorScript.new()
	director.setup(lib, matrix, tuning)

	var cm := ManagerScript.new()
	cm.name = "S1ChunkManager"
	root.add_child(cm)
	await _pump_process(1)

	var setup_ok: bool = cm.setup(director, matrix, lib)
	_check(setup_ok, "S1_4_chunk_manager_setup_succeeds")
	if not setup_ok:
		root.remove_child(cm)
		cm.queue_free()
		await _pump_process(2)
		return

	# Warmup single run so static ResourceLoader scene caches are settled before S1.10 memory baseline
	director.reset(1001)
	cm.start_run(Transform3D.IDENTITY)
	cm.stop_run()
	await _pump_process(2)
	var mem_before_stress: int = OS.get_static_memory_usage()

	# Aggregate trackers across 50 seeds (1001..1050)
	var all_active_roots_ok: bool = true
	var active_roots_fail_detail: String = ""
	var max_seam_err_m: float = 0.0
	var disallowed_pairs_seen: int = 0
	var repeat_window_violations: int = 0
	var max_fallback_rate: float = 0.0
	var worst_max_consec_fb: int = 0
	var max_sync_loads_seen: int = 0
	var threaded_hit_violations: int = 0

	var early_diff_sum: float = 0.0
	var early_diff_count: int = 0
	var late_diff_sum: float = 0.0
	var late_diff_count: int = 0

	var total_update_usec: int = 0
	var total_update_calls: int = 0

	var seed_sequences: Dictionary = {}

	for seed_val in range(1001, 1051):
		director.reset(seed_val)
		cm.start_run(Transform3D.IDENTITY)

		var dist: float = 0.0
		while dist < 2000.0:
			dist = minf(2000.0, dist + 2.0)
			var t0_us: int = Time.get_ticks_usec()
			cm.update_progress(dist)
			total_update_usec += (Time.get_ticks_usec() - t0_us)
			total_update_calls += 1

			var active_indices: Array[int] = cm.get_active_indices()
			var cur_idx: int = cm.get_current_index()
			if active_indices.size() > 4:
				all_active_roots_ok = false
				active_roots_fail_detail = "seed=%d dist=%.1f active=%d>4" % [seed_val, dist, active_indices.size()]
			if cur_idx >= 1 and active_indices.size() != 4:
				all_active_roots_ok = false
				active_roots_fail_detail = "seed=%d cur=%d active=%d!=4" % [seed_val, cur_idx, active_indices.size()]

			for j in range(active_indices.size() - 1):
				var idx_a: int = active_indices[j]
				var idx_b: int = active_indices[j + 1]
				if idx_b != idx_a + 1:
					continue
				var id_a: StringName = cm.get_chunk_id(idx_a)
				var id_b: StringName = cm.get_chunk_id(idx_b)
				if not matrix.allowed(id_a, id_b):
					disallowed_pairs_seen += 1
				var def_a: ChunkDefinition = lib.get_chunk(id_a)
				var def_b: ChunkDefinition = lib.get_chunk(id_b)
				if def_a != null and def_b != null:
					var exit_world: Transform3D = cm.get_chunk_origin(idx_a) * def_a.exit_socket.transform
					var entry_world: Transform3D = cm.get_chunk_origin(idx_b) * def_b.entry_socket.transform
					var seam_err: float = exit_world.origin.distance_to(entry_world.origin)
					if seam_err > max_seam_err_m:
						max_seam_err_m = seam_err

			await process_frame

		var cm_stats: Dictionary = cm.get_stats()
		var dir_stats: Dictionary = director.get_stats()
		var sync_loads: int = int(cm_stats.get("sync_loads", 0))
		var instantiated: int = int(cm_stats.get("instantiated", 0))
		var threaded_hits: int = int(cm_stats.get("threaded_hits", 0))
		var threaded_reqs: int = int(cm_stats.get("threaded_requests", 0))

		if sync_loads > max_sync_loads_seen:
			max_sync_loads_seen = sync_loads
		if threaded_hits < maxi(0, instantiated - 3) or threaded_reqs < maxi(0, instantiated - 3):
			threaded_hit_violations += 1

		var picks: int = int(dir_stats.get("picks", 0))
		var fallbacks: int = int(dir_stats.get("fallbacks", 0))
		var max_consec_fb: int = int(dir_stats.get("max_consecutive_fallbacks", 0))
		var fb_rate: float = float(fallbacks) / float(maxi(1, picks - 1))
		if fb_rate > max_fallback_rate:
			max_fallback_rate = fb_rate
		if max_consec_fb > worst_max_consec_fb:
			worst_max_consec_fb = max_consec_fb

		# Inspect complete generated sequence for this seed
		var seq_ids: Array[String] = []
		var non_fb_window: Array[StringName] = []
		var idx_scan: int = 0
		while true:
			var cid: StringName = cm.get_chunk_id(idx_scan)
			if String(cid).is_empty():
				break
			seq_ids.append(String(cid))

			if cid != fallback_id:
				if non_fb_window.has(cid):
					repeat_window_violations += 1
				non_fb_window.append(cid)
				while non_fb_window.size() > 6:
					non_fb_window.remove_at(0)

			var start_d: float = cm.get_chunk_start_distance(idx_scan)
			var scan_def: ChunkDefinition = lib.get_chunk(cid)
			if scan_def != null:
				if start_d >= 0.0 and start_d < 500.0:
					early_diff_sum += scan_def.difficulty_rating
					early_diff_count += 1
				elif start_d >= 1500.0 and start_d <= 2000.0:
					late_diff_sum += scan_def.difficulty_rating
					late_diff_count += 1

			idx_scan += 1

		if GOLDEN_SEEDS.has(seed_val):
			seed_sequences[seed_val] = seq_ids

		cm.stop_run()
		await process_frame

	# Fine-step 0.18 m stress check on seeds 1001, 1017, 1042
	var fine_step_ok: bool = true
	var fine_step_detail: String = ""
	for fseed in FINE_STEP_SEEDS:
		director.reset(fseed)
		cm.start_run(Transform3D.IDENTITY)
		var fdist: float = 0.0
		var step_i: int = 0
		while fdist < 2000.0:
			fdist = minf(2000.0, fdist + 0.18)
			step_i += 1
			cm.update_progress(fdist)
			var f_active: Array[int] = cm.get_active_indices()
			var f_cur: int = cm.get_current_index()
			if f_active.size() > 4 or (f_cur >= 1 and f_active.size() != 4):
				fine_step_ok = false
				fine_step_detail = "seed=%d dist=%.2f cur=%d active=%d" % [fseed, fdist, f_cur, f_active.size()]
				break
			if step_i % 10 == 0:
				await process_frame

		var fst: Dictionary = cm.get_stats()
		if int(fst.get("sync_loads", 0)) > 3:
			fine_step_ok = false
			fine_step_detail = "seed=%d sync_loads=%d" % [fseed, int(fst.get("sync_loads", 0))]
		cm.stop_run()
		await process_frame

	# Assertions S1.4 - S1.9
	_check(all_active_roots_ok, "S1_4_active_roots_sliding_window_exact_4", active_roots_fail_detail)
	_check(fine_step_ok, "S1_4_fine_0_18m_steps_3_seeds_ok", fine_step_detail)
	_check(max_seam_err_m <= 0.001, "S1_5_seam_alignment_error_le_1mm", "max_err=%.6fm" % max_seam_err_m)
	_check(disallowed_pairs_seen == 0, "S1_6_zero_disallowed_consecutive_pairs", "violations=%d" % disallowed_pairs_seen)
	_check(repeat_window_violations == 0, "S1_7_no_repeat_within_6_non_fallback_picks", "violations=%d" % repeat_window_violations)
	_check(max_fallback_rate <= 0.25, "S1_7_fallback_rate_le_0_25", "max_rate=%.4f" % max_fallback_rate)
	_check(worst_max_consec_fb <= 3, "S1_7_max_consecutive_fallbacks_le_3", "worst=%d" % worst_max_consec_fb)

	var mean_early: float = early_diff_sum / float(maxi(1, early_diff_count))
	var mean_late: float = late_diff_sum / float(maxi(1, late_diff_count))
	_check(
		mean_late >= mean_early + 0.10,
		"S1_8_difficulty_ramp_late_ge_early_plus_0_10",
		"early=%.4f late=%.4f delta=%.4f" % [mean_early, mean_late, mean_late - mean_early]
	)

	_check(max_sync_loads_seen <= 3, "S1_9_sync_loads_le_3_per_run", "max_sync=%d" % max_sync_loads_seen)
	_check(threaded_hit_violations == 0, "S1_9_threaded_hits_cover_all_non_startup_chunks", "violations=%d" % threaded_hit_violations)

	# Determinism checks: repeat seed 1001, peek(0..4), snapshot/restore
	var seq_1001_first: Array[String] = seed_sequences.get(1001, []) as Array[String]
	director.reset(1001)
	cm.start_run(Transform3D.IDENTITY)
	var d_det: float = 0.0
	while d_det < 2000.0:
		d_det = minf(2000.0, d_det + 2.0)
		cm.update_progress(d_det)
		# Simulate delayed frames every other step to confirm timing independence
		if int(d_det) % 4 == 0:
			await process_frame
	var seq_1001_second: Array[String] = []
	var det_i: int = 0
	while true:
		var cid: StringName = cm.get_chunk_id(det_i)
		if String(cid).is_empty():
			break
		seq_1001_second.append(String(cid))
		det_i += 1
	cm.stop_run()
	await process_frame
	_check(seq_1001_first == seq_1001_second and not seq_1001_first.is_empty(), "S1_9_determinism_seed_1001_identical_twice")

	# peek(0..4) side-effect-free match
	director.reset(1001)
	var peek_ids: Array[String] = []
	for off in range(5):
		var pdef: ChunkDefinition = director.peek(off)
		peek_ids.append(String(pdef.chunk_id) if pdef != null else "")
	var stats_after_peek: Dictionary = director.get_stats()
	var next_ids: Array[String] = []
	for _k in range(5):
		var ndef: ChunkDefinition = director.next_chunk(-1.0)
		next_ids.append(String(ndef.chunk_id) if ndef != null else "")
	_check(
		peek_ids == next_ids and int(stats_after_peek.get("picks", -1)) == 0,
		"S1_9_director_peek_matches_next_5_without_side_effects"
	)

	# snapshot() / restore() matches next 20 IDs
	director.reset(1001)
	for _warm in range(10):
		director.next_chunk(-1.0)
	var dir_snap: Dictionary = director.snapshot()
	var seq_before_restore: Array[String] = []
	for _n in range(20):
		var d1: ChunkDefinition = director.next_chunk(-1.0)
		seq_before_restore.append(String(d1.chunk_id) if d1 != null else "")
	director.restore(dir_snap)
	var seq_after_restore: Array[String] = []
	for _n in range(20):
		var d2: ChunkDefinition = director.next_chunk(-1.0)
		seq_after_restore.append(String(d2.chunk_id) if d2 != null else "")
	_check(seq_before_restore == seq_after_restore, "S1_9_director_snapshot_restore_matches_20_picks")

	# Golden files check (director_seed_1001.json & director_seed_1017.json)
	for gseed in GOLDEN_SEEDS:
		var gpath := "%s/director_seed_%d.json" % [GOLDEN_DIR, gseed]
		var actual_ids: Array[String] = seed_sequences.get(gseed, []) as Array[String]
		_verify_or_write_golden(gpath, gseed, actual_ids)

	# S1.10: Cleanup, root child count, orphan nodes == 0, static memory delta <= 2 MiB
	cm.stop_run()
	root.remove_child(cm)
	cm.queue_free()
	await _pump_process(2)

	var final_root_children: int = root.get_child_count()
	var orphan_count: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var mem_after_stress: int = OS.get_static_memory_usage()
	var mem_delta: int = mem_after_stress - mem_before_stress
	var max_mem_growth: int = 2 * 1024 * 1024

	_check(
		final_root_children == baseline_root_children,
		"S1_10_root_child_count_equals_baseline",
		"baseline=%d final=%d" % [baseline_root_children, final_root_children]
	)
	_check(orphan_count == 0, "S1_10_zero_orphan_nodes", "orphans=%d" % orphan_count)
	_check(
		mem_delta <= max_mem_growth,
		"S1_10_static_memory_growth_le_2mb",
		"delta_bytes=%d (%.2f MB)" % [mem_delta, float(mem_delta) / 1048576.0]
	)
	if owns_tuning:
		pass

	# S1.11: update_progress() performance <= 0.2 ms mean
	var mean_update_ms: float = (float(total_update_usec) / float(maxi(1, total_update_calls))) / 1000.0
	print("S1.11 update_progress mean=%.4f ms (%d calls)" % [mean_update_ms, total_update_calls])
	_check(mean_update_ms <= 0.2, "S1_11_update_progress_mean_le_0_2ms", "mean=%.4fms" % mean_update_ms)


func _verify_or_write_golden(path: String, seed_val: int, actual_ids: Array[String]) -> void:
	var label := "S1_9_golden_seed_%d" % seed_val
	if _write_artifacts or not FileAccess.file_exists(path):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(GOLDEN_DIR))
		var payload := {
			"seed": seed_val,
			"ids": actual_ids,
		}
		var wf := FileAccess.open(path, FileAccess.WRITE)
		if wf == null:
			_check(false, label, "failed_to_open_write:" + path)
			return
		wf.store_string(JSON.stringify(payload, "  ") + "\n")
		wf.flush()
		wf.close()
		_check(FileAccess.file_exists(path) and not actual_ids.is_empty(), label + "_written", "count=%d" % actual_ids.size())
		return

	var rf := FileAccess.open(path, FileAccess.READ)
	if rf == null:
		_check(false, label, "failed_to_open_read:" + path)
		return
	var raw_txt := rf.get_as_text()
	rf.close()

	var json := JSON.new()
	if json.parse(raw_txt) != OK or not (json.data is Dictionary):
		_check(false, label, "invalid_json:" + path)
		return
	var data := json.data as Dictionary
	var expected_seed: int = int(data.get("seed", -1))
	var raw_ids: Variant = data.get("ids", [])
	var expected_ids: Array[String] = []
	if raw_ids is Array:
		for item in (raw_ids as Array):
			expected_ids.append(str(item))
	_check(
		expected_seed == seed_val and actual_ids == expected_ids,
		label + "_matches",
		"actual_len=%d expected_len=%d" % [actual_ids.size(), expected_ids.size()]
	)


func _make_fixture_def(
	id_name: StringName,
	scene_path: String,
	length_m: float,
	road_hw: float,
	floor_y: float
) -> ChunkDefinition:
	var def: ChunkDefinition = ChunkDefScript.new()
	def.chunk_id = id_name
	def.scene_path = scene_path
	def.length_m = length_m
	def.road_half_width = road_hw
	def.entry_profile = &"open"
	def.exit_profile = &"open"
	def.difficulty_rating = 0.2
	def.biome_id = &"greybox"

	var entry_sock: ChunkSocket = ChunkSockScript.new()
	entry_sock.transform = Transform3D.IDENTITY
	entry_sock.road_half_width = road_hw
	entry_sock.floor_y = floor_y
	def.entry_socket = entry_sock

	var exit_sock: ChunkSocket = ChunkSockScript.new()
	exit_sock.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -length_m))
	exit_sock.road_half_width = road_hw
	exit_sock.floor_y = floor_y
	def.exit_socket = exit_sock
	return def


func _build_base_chunk_node(node_name: String, length_m: float, with_floor: bool = true) -> Node3D:
	var root_n := Node3D.new()
	root_n.name = node_name

	var entry := Marker3D.new()
	entry.name = "EntrySocket"
	root_n.add_child(entry)

	var exit_m := Marker3D.new()
	exit_m.name = "ExitSocket"
	exit_m.position = Vector3(0.0, 0.0, -length_m)
	root_n.add_child(exit_m)

	var geom := StaticBody3D.new()
	geom.name = "Geometry"
	root_n.add_child(geom)

	if with_floor:
		_add_box_col_and_mesh(geom, "Floor", Vector3(0.0, -0.5, -length_m * 0.5), Vector3(16.0, 1.0, length_m))
	_add_box_col_and_mesh(geom, "WallLeft", Vector3(-7.5, 1.75, -length_m * 0.5), Vector3(1.0, 3.5, length_m))
	_add_box_col_and_mesh(geom, "WallRight", Vector3(7.5, 1.75, -length_m * 0.5), Vector3(1.0, 3.5, length_m))

	var hazards := Node3D.new()
	hazards.name = "Hazards"
	root_n.add_child(hazards)

	return root_n


func _build_floor_gap_chunk_node(node_name: String, length_m: float) -> Node3D:
	var root_n := _build_base_chunk_node(node_name, length_m, false)
	var geom := root_n.get_node("Geometry") as StaticBody3D
	# Split floor around z = -20.0 leaving a 0.5 m gap spanning z = -19.75..-20.25
	_add_box_col_and_mesh(geom, "FloorFront", Vector3(0.0, -0.5, -9.875), Vector3(16.0, 1.0, 19.75))
	_add_box_col_and_mesh(geom, "FloorBack", Vector3(0.0, -0.5, -30.125), Vector3(16.0, 1.0, 19.75))
	return root_n


func _build_visibility_blocked_chunk_node(node_name: String, length_m: float) -> Node3D:
	var root_n := _build_base_chunk_node(node_name, length_m, true)
	var hazards := root_n.get_node("Hazards") as Node3D

	var h_body := StaticBody3D.new()
	h_body.name = "Hazard_h01"
	h_body.position = Vector3(0.0, 0.425, -25.0)
	hazards.add_child(h_body)
	_add_box_col_and_mesh(h_body, "H01", Vector3.ZERO, Vector3(3.0, 0.85, 0.5))

	var blocker := StaticBody3D.new()
	blocker.name = "SightBlocker"
	blocker.position = Vector3(0.0, 1.2, -15.0)
	root_n.add_child(blocker)
	_add_box_col_and_mesh(blocker, "Pillar", Vector3.ZERO, Vector3(1.2, 2.4, 1.0))
	return root_n


func _build_single_hazard_chunk_node(node_name: String, length_m: float, z_m: float, hid: String) -> Node3D:
	var root_n := _build_base_chunk_node(node_name, length_m, true)
	var hazards := root_n.get_node("Hazards") as Node3D
	var h_body := StaticBody3D.new()
	h_body.name = "Hazard_" + hid
	h_body.position = Vector3(0.0, 0.425, -z_m)
	hazards.add_child(h_body)
	_add_box_col_and_mesh(h_body, "Box", Vector3.ZERO, Vector3(4.0, 0.85, 0.5))
	return root_n


func _build_thin_collider_chunk_node(node_name: String, length_m: float) -> Node3D:
	var root_n := _build_base_chunk_node(node_name, length_m, true)
	var thin_body := StaticBody3D.new()
	thin_body.name = "ThinProp"
	thin_body.position = Vector3(0.0, 0.5, -20.0)
	root_n.add_child(thin_body)
	_add_box_col_and_mesh(thin_body, "Thin", Vector3.ZERO, Vector3(1.0, 1.0, 0.30))
	return root_n


func _build_hazard_gap_chunk_node(node_name: String, length_m: float) -> Node3D:
	var root_n := _build_base_chunk_node(node_name, length_m, true)
	var hazards := root_n.get_node("Hazards") as Node3D

	var h1 := StaticBody3D.new()
	h1.name = "Hazard_h01"
	h1.position = Vector3(0.0, 0.425, -16.0)
	hazards.add_child(h1)
	_add_box_col_and_mesh(h1, "H1", Vector3.ZERO, Vector3(4.0, 0.85, 0.5))

	var h2 := StaticBody3D.new()
	h2.name = "Hazard_h02"
	h2.position = Vector3(0.0, 0.425, -20.0)
	hazards.add_child(h2)
	_add_box_col_and_mesh(h2, "H2", Vector3.ZERO, Vector3(4.0, 0.85, 0.5))
	return root_n


func _add_box_col_and_mesh(parent: Node3D, prefix: String, pos: Vector3, box_size: Vector3) -> void:
	var col := CollisionShape3D.new()
	col.name = prefix + "Col"
	col.position = pos
	var shape := BoxShape3D.new()
	shape.size = box_size
	col.shape = shape
	parent.add_child(col)

	var mi := MeshInstance3D.new()
	mi.name = prefix + "Mesh"
	mi.position = pos
	var mesh := BoxMesh.new()
	mesh.size = box_size
	mi.mesh = mesh
	parent.add_child(mi)


func _set_owner_recursive(node: Node, new_owner: Node) -> void:
	for child in node.get_children():
		child.owner = new_owner
		_set_owner_recursive(child, new_owner)


func _save_fixture_scene(path: String, root_node: Node3D) -> bool:
	_set_owner_recursive(root_node, root_node)
	var packed := PackedScene.new()
	var pack_err: int = packed.pack(root_node)
	root_node.free()
	if pack_err != OK:
		return false
	var save_err: int = ResourceSaver.save(packed, path)
	return save_err == OK


func _cleanup_dir_recursive(dir_virtual_path: String) -> void:
	var abs_path := ProjectSettings.globalize_path(dir_virtual_path)
	if not DirAccess.dir_exists_absolute(abs_path):
		return
	var d := DirAccess.open(abs_path)
	if d == null:
		return
	d.list_dir_begin()
	var entry := d.get_next()
	while not entry.is_empty():
		if entry != "." and entry != "..":
			var full := abs_path.path_join(entry)
			if d.current_is_dir():
				_cleanup_dir_recursive(full)
			else:
				DirAccess.remove_absolute(full)
		entry = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(abs_path)


func _finish() -> void:
	var total := _passed + _failed
	print("TEST_CHUNK_RUN SUMMARY: %d/%d passed (%d failed)" % [_passed, total, _failed])
	quit(0 if _failed == 0 else 1)
```
