# Gemini Response (RESPONSE_04_GEMINI_002B_A2)
- URL: https://gemini.google.com/app/eeea81c99cb6834d?pli=1
- Blocks: 1

## Game/scripts/chunks/chunk_pair_validator.gd
Heading: `Game/scripts/chunks/chunk_pair_validator.gd`
```GDScript
class_name ChunkPairValidator
extends RefCounted

enum Code {
	OK,
	DEF_INVALID,
	SOCKET_MISALIGNED,
	WIDTH_MISMATCH,
	CLEARANCE_BLOCKED,
	FLOOR_STEP,
	FLOOR_GAP,
	SEAM_CLEARANCE,
	VISIBILITY,
	POST_HAZARD,
	HAZARD_GAP,
	ACTION_INCOMPAT,
	PROFILE_INCOMPAT,
	COLLIDER_THIN,
	BUDGET_MESHES,
	BUDGET_TRIS,
	SHADOW_LIGHT,
}

const VALIDATOR_VERSION := "validator_v1"

const DEFAULT_CFG := {
	"min_length_m": 40.0,
	"max_length_m": 60.0,
	"profile_window_m": 12.0,
	"max_meshes": 18,
	"max_tris": 1000,
	"min_collider_dim_m": 0.5,
	"floor_step_tol_m": 0.02,
	"socket_pos_tol_m": 0.01,
	"socket_yaw_tol_deg": 0.5,
	"width_tol_m": 0.001,
	"seam_clear_half_len_m": 5.0,
	"seam_clearance_m": 15.0,
	"visibility_m": 25.0,
	"post_hazard_m": 8.0,
	"hazard_gap_min_m": 6.0,
	"speed_max_mps": 6.0,
	"min_gap_time_s": 0.9,
}


class PairIssue:
	extends RefCounted

	var code: int = 0
	var severity: StringName = &"ERROR"
	var measured: float = 0.0
	var limit: float = 0.0
	var detail: String = ""

	func _init(
		p_code: int = 0,
		p_severity: StringName = &"ERROR",
		p_measured: float = 0.0,
		p_limit: float = 0.0,
		p_detail: String = ""
	) -> void:
		code = p_code
		severity = p_severity
		measured = p_measured
		limit = p_limit
		detail = p_detail

	func to_dict() -> Dictionary:
		return {
			"code": code,
			"severity": String(severity),
			"measured": measured,
			"limit": limit,
			"detail": detail,
		}

	static func from_dict(d: Dictionary) -> PairIssue:
		var item := PairIssue.new()
		item.code = int(d.get("code", 0))
		item.severity = StringName(str(d.get("severity", "ERROR")))
		item.measured = float(d.get("measured", 0.0))
		item.limit = float(d.get("limit", 0.0))
		item.detail = str(d.get("detail", ""))
		return item


class PairReport:
	extends RefCounted

	var ok: bool = true
	var issues: Array[PairIssue] = []

	func add_issue(
		p_code: int,
		p_severity: StringName = &"ERROR",
		p_measured: float = 0.0,
		p_limit: float = 0.0,
		p_detail: String = ""
	) -> void:
		var issue := PairIssue.new(p_code, p_severity, p_measured, p_limit, p_detail)
		issues.append(issue)
		if p_severity == &"ERROR":
			ok = false

	func has_code(c: int) -> bool:
		for issue in issues:
			if issue != null and issue.code == c:
				return true
		return false

	func merge_from(other: PairReport, prefix: String = "") -> void:
		if other == null:
			return
		for issue in other.issues:
			if issue == null:
				continue
			var merged_detail := issue.detail if prefix.is_empty() else ("%s:%s" % [prefix, issue.detail])
			var duplicate := false
			for existing in issues:
				if existing.code == issue.code and existing.detail == merged_detail:
					duplicate = true
					break
			if not duplicate:
				add_issue(issue.code, issue.severity, issue.measured, issue.limit, merged_detail)

	func to_dict() -> Dictionary:
		var serialized: Array[Dictionary] = []
		for issue in issues:
			if issue != null:
				serialized.append(issue.to_dict())
		return {
			"ok": ok,
			"issues": serialized,
		}

	static func from_dict(d: Dictionary) -> PairReport:
		var rep := PairReport.new()
		rep.ok = bool(d.get("ok", true))
		var raw_issues: Variant = d.get("issues", [])
		if raw_issues is Array:
			for entry in (raw_issues as Array):
				if entry is Dictionary:
					var issue := PairIssue.from_dict(entry as Dictionary)
					rep.issues.append(issue)
					if issue.severity == &"ERROR":
						rep.ok = false
		return rep


class PairMatrix:
	extends RefCounted

	const _PAIR_SEP := "->"
	const _MATRIX_SCHEMA := 1

	var library_hash: String = ""
	var _entries: Dictionary = {}
	var _chunk_reports: Dictionary = {}

	static func _pair_key(a_id: StringName, b_id: StringName) -> String:
		return "%s%s%s" % [String(a_id), _PAIR_SEP, String(b_id)]

	func allowed(a_id: StringName, b_id: StringName) -> bool:
		var rep := report(a_id, b_id)
		return rep != null and rep.ok

	func report(a_id: StringName, b_id: StringName) -> PairReport:
		var key := _pair_key(a_id, b_id)
		if _entries.has(key):
			return _entries[key] as PairReport
		return null

	func set_entry(a_id: StringName, b_id: StringName, rep: PairReport) -> void:
		_entries[_pair_key(a_id, b_id)] = rep

	func set_chunk_report(chunk_id: StringName, rep: PairReport) -> void:
		_chunk_reports[String(chunk_id)] = rep

	func chunk_report(chunk_id: StringName) -> PairReport:
		var k := String(chunk_id)
		if _chunk_reports.has(k):
			return _chunk_reports[k] as PairReport
		return null

	func get_pair_count() -> int:
		return _entries.size()

	func save_json(path: String) -> bool:
		var dir_path := path.get_base_dir()
		if not dir_path.is_empty() and dir_path.begins_with("user://"):
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))

		var sorted_keys: Array[String] = []
		for k in _entries.keys():
			sorted_keys.append(str(k))
		sorted_keys.sort()

		var pairs_dict: Dictionary = {}
		for k in sorted_keys:
			var rep := _entries[k] as PairReport
			if rep != null:
				pairs_dict[k] = rep.to_dict()

		var chunk_keys: Array[String] = []
		for k in _chunk_reports.keys():
			chunk_keys.append(str(k))
		chunk_keys.sort()

		var chunks_dict: Dictionary = {}
		for k in chunk_keys:
			var crep := _chunk_reports[k] as PairReport
			if crep != null:
				chunks_dict[k] = crep.to_dict()

		var payload := {
			"schema_version": _MATRIX_SCHEMA,
			"library_hash": library_hash,
			"pairs": pairs_dict,
			"chunks": chunks_dict,
		}

		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			return false
		file.store_string(JSON.stringify(payload, "  "))
		file.flush()
		file.close()
		return true

	static func load_json(path: String, lib: ChunkLibrary, expected_hash: String = "") -> PairMatrix:
		if path.strip_edges().is_empty() or not FileAccess.file_exists(path):
			return null
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			return null
		var raw_text := file.get_as_text()
		file.close()

		var json := JSON.new()
		if json.parse(raw_text) != OK or not (json.data is Dictionary):
			return null

		var root_dict := json.data as Dictionary
		if not root_dict.has("library_hash") or not root_dict.has("pairs"):
			return null
		if not (root_dict["pairs"] is Dictionary):
			return null

		var saved_hash := str(root_dict["library_hash"])
		var target_hash := expected_hash
		if target_hash.is_empty() and lib != null:
			var tuning_node: Node = null
			var loop := Engine.get_main_loop()
			if loop is SceneTree:
				tuning_node = (loop as SceneTree).root.get_node_or_null("Tuning")
			target_hash = _compute_library_hash_internal(lib, tuning_node)

		if not target_hash.is_empty() and saved_hash != target_hash:
			return null

		var matrix := PairMatrix.new()
		matrix.library_hash = saved_hash

		var pairs_dict := root_dict["pairs"] as Dictionary
		for key_var in pairs_dict.keys():
			var key_str := str(key_var)
			var val: Variant = pairs_dict[key_var]
			if not (val is Dictionary):
				return null
			matrix._entries[key_str] = PairReport.from_dict(val as Dictionary)

		if root_dict.has("chunks") and root_dict["chunks"] is Dictionary:
			var chunks_dict := root_dict["chunks"] as Dictionary
			for ck_var in chunks_dict.keys():
				var cval: Variant = chunks_dict[ck_var]
				if cval is Dictionary:
					matrix._chunk_reports[str(ck_var)] = PairReport.from_dict(cval as Dictionary)

		return matrix

	static func _read_normalized_file_sha256(path: String) -> String:
		if path.strip_edges().is_empty() or not FileAccess.file_exists(path):
			return "missing"
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			return "unreadable"
		var txt := file.get_as_text()
		file.close()
		txt = txt.replace("\r\n", "\n").replace("\r", "\n")
		return txt.sha256_text()

	static func _serialize_socket(sock: ChunkSocket) -> String:
		if sock == null:
			return "null"
		var t := sock.transform
		return "o=(%.4f,%.4f,%.4f)|bx=(%.4f,%.4f,%.4f)|by=(%.4f,%.4f,%.4f)|bz=(%.4f,%.4f,%.4f)|w=%.4f|fy=%.4f" % [
			t.origin.x, t.origin.y, t.origin.z,
			t.basis.x.x, t.basis.x.y, t.basis.x.z,
			t.basis.y.x, t.basis.y.y, t.basis.y.z,
			t.basis.z.x, t.basis.z.y, t.basis.z.z,
			sock.road_half_width,
			sock.floor_y,
		]

	static func _serialize_dict_canonical(d: Dictionary) -> String:
		var keys: Array[String] = []
		for k in d.keys():
			keys.append(str(k))
		keys.sort()
		var parts := PackedStringArray()
		for k in keys:
			var v: Variant = d[k]
			if v is float:
				parts.append("%s=%.4f" % [k, float(v)])
			elif v is Dictionary:
				parts.append("%s={%s}" % [k, _serialize_dict_canonical(v as Dictionary)])
			else:
				parts.append("%s=%s" % [k, str(v)])
		return ",".join(parts)

	static func _read_cfg_internal(tuning_node: Node) -> Dictionary:
		var cfg := {
			"min_length_m": 40.0,
			"max_length_m": 60.0,
			"profile_window_m": 12.0,
			"max_meshes": 18,
			"max_tris": 1000,
			"min_collider_dim_m": 0.5,
			"floor_step_tol_m": 0.02,
			"socket_pos_tol_m": 0.01,
			"socket_yaw_tol_deg": 0.5,
			"width_tol_m": 0.001,
			"seam_clear_half_len_m": 5.0,
			"seam_clearance_m": 15.0,
			"visibility_m": 25.0,
			"post_hazard_m": 8.0,
			"hazard_gap_min_m": 6.0,
			"speed_max_mps": 6.0,
			"min_gap_time_s": 0.9,
		}
		if tuning_node == null:
			return cfg
		if tuning_node.has_method("get_float"):
			var esc_fwd := float(tuning_node.call("get_float", "escape.forward_speed", 6.0))
			cfg["speed_max_mps"] = float(tuning_node.call("get_float", "chunks.speed_max_mps", esc_fwd))
			cfg["min_length_m"] = float(tuning_node.call("get_float", "chunks.min_length_m", cfg["min_length_m"]))
			cfg["max_length_m"] = float(tuning_node.call("get_float", "chunks.max_length_m", cfg["max_length_m"]))
			cfg["profile_window_m"] = float(tuning_node.call("get_float", "chunks.profile_window_m", cfg["profile_window_m"]))
			cfg["min_collider_dim_m"] = float(tuning_node.call("get_float", "chunks.min_collider_dim_m", cfg["min_collider_dim_m"]))
			cfg["floor_step_tol_m"] = float(tuning_node.call("get_float", "chunks.floor_step_tol_m", cfg["floor_step_tol_m"]))
			cfg["socket_pos_tol_m"] = float(tuning_node.call("get_float", "chunks.socket_pos_tol_m", cfg["socket_pos_tol_m"]))
			cfg["socket_yaw_tol_deg"] = float(tuning_node.call("get_float", "chunks.socket_yaw_tol_deg", cfg["socket_yaw_tol_deg"]))
			cfg["width_tol_m"] = float(tuning_node.call("get_float", "chunks.width_tol_m", cfg["width_tol_m"]))
			cfg["seam_clear_half_len_m"] = float(tuning_node.call("get_float", "chunks.seam_clear_half_len_m", cfg["seam_clear_half_len_m"]))
			cfg["seam_clearance_m"] = float(tuning_node.call("get_float", "chunks.seam_clearance_m", cfg["seam_clearance_m"]))
			cfg["visibility_m"] = float(tuning_node.call("get_float", "chunks.visibility_m", cfg["visibility_m"]))
			cfg["post_hazard_m"] = float(tuning_node.call("get_float", "chunks.post_hazard_m", cfg["post_hazard_m"]))
			cfg["hazard_gap_min_m"] = float(tuning_node.call("get_float", "chunks.hazard_gap_min_m", cfg["hazard_gap_min_m"]))
			cfg["min_gap_time_s"] = float(tuning_node.call("get_float", "chunks.min_gap_time_s", cfg["min_gap_time_s"]))
		if tuning_node.has_method("get_int"):
			cfg["max_meshes"] = int(tuning_node.call("get_int", "chunks.max_meshes", cfg["max_meshes"]))
			cfg["max_tris"] = int(tuning_node.call("get_int", "chunks.max_tris", cfg["max_tris"]))
		return cfg

	static func _compute_library_hash_internal(lib: ChunkLibrary, tuning_node: Node = null) -> String:
		var lines := PackedStringArray()
		lines.append("validator_v1")

		var cfg := _read_cfg_internal(tuning_node)
		var cfg_keys: Array[String] = []
		for k in cfg.keys():
			cfg_keys.append(str(k))
		cfg_keys.sort()
		for k in cfg_keys:
			var v: Variant = cfg[k]
			if v is float:
				lines.append("cfg.%s=%.4f" % [k, float(v)])
			else:
				lines.append("cfg.%s=%s" % [k, str(v)])

		if lib != null:
			if not lib.resource_path.strip_edges().is_empty():
				lines.append("lib_res=%s:%s" % [lib.resource_path, _read_normalized_file_sha256(lib.resource_path)])
			var sorted_chunks := lib.get_sorted_chunks()
			for def in sorted_chunks:
				lines.append("chunk=%s" % String(def.chunk_id))
				lines.append("scene_path=%s" % def.scene_path)
				lines.append("length_m=%.4f" % def.length_m)
				lines.append("road_half_width=%.4f" % def.road_half_width)
				lines.append("entry_profile=%s" % String(def.entry_profile))
				lines.append("exit_profile=%s" % String(def.exit_profile))
				lines.append("difficulty=%.4f" % def.difficulty_rating)
				lines.append("biome=%s" % String(def.biome_id))
				lines.append("actions=%s" % ",".join(def.available_actions))
				lines.append("entry_socket=%s" % _serialize_socket(def.entry_socket))
				lines.append("exit_socket=%s" % _serialize_socket(def.exit_socket))
				for i in range(def.hazard_metadata.size()):
					lines.append("hazard[%d]=%s" % [i, _serialize_dict_canonical(def.hazard_metadata[i])])
				if not def.resource_path.strip_edges().is_empty():
					lines.append("def_tres=%s:%s" % [def.resource_path, _read_normalized_file_sha256(def.resource_path)])
				lines.append("scene_sha=%s" % _read_normalized_file_sha256(def.scene_path))

		var joined := "\n".join(lines).replace("\r\n", "\n").replace("\r", "\n")
		return joined.sha256_text()


static func compute_library_hash(lib: ChunkLibrary, tuning_node: Node = null) -> String:
	return PairMatrix._compute_library_hash_internal(lib, tuning_node)


func validate_chunk(def: ChunkDefinition, host: Node3D) -> PairReport:
	var rep := PairReport.new()
	var tuning := _get_tuning(host)
	var cfg := PairMatrix._read_cfg_internal(tuning)

	if def == null:
		rep.add_issue(Code.DEF_INVALID, &"ERROR", 0.0, 1.0, "chunk_def_null")
		return rep

	var self_issues := def.validate_self(float(cfg["min_length_m"]), float(cfg["max_length_m"]))
	for issue_str in self_issues:
		rep.add_issue(Code.DEF_INVALID, &"ERROR", 0.0, 0.0, issue_str)

	var window_m := float(cfg["profile_window_m"])
	var exp_entry := def.expected_entry_profile(window_m)
	if def.entry_profile != exp_entry:
		rep.add_issue(
			Code.DEF_INVALID,
			&"ERROR",
			0.0,
			window_m,
			"entry_profile_mismatch:declared=%s,expected=%s" % [String(def.entry_profile), String(exp_entry)]
		)
	var exp_exit := def.expected_exit_profile(window_m)
	if def.exit_profile != exp_exit:
		rep.add_issue(
			Code.DEF_INVALID,
			&"ERROR",
			0.0,
			window_m,
			"exit_profile_mismatch:declared=%s,expected=%s" % [String(def.exit_profile), String(exp_exit)]
		)

	var sorted_hazards := _extract_sorted_hazards(def.hazard_metadata)
	_check_chunk_hazard_spacing(def, sorted_hazards, cfg, rep)

	if def.entry_socket != null and absf(def.entry_socket.road_half_width - def.road_half_width) > float(cfg["width_tol_m"]):
		rep.add_issue(
			Code.WIDTH_MISMATCH,
			&"ERROR",
			def.entry_socket.road_half_width,
			def.road_half_width,
			"entry_socket_road_half_width_mismatch"
		)
	if def.exit_socket != null and absf(def.exit_socket.road_half_width - def.road_half_width) > float(cfg["width_tol_m"]):
		rep.add_issue(
			Code.WIDTH_MISMATCH,
			&"ERROR",
			def.exit_socket.road_half_width,
			def.road_half_width,
			"exit_socket_road_half_width_mismatch"
		)

	var packed := def.get_scene()
	if packed == null or host == null or not host.is_inside_tree():
		if packed == null and not rep.has_code(Code.DEF_INVALID):
			rep.add_issue(Code.DEF_INVALID, &"ERROR", 0.0, 0.0, "scene_load_failed:" + def.scene_path)
		return rep

	var temp_root := Node3D.new()
	temp_root.name = "_ValChunkTemp"
	var inst := packed.instantiate()
	if not (inst is Node3D):
		if inst != null:
			inst.free()
		temp_root.free()
		rep.add_issue(Code.DEF_INVALID, &"ERROR", 0.0, 0.0, "scene_root_not_node3d")
		return rep

	var chunk_node := inst as Node3D
	temp_root.add_child(chunk_node)
	host.add_child(temp_root)

	var tree := host.get_tree()
	await tree.physics_frame

	_check_scene_sockets(def, chunk_node, cfg, rep)
	_check_scene_budgets_and_colliders(chunk_node, cfg, rep)

	var world_3d := host.get_world_3d()
	if world_3d != null and world_3d.direct_space_state != null:
		var space := world_3d.direct_space_state
		_check_chunk_floor_grid(def, chunk_node, space, cfg, rep)
		_check_chunk_visibility(def, chunk_node, sorted_hazards, space, cfg, rep)

	host.remove_child(temp_root)
	temp_root.queue_free()
	await tree.process_frame
	return rep


func validate_pair(a: ChunkDefinition, b: ChunkDefinition, host: Node3D) -> PairReport:
	var rep := PairReport.new()
	var tuning := _get_tuning(host)
	var cfg := PairMatrix._read_cfg_internal(tuning)

	if a == null or b == null:
		rep.add_issue(Code.DEF_INVALID, &"ERROR", 0.0, 1.0, "pair_chunk_def_null")
		return rep

	var min_len := float(cfg["min_length_m"])
	var max_len := float(cfg["max_length_m"])
	for issue_str in a.validate_self(min_len, max_len):
		rep.add_issue(Code.DEF_INVALID, &"ERROR", 0.0, 0.0, "a:" + issue_str)
	for issue_str in b.validate_self(min_len, max_len):
		rep.add_issue(Code.DEF_INVALID, &"ERROR", 0.0, 0.0, "b:" + issue_str)

	var width_tol := float(cfg["width_tol_m"])
	var width_diff := absf(a.road_half_width - b.road_half_width)
	if width_diff > width_tol:
		rep.add_issue(Code.WIDTH_MISMATCH, &"ERROR", width_diff, width_tol, "chunk_road_half_width_mismatch")
	if a.exit_socket != null and b.entry_socket != null:
		var sock_w_diff := absf(a.exit_socket.road_half_width - b.entry_socket.road_half_width)
		if sock_w_diff > width_tol:
			rep.add_issue(Code.WIDTH_MISMATCH, &"ERROR", sock_w_diff, width_tol, "socket_road_half_width_mismatch")

	if a.exit_profile == &"hazard_tail" and b.entry_profile == &"hazard_head":
		rep.add_issue(Code.PROFILE_INCOMPAT, &"ERROR", 1.0, 0.0, "hazard_tail_into_hazard_head_forbidden")

	var hazards_a := _extract_sorted_hazards(a.hazard_metadata)
	var hazards_b := _extract_sorted_hazards(b.hazard_metadata)
	if not hazards_a.is_empty() and not hazards_b.is_empty():
		var last_z_a := float(hazards_a[hazards_a.size() - 1]["z_m"])
		var first_z_b := float(hazards_b[0]["z_m"])
		var seam_gap := (a.length_m - last_z_a) + first_z_b
		var seam_clear_limit := float(cfg["seam_clearance_m"])
		if seam_gap < seam_clear_limit:
			rep.add_issue(
				Code.SEAM_CLEARANCE,
				&"ERROR",
				seam_gap,
				seam_clear_limit,
				"seam_hazard_gap_too_short:%.2f<%.2f" % [seam_gap, seam_clear_limit]
			)
		var speed_max := maxf(0.01, float(cfg["speed_max_mps"]))
		var gap_time := seam_gap / speed_max
		var min_gap_t := float(cfg["min_gap_time_s"])
		if gap_time < min_gap_t:
			rep.add_issue(
				Code.ACTION_INCOMPAT,
				&"ERROR",
				gap_time,
				min_gap_t,
				"seam_solvability_time_too_short:%.2fs<%.2fs" % [gap_time, min_gap_t]
			)

	if a.exit_socket == null or b.entry_socket == null:
		return rep

	var packed_a := a.get_scene()
	var packed_b := b.get_scene()
	if packed_a == null or packed_b == null or host == null or not host.is_inside_tree():
		return rep

	var inst_a_raw := packed_a.instantiate()
	var inst_b_raw := packed_b.instantiate()
	if not (inst_a_raw is Node3D) or not (inst_b_raw is Node3D):
		if inst_a_raw != null:
			inst_a_raw.free()
		if inst_b_raw != null:
			inst_b_raw.free()
		rep.add_issue(Code.DEF_INVALID, &"ERROR", 0.0, 0.0, "pair_scene_root_not_node3d")
		return rep

	var temp_root := Node3D.new()
	temp_root.name = "_ValPairTemp"
	var node_a := inst_a_raw as Node3D
	var node_b := inst_b_raw as Node3D
	node_a.transform = Transform3D.IDENTITY
	node_b.transform = a.exit_socket.transform * b.entry_socket.transform.affine_inverse()
	temp_root.add_child(node_a)
	temp_root.add_child(node_b)
	host.add_child(temp_root)

	var tree := host.get_tree()
	await tree.physics_frame

	_check_pair_socket_alignment(a, b, node_a, node_b, cfg, rep)

	var world_3d := host.get_world_3d()
	if world_3d != null and world_3d.direct_space_state != null:
		var space := world_3d.direct_space_state
		var seam_xform := node_a.global_transform * a.exit_socket.transform
		var road_hw := minf(a.road_half_width, b.road_half_width)
		_check_seam_corridor_clearance(seam_xform, road_hw, space, cfg, rep)
		_check_seam_floor_grid(seam_xform, road_hw, a.exit_socket.floor_y, b.entry_socket.floor_y, space, cfg, rep)
		_check_pair_cross_seam_visibility(a, b, seam_xform, hazards_a, hazards_b, space, cfg, rep)

	host.remove_child(temp_root)
	temp_root.queue_free()
	await tree.process_frame
	return rep


func validate_library(lib: ChunkLibrary, host: Node3D) -> PairMatrix:
	var matrix := PairMatrix.new()
	var tuning := _get_tuning(host)
	matrix.library_hash = compute_library_hash(lib, tuning)
	if lib == null:
		return matrix

	var sorted_chunks := lib.get_sorted_chunks()
	var chunk_reports: Dictionary = {}
	for def in sorted_chunks:
		var c_rep := await validate_chunk(def, host)
		chunk_reports[def.chunk_id] = c_rep
		matrix.set_chunk_report(def.chunk_id, c_rep)

	for a in sorted_chunks:
		var rep_a := chunk_reports.get(a.chunk_id, null) as PairReport
		for b in sorted_chunks:
			var rep_b := chunk_reports.get(b.chunk_id, null) as PairReport
			var p_rep := await validate_pair(a, b, host)
			if rep_a != null and not rep_a.ok:
				p_rep.merge_from(rep_a, "chunk_a")
			if rep_b != null and not rep_b.ok:
				p_rep.merge_from(rep_b, "chunk_b")
			matrix.set_entry(a.chunk_id, b.chunk_id, p_rep)

	return matrix


func _check_chunk_hazard_spacing(
	def: ChunkDefinition,
	sorted_hazards: Array[Dictionary],
	cfg: Dictionary,
	rep: PairReport
) -> void:
	if sorted_hazards.is_empty():
		return

	var post_min := float(cfg["post_hazard_m"])
	var gap_min := float(cfg["hazard_gap_min_m"])
	var speed_max := maxf(0.01, float(cfg["speed_max_mps"]))
	var min_gap_t := float(cfg["min_gap_time_s"])

	var last_h := sorted_hazards[sorted_hazards.size() - 1]
	var last_z := float(last_h["z_m"])
	var tail_rem := def.length_m - last_z
	if tail_rem < post_min - 0.0001:
		rep.add_issue(
			Code.POST_HAZARD,
			&"ERROR",
			tail_rem,
			post_min,
			"post_hazard_continuation_too_short:%.2f<%.2f" % [tail_rem, post_min]
		)

	for i in range(sorted_hazards.size() - 1):
		var z0 := float(sorted_hazards[i]["z_m"])
		var z1 := float(sorted_hazards[i + 1]["z_m"])
		var gap := z1 - z0
		if gap < gap_min - 0.0001:
			rep.add_issue(
				Code.HAZARD_GAP,
				&"ERROR",
				gap,
				gap_min,
				"inter_hazard_gap_too_short:%d->%d:%.2f<%.2f" % [i, i + 1, gap, gap_min]
			)
		var gap_time := gap / speed_max
		if gap_time < min_gap_t - 0.0001:
			rep.add_issue(
				Code.ACTION_INCOMPAT,
				&"ERROR",
				gap_time,
				min_gap_t,
				"inter_hazard_solvability_time_too_short:%d->%d:%.2fs<%.2fs" % [i, i + 1, gap_time, min_gap_t]
			)


func _check_scene_sockets(def: ChunkDefinition, chunk_node: Node3D, cfg: Dictionary, rep: PairReport) -> void:
	var pos_tol := float(cfg["socket_pos_tol_m"])
	var yaw_tol := float(cfg["socket_yaw_tol_deg"])

	var entry_node := chunk_node.get_node_or_null("EntrySocket") as Node3D
	if entry_node == null:
		rep.add_issue(Code.SOCKET_MISALIGNED, &"ERROR", 1.0, 0.0, "missing_EntrySocket_node")
	elif def.entry_socket != null:
		_compare_socket_transforms("EntrySocket", entry_node.transform, def.entry_socket.transform, pos_tol, yaw_tol, rep)

	var exit_node := chunk_node.get_node_or_null("ExitSocket") as Node3D
	if exit_node == null:
		rep.add_issue(Code.SOCKET_MISALIGNED, &"ERROR", 1.0, 0.0, "missing_ExitSocket_node")
	elif def.exit_socket != null:
		_compare_socket_transforms("ExitSocket", exit_node.transform, def.exit_socket.transform, pos_tol, yaw_tol, rep)


func _check_pair_socket_alignment(
	a: ChunkDefinition,
	b: ChunkDefinition,
	node_a: Node3D,
	node_b: Node3D,
	cfg: Dictionary,
	rep: PairReport
) -> void:
	var pos_tol := float(cfg["socket_pos_tol_m"])
	var yaw_tol := float(cfg["socket_yaw_tol_deg"])
	var step_tol := float(cfg["floor_step_tol_m"])

	var floor_diff := absf(a.exit_socket.floor_y - b.entry_socket.floor_y)
	if floor_diff > step_tol:
		rep.add_issue(Code.FLOOR_STEP, &"ERROR", floor_diff, step_tol, "socket_floor_y_mismatch")

	var exit_node := node_a.get_node_or_null("ExitSocket") as Node3D
	var entry_node := node_b.get_node_or_null("EntrySocket") as Node3D
	if exit_node == null or entry_node == null:
		rep.add_issue(Code.SOCKET_MISALIGNED, &"ERROR", 1.0, 0.0, "missing_pair_socket_nodes")
		return

	_compare_socket_transforms("SeamSockets", exit_node.global_transform, entry_node.global_transform, pos_tol, yaw_tol, rep)


func _compare_socket_transforms(
	label: String,
	t_a: Transform3D,
	t_b: Transform3D,
	pos_tol: float,
	yaw_tol: float,
	rep: PairReport
) -> void:
	var pos_err := t_a.origin.distance_to(t_b.origin)
	if pos_err > pos_tol:
		rep.add_issue(Code.SOCKET_MISALIGNED, &"ERROR", pos_err, pos_tol, "%s_pos_err:%.4f>%.4f" % [label, pos_err, pos_tol])

	var fwd_a := Vector3(-t_a.basis.z.x, 0.0, -t_a.basis.z.z)
	var fwd_b := Vector3(-t_b.basis.z.x, 0.0, -t_b.basis.z.z)
	if fwd_a.length_squared() > 0.0001 and fwd_b.length_squared() > 0.0001:
		var yaw_err_deg := rad_to_deg(fwd_a.normalized().angle_to(fwd_b.normalized()))
		if yaw_err_deg > yaw_tol:
			rep.add_issue(Code.SOCKET_MISALIGNED, &"ERROR", yaw_err_deg, yaw_tol, "%s_yaw_err:%.3fdeg>%.3fdeg" % [label, yaw_err_deg, yaw_tol])


func _check_scene_budgets_and_colliders(root_node: Node3D, cfg: Dictionary, rep: PairReport) -> void:
	var stats := {
		"meshes": 0,
		"tris": 0,
	}
	var min_dim_limit := float(cfg["min_collider_dim_m"])
	_walk_scene_node(root_node, stats, min_dim_limit, rep)

	var max_meshes := int(cfg["max_meshes"])
	if int(stats["meshes"]) > max_meshes:
		rep.add_issue(Code.BUDGET_MESHES, &"ERROR", float(stats["meshes"]), float(max_meshes), "mesh_count_exceeded:%d>%d" % [int(stats["meshes"]), max_meshes])

	var max_tris := int(cfg["max_tris"])
	if int(stats["tris"]) > max_tris:
		rep.add_issue(Code.BUDGET_TRIS, &"ERROR", float(stats["tris"]), float(max_tris), "tri_budget_exceeded:%d>%d" % [int(stats["tris"]), max_tris])


func _walk_scene_node(node: Node, stats: Dictionary, min_dim_limit: float, rep: PairReport) -> void:
	if node is MeshInstance3D:
		stats["meshes"] = int(stats["meshes"]) + 1
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			stats["tris"] = int(stats["tris"]) + _estimate_mesh_tris(mi.mesh)
	elif node is Light3D:
		var light := node as Light3D
		if light.shadow_enabled:
			rep.add_issue(Code.SHADOW_LIGHT, &"ERROR", 1.0, 0.0, "shadow_enabled_light:" + node.name)
	elif node is CollisionShape3D:
		var col := node as CollisionShape3D
		if col.shape is BoxShape3D:
			var box := col.shape as BoxShape3D
			var scl := col.global_transform.basis.get_scale().abs()
			var eff := Vector3(box.size.x * scl.x, box.size.y * scl.y, box.size.z * scl.z)
			var min_dim := minf(eff.x, minf(eff.y, eff.z))
			if min_dim < min_dim_limit - 0.0001:
				rep.add_issue(
					Code.COLLIDER_THIN,
					&"ERROR",
					min_dim,
					min_dim_limit,
					"thin_box_collider:%s:%.3f<%.3f" % [node.name, min_dim, min_dim_limit]
				)

	for child in node.get_children():
		_walk_scene_node(child, stats, min_dim_limit, rep)


func _estimate_mesh_tris(mesh: Mesh) -> int:
	if mesh is BoxMesh:
		var bm := mesh as BoxMesh
		var sw := bm.subdivide_width + 1
		var sh := bm.subdivide_height + 1
		var sd := bm.subdivide_depth + 1
		return 4 * (sw * sh + sw * sd + sh * sd)
	if mesh is PlaneMesh:
		var pm := mesh as PlaneMesh
		return 2 * (pm.subdivide_width + 1) * (pm.subdivide_depth + 1)
	if mesh is QuadMesh:
		var qm := mesh as QuadMesh
		return 2 * (qm.subdivide_width + 1) * (qm.subdivide_depth + 1)
	if mesh is PrismMesh:
		var pr := mesh as PrismMesh
		var sw := pr.subdivide_width + 1
		var sh := pr.subdivide_height + 1
		var sd := pr.subdivide_depth + 1
		return 2 * sw * sh + 6 * sw * sd
	if mesh is CylinderMesh:
		var cm := mesh as CylinderMesh
		var segs := cm.radial_segments
		var rings := cm.rings
		var cap_tris := (segs if cm.cap_top else 0) + (segs if cm.cap_bottom else 0)
		return segs * rings * 2 + cap_tris
	if mesh is SphereMesh:
		var sm := mesh as SphereMesh
		return sm.radial_segments * sm.rings * 2
	if mesh is CapsuleMesh:
		var cap := mesh as CapsuleMesh
		return cap.radial_segments * (cap.rings * 2 + 2)

	var total := 0
	var surf_count := mesh.get_surface_count()
	for s in range(surf_count):
		var arrays := mesh.surface_get_arrays(s)
		if arrays.size() > Mesh.ARRAY_INDEX and arrays[Mesh.ARRAY_INDEX] is PackedInt32Array and not (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			total += int((arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3)
		elif arrays.size() > Mesh.ARRAY_VERTEX and arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			total += int((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3)
	if total > 0:
		return total
	var faces := mesh.get_faces()
	return int(faces.size() / 3)


func _check_chunk_floor_grid(
	def: ChunkDefinition,
	chunk_node: Node3D,
	space: PhysicsDirectSpaceState3D,
	cfg: Dictionary,
	rep: PairReport
) -> void:
	var cols := 9
	var rows := 21
	var step_tol := float(cfg["floor_step_tol_m"])
	var half_x := maxf(0.1, def.road_half_width - 0.5)
	var entry_y := def.entry_socket.floor_y if def.entry_socket != null else 0.0
	var exit_y := def.exit_socket.floor_y if def.exit_socket != null else 0.0

	var heights: Array[float] = []
	heights.resize(rows * cols)
	var valid_mask: Array[bool] = []
	valid_mask.resize(rows * cols)

	var gap_count := 0
	var max_step := 0.0
	var base_xform := chunk_node.global_transform

	for r in range(rows):
		var tz := float(r) / float(rows - 1)
		var z_m := lerpf(0.05, maxf(0.1, def.length_m - 0.05), tz)
		var expected_y := lerpf(entry_y, exit_y, tz)
		for c in range(cols):
			var tx := float(c) / float(cols - 1)
			var x_m := lerpf(-half_x, half_x, tx)
			var from_pt := base_xform * Vector3(x_m, expected_y + 0.45, -z_m)
			var to_pt := base_xform * Vector3(x_m, expected_y - 1.0, -z_m)
			var query := PhysicsRayQueryParameters3D.create(from_pt, to_pt)
			query.collide_with_bodies = true
			query.collide_with_areas = false
			query.hit_from_inside = false
			var hit := space.intersect_ray(query)
			var idx := r * cols + c
			if hit.is_empty():
				valid_mask[idx] = false
				heights[idx] = 0.0
				gap_count += 1
			else:
				var hit_local := base_xform.affine_inverse() * (hit["position"] as Vector3)
				valid_mask[idx] = true
				heights[idx] = hit_local.y
				var err := absf(hit_local.y - expected_y)
				if err > max_step:
					max_step = err

	for r in range(rows):
		for c in range(cols):
			var idx := r * cols + c
			if not valid_mask[idx]:
				continue
			if r + 1 < rows and valid_mask[(r + 1) * cols + c]:
				var dz_step := absf(heights[(r + 1) * cols + c] - heights[idx])
				if dz_step > max_step:
					max_step = dz_step
			if c + 1 < cols and valid_mask[r * cols + (c + 1)]:
				var dx_step := absf(heights[r * cols + (c + 1)] - heights[idx])
				if dx_step > max_step:
					max_step = dx_step

	if gap_count > 0:
		rep.add_issue(Code.FLOOR_GAP, &"ERROR", float(gap_count), 0.0, "chunk_floor_grid_gaps:%d" % gap_count)
	if max_step > step_tol:
		rep.add_issue(Code.FLOOR_STEP, &"ERROR", max_step, step_tol, "chunk_floor_step_exceeded:%.4f>%.4f" % [max_step, step_tol])


func _check_seam_corridor_clearance(
	seam_xform: Transform3D,
	road_half_width: float,
	space: PhysicsDirectSpaceState3D,
	cfg: Dictionary,
	rep: PairReport
) -> void:
	var clear_w := maxf(0.2, (road_half_width - 0.5) * 2.0 - 0.05)
	var clear_len := float(cfg["seam_clear_half_len_m"]) * 2.0
	var box := BoxShape3D.new()
	box.size = Vector3(clear_w, 2.6, clear_len)

	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = seam_xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0))
	query.collide_with_bodies = true
	query.collide_with_areas = false

	var hits := space.intersect_shape(query, 8)
	if not hits.is_empty():
		var blocker_names := PackedStringArray()
		for h in hits:
			var col_obj: Variant = h.get("collider", null)
			if col_obj is Node:
				blocker_names.append((col_obj as Node).name)
		rep.add_issue(
			Code.CLEARANCE_BLOCKED,
			&"ERROR",
			float(hits.size()),
			0.0,
			"seam_corridor_blocked:%s" % ",".join(blocker_names)
		)


func _check_seam_floor_grid(
	seam_xform: Transform3D,
	road_half_width: float,
	floor_y_a: float,
	floor_y_b: float,
	space: PhysicsDirectSpaceState3D,
	cfg: Dictionary,
	rep: PairReport
) -> void:
	var cols := 9
	var rows := 21
	var step_tol := float(cfg["floor_step_tol_m"])
	var half_x := maxf(0.1, road_half_width - 0.5)
	var half_len := float(cfg["seam_clear_half_len_m"])
	var base_y := (floor_y_a + floor_y_b) * 0.5

	var heights: Array[float] = []
	heights.resize(rows * cols)
	var valid_mask: Array[bool] = []
	valid_mask.resize(rows * cols)

	var gap_count := 0
	var max_step := 0.0

	for r in range(rows):
		var tz := float(r) / float(rows - 1)
		var local_z := lerpf(half_len, -half_len, tz)
		for c in range(cols):
			var tx := float(c) / float(cols - 1)
			var local_x := lerpf(-half_x, half_x, tx)
			var from_pt := seam_xform * Vector3(local_x, base_y + 0.45, local_z)
			var to_pt := seam_xform * Vector3(local_x, base_y - 1.0, local_z)
			var query := PhysicsRayQueryParameters3D.create(from_pt, to_pt)
			query.collide_with_bodies = true
			query.collide_with_areas = false
			query.hit_from_inside = false
			var hit := space.intersect_ray(query)
			var idx := r * cols + c
			if hit.is_empty():
				valid_mask[idx] = false
				heights[idx] = 0.0
				gap_count += 1
			else:
				var hit_local := seam_xform.affine_inverse() * (hit["position"] as Vector3)
				valid_mask[idx] = true
				heights[idx] = hit_local.y
				var err := absf(hit_local.y - base_y)
				if err > max_step:
					max_step = err

	for r in range(rows):
		for c in range(cols):
			var idx := r * cols + c
			if not valid_mask[idx]:
				continue
			if r + 1 < rows and valid_mask[(r + 1) * cols + c]:
				var dz_step := absf(heights[(r + 1) * cols + c] - heights[idx])
				if dz_step > max_step:
					max_step = dz_step
			if c + 1 < cols and valid_mask[r * cols + (c + 1)]:
				var dx_step := absf(heights[r * cols + (c + 1)] - heights[idx])
				if dx_step > max_step:
					max_step = dx_step

	if gap_count > 0:
		rep.add_issue(Code.FLOOR_GAP, &"ERROR", float(gap_count), 0.0, "seam_floor_grid_gaps:%d" % gap_count)
	if max_step > step_tol:
		rep.add_issue(Code.FLOOR_STEP, &"ERROR", max_step, step_tol, "seam_floor_step_exceeded:%.4f>%.4f" % [max_step, step_tol])


func _check_chunk_visibility(
	def: ChunkDefinition,
	chunk_node: Node3D,
	sorted_hazards: Array[Dictionary],
	space: PhysicsDirectSpaceState3D,
	cfg: Dictionary,
	rep: PairReport
) -> void:
	if sorted_hazards.is_empty():
		return

	var vis_m := float(cfg["visibility_m"])
	var floor_y := def.entry_socket.floor_y if def.entry_socket != null else 0.0
	var max_x := maxf(0.1, def.road_half_width - 0.6)
	var base_xform := chunk_node.global_transform

	for i in range(sorted_hazards.size()):
		var h := sorted_hazards[i]
		var z_h := float(h["z_m"])
		var lane_x := float(h.get("lane_x", 0.0))
		var width_m := float(h.get("width_m", 1.0))
		var h_id := str(h.get("id", "h%d" % i))

		var prev_z := float(sorted_hazards[i - 1]["z_m"]) if i > 0 else 0.0
		var avail_dist := z_h - prev_z
		var look_dist := minf(vis_m, avail_dist)
		var z_start := z_h - look_dist
		if i > 0:
			z_start = minf(z_h - 0.2, z_start + 1.0)
		var z_stop := z_h - 1.25
		if z_stop <= z_start + 0.25:
			continue

		var spread := clampf(width_m * 0.25, 0.2, 0.6)
		var xs := [
			clampf(lane_x - spread, -max_x, max_x),
			clampf(lane_x, -max_x, max_x),
			clampf(lane_x + spread, -max_x, max_x),
		]

		for rx in xs:
			var from_pt := base_xform * Vector3(rx, floor_y + 1.6, -z_start)
			var to_pt := base_xform * Vector3(rx, floor_y + 1.6, -z_stop)
			var query := PhysicsRayQueryParameters3D.create(from_pt, to_pt)
			query.collide_with_bodies = true
			query.collide_with_areas = false
			query.hit_from_inside = false
			var hit := space.intersect_ray(query)
			if not hit.is_empty():
				var hit_local := base_xform.affine_inverse() * (hit["position"] as Vector3)
				var hit_z_m := -hit_local.z
				var col_name := (hit["collider"] as Node).name if hit.get("collider", null) is Node else "unknown"
				if not _is_same_hazard_collider(col_name, h_id, hit_z_m, z_h):
					rep.add_issue(
						Code.VISIBILITY,
						&"ERROR",
						z_h - hit_z_m,
						look_dist,
						"hazard_sightline_blocked:%s_by_%s_at_z=%.2f" % [h_id, col_name, hit_z_m]
					)
					break


func _check_pair_cross_seam_visibility(
	a: ChunkDefinition,
	b: ChunkDefinition,
	seam_xform: Transform3D,
	hazards_a: Array[Dictionary],
	hazards_b: Array[Dictionary],
	space: PhysicsDirectSpaceState3D,
	cfg: Dictionary,
	rep: PairReport
) -> void:
	if hazards_b.is_empty():
		return

	var vis_m := float(cfg["visibility_m"])
	var first_b := hazards_b[0]
	var z_b := float(first_b["z_m"])
	if z_b >= vis_m:
		return

	var look_into_a := minf(vis_m - z_b, a.length_m - 0.25)
	if not hazards_a.is_empty():
		var last_z_a := float(hazards_a[hazards_a.size() - 1]["z_m"])
		var clear_after_a := maxf(0.0, (a.length_m - last_z_a) - 1.25)
		look_into_a = minf(look_into_a, clear_after_a)
	if look_into_a <= 0.25:
		return

	var floor_y := b.entry_socket.floor_y if b.entry_socket != null else 0.0
	var max_x := maxf(0.1, minf(a.road_half_width, b.road_half_width) - 0.6)
	var lane_x := float(first_b.get("lane_x", 0.0))
	var width_m := float(first_b.get("width_m", 1.0))
	var h_id := str(first_b.get("id", "b_h0"))
	var spread := clampf(width_m * 0.25, 0.2, 0.6)
	var xs := [
		clampf(lane_x - spread, -max_x, max_x),
		clampf(lane_x, -max_x, max_x),
		clampf(lane_x + spread, -max_x, max_x),
	]

	var stop_z := maxf(0.0, z_b - 1.25)
	for rx in xs:
		var from_pt := seam_xform * Vector3(rx, floor_y + 1.6, look_into_a)
		var to_pt := seam_xform * Vector3(rx, floor_y + 1.6, -stop_z)
		var query := PhysicsRayQueryParameters3D.create(from_pt, to_pt)
		query.collide_with_bodies = true
		query.collide_with_areas = false
		query.hit_from_inside = false
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			var hit_local := seam_xform.affine_inverse() * (hit["position"] as Vector3)
			var dist_before_h := z_b - (-hit_local.z)
			var col_name := (hit["collider"] as Node).name if hit.get("collider", null) is Node else "unknown"
			if not _is_same_hazard_collider(col_name, h_id, -hit_local.z, z_b):
				rep.add_issue(
					Code.VISIBILITY,
					&"ERROR",
					dist_before_h,
					vis_m,
					"cross_seam_sightline_blocked:%s_by_%s" % [h_id, col_name]
				)
				break


func _is_same_hazard_collider(col_name: String, hazard_id: String, hit_z_m: float, hazard_z_m: float) -> bool:
	if not hazard_id.is_empty() and col_name.to_lower().contains(hazard_id.to_lower()):
		return true
	return absf(hit_z_m - hazard_z_m) <= 1.25


func _extract_sorted_hazards(raw_list: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for h in raw_list:
		if h.has("z_m"):
			var zv: Variant = h["z_m"]
			if zv is float or zv is int:
				result.append(h)
	result.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["z_m"]) < float(y["z_m"]))
	return result


func _get_tuning(host: Node3D) -> Node:
	if host == null or not host.is_inside_tree():
		return null
	return host.get_node_or_null("/root/Tuning")
```
