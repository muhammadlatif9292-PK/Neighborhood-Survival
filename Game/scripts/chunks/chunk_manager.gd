class_name ChunkManager
extends Node3D

signal chunk_activated(chunk_id: StringName, index: int, origin: Transform3D)
signal chunk_recycled(chunk_id: StringName, index: int)
signal current_chunk_changed(chunk_id: StringName, index: int)
signal seam_crossed(from_index: int, to_index: int)
signal run_stopped

var _director: RunDirector = null
var _pairs: ChunkPairValidator.PairMatrix = null
var _lib: ChunkLibrary = null
var _setup_ok: bool = false

var _run_active: bool = false
var _paused: bool = false
var _run_origin: Transform3D = Transform3D.IDENTITY
var _current_index: int = -1
var _distance_m: float = 0.0
var _follow_target: Node3D = null

var _planned_defs: Dictionary = {}
var _chunk_origins: Dictionary = {}
var _chunk_start_dists: Dictionary = {}
var _active_nodes: Dictionary = {}
var _threaded_requested_indices: Dictionary = {}

var _instantiated: int = 0
var _recycled: int = 0
var _sync_loads: int = 0
var _threaded_requests: int = 0
var _threaded_hits: int = 0


func setup(director: RunDirector, pairs: ChunkPairValidator.PairMatrix, lib: ChunkLibrary) -> bool:
	_setup_ok = false
	if director == null or pairs == null or lib == null:
		return false
	if pairs.library_hash.strip_edges().is_empty():
		return false

	var expected_hash := ChunkPairValidator.compute_library_hash(lib, _get_tuning())
	if pairs.library_hash != expected_hash:
		return false

	_director = director
	_pairs = pairs
	_lib = lib
	_setup_ok = true
	return true


func start_run(origin: Transform3D = Transform3D.IDENTITY) -> void:
	if not _setup_ok or _director == null or _lib == null:
		return

	_clear_active_nodes()
	_planned_defs.clear()
	_chunk_origins.clear()
	_chunk_start_dists.clear()
	_threaded_requested_indices.clear()

	_instantiated = 0
	_recycled = 0
	_sync_loads = 0
	_threaded_requests = 0
	_threaded_hits = 0

	_run_origin = origin
	_distance_m = 0.0
	_paused = false
	_run_active = true
	_current_index = 0

	_ensure_planned_up_to(3)

	for i in range(3):
		_activate_chunk(i, true)

	_request_threaded_preload(3)

	if _planned_defs.has(0):
		var def0 := _planned_defs[0] as ChunkDefinition
		current_chunk_changed.emit(def0.chunk_id, 0)


func update_progress(distance_m: float) -> void:
	if not _run_active or _paused or _current_index < 0:
		return

	_distance_m = maxf(_distance_m, distance_m)

	while _run_active and _current_index >= 0:
		if not _planned_defs.has(_current_index):
			break
		var cur_def := _planned_defs[_current_index] as ChunkDefinition
		if cur_def == null or cur_def.length_m <= 0.0:
			break
		var cur_start := float(_chunk_start_dists.get(_current_index, 0.0))
		if _distance_m < cur_start + cur_def.length_m:
			break

		var from_idx := _current_index
		var next_idx := from_idx + 1
		_current_index = next_idx

		_ensure_planned_up_to(next_idx + 3)

		var recycle_idx := next_idx - 2
		if recycle_idx >= 0:
			_recycle_chunk(recycle_idx)

		var activate_idx := next_idx + 2
		_activate_chunk(activate_idx, false)

		var preload_idx := next_idx + 3
		_request_threaded_preload(preload_idx)

		seam_crossed.emit(from_idx, next_idx)
		current_chunk_changed.emit(get_chunk_id(next_idx), next_idx)


func set_follow_target(node: Node3D) -> void:
	_follow_target = node


func _physics_process(_delta: float) -> void:
	if not _run_active or _paused or _follow_target == null or not is_instance_valid(_follow_target):
		return

	var target_pos := _follow_target.global_position if _follow_target.is_inside_tree() else _follow_target.position
	var world_origin := (global_transform * _run_origin) if is_inside_tree() else _run_origin
	var fwd := (-world_origin.basis.z).normalized()
	if fwd.length_squared() < 0.0001:
		fwd = Vector3.FORWARD
	var projected := (target_pos - world_origin.origin).dot(fwd)
	update_progress(maxf(0.0, projected))


func stop_run() -> void:
	_clear_active_nodes()
	_planned_defs.clear()
	_chunk_origins.clear()
	_chunk_start_dists.clear()
	_threaded_requested_indices.clear()
	_run_active = false
	_paused = false
	_current_index = -1
	_distance_m = 0.0
	run_stopped.emit()


func pause() -> void:
	_paused = true


func resume() -> void:
	_paused = false


func is_paused() -> bool:
	return _paused


func snapshot() -> Dictionary:
	var max_planned := -1
	for k in _planned_defs.keys():
		var idx := int(k)
		if idx > max_planned:
			max_planned = idx

	var planned_ids: Array[String] = []
	for i in range(max_planned + 1):
		if _planned_defs.has(i):
			var def := _planned_defs[i] as ChunkDefinition
			planned_ids.append(String(def.chunk_id))
		else:
			planned_ids.append("")

	return {
		"run_active": _run_active,
		"paused": _paused,
		"run_origin": _run_origin,
		"current_index": _current_index,
		"distance_m": _distance_m,
		"planned_ids": planned_ids,
		"active_indices": get_active_indices(),
		"director": _director.snapshot() if _director != null else {},
		"stats": {
			"instantiated": _instantiated,
			"recycled": _recycled,
			"sync_loads": _sync_loads,
			"threaded_requests": _threaded_requests,
			"threaded_hits": _threaded_hits,
		},
	}


func restore(s: Dictionary) -> void:
	if s.is_empty() or _lib == null:
		return

	_clear_active_nodes()
	_planned_defs.clear()
	_chunk_origins.clear()
	_chunk_start_dists.clear()
	_threaded_requested_indices.clear()

	if _director != null and s.has("director") and s["director"] is Dictionary:
		_director.restore(s["director"] as Dictionary)

	_run_active = bool(s.get("run_active", false))
	_paused = bool(s.get("paused", false))
	var saved_origin: Variant = s.get("run_origin", Transform3D.IDENTITY)
	_run_origin = saved_origin as Transform3D if saved_origin is Transform3D else Transform3D.IDENTITY
	_current_index = int(s.get("current_index", -1))
	_distance_m = float(s.get("distance_m", 0.0))

	var raw_ids: Variant = s.get("planned_ids", [])
	if raw_ids is Array:
		var ids_arr := raw_ids as Array
		for i in range(ids_arr.size()):
			var cid := StringName(str(ids_arr[i]))
			if String(cid).is_empty():
				continue
			var def := _lib.get_chunk(cid)
			if def == null:
				continue
			_store_planned_chunk(i, def)

	var raw_active: Variant = s.get("active_indices", [])
	if raw_active is Array:
		for idx_var in (raw_active as Array):
			var idx := int(idx_var)
			if _planned_defs.has(idx):
				_instantiate_node_silent(idx)

	if s.has("stats") and s["stats"] is Dictionary:
		var st := s["stats"] as Dictionary
		_instantiated = int(st.get("instantiated", _active_nodes.size()))
		_recycled = int(st.get("recycled", 0))
		_sync_loads = int(st.get("sync_loads", 0))
		_threaded_requests = int(st.get("threaded_requests", 0))
		_threaded_hits = int(st.get("threaded_hits", 0))

	if _run_active and _current_index >= 0:
		var preload_idx := _current_index + 3
		if _planned_defs.has(preload_idx):
			var pre_def := _planned_defs[preload_idx] as ChunkDefinition
			if pre_def != null and not pre_def.scene_path.is_empty():
				var err := ResourceLoader.load_threaded_request(pre_def.scene_path, "PackedScene")
				if err == OK:
					_threaded_requested_indices[preload_idx] = pre_def.scene_path


func get_active_indices() -> Array[int]:
	var result: Array[int] = []
	for k in _active_nodes.keys():
		result.append(int(k))
	result.sort()
	return result


func get_chunk_origin(i: int) -> Transform3D:
	if _chunk_origins.has(i):
		return _chunk_origins[i] as Transform3D
	return Transform3D.IDENTITY


func get_chunk_id(i: int) -> StringName:
	if _planned_defs.has(i):
		var def := _planned_defs[i] as ChunkDefinition
		if def != null:
			return def.chunk_id
	return &""


func get_current_index() -> int:
	return _current_index


func get_chunk_start_distance(i: int) -> float:
	if _chunk_start_dists.has(i):
		return float(_chunk_start_dists[i])
	return 0.0


func get_stats() -> Dictionary:
	return {
		"active_roots": _active_nodes.size(),
		"instantiated": _instantiated,
		"recycled": _recycled,
		"sync_loads": _sync_loads,
		"threaded_requests": _threaded_requests,
		"threaded_hits": _threaded_hits,
	}


func _ensure_planned_up_to(target_index: int) -> void:
	if _director == null:
		return
	var next_idx := 0
	while _planned_defs.has(next_idx):
		next_idx += 1

	while next_idx <= target_index:
		var start_dist := 0.0
		if next_idx > 0 and _planned_defs.has(next_idx - 1):
			var prev_def := _planned_defs[next_idx - 1] as ChunkDefinition
			start_dist = float(_chunk_start_dists[next_idx - 1]) + prev_def.length_m
		var def := _director.next_chunk(start_dist)
		if def == null:
			break
		_store_planned_chunk(next_idx, def)
		next_idx += 1


func _store_planned_chunk(idx: int, def: ChunkDefinition) -> void:
	_planned_defs[idx] = def
	if idx == 0:
		_chunk_start_dists[0] = 0.0
		_chunk_origins[0] = _run_origin
	else:
		var prev_def := _planned_defs.get(idx - 1, null) as ChunkDefinition
		var prev_origin := _chunk_origins.get(idx - 1, _run_origin) as Transform3D
		var prev_start := float(_chunk_start_dists.get(idx - 1, 0.0))
		if prev_def != null:
			_chunk_start_dists[idx] = prev_start + prev_def.length_m
			var exit_t := prev_def.exit_socket.transform if prev_def.exit_socket != null else Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -prev_def.length_m))
			var entry_t := def.entry_socket.transform if def.entry_socket != null else Transform3D.IDENTITY
			_chunk_origins[idx] = prev_origin * exit_t * entry_t.affine_inverse()
		else:
			_chunk_start_dists[idx] = prev_start
			_chunk_origins[idx] = prev_origin


func _request_threaded_preload(idx: int) -> void:
	if not _planned_defs.has(idx) or _threaded_requested_indices.has(idx):
		return
	var def := _planned_defs[idx] as ChunkDefinition
	if def == null or def.scene_path.strip_edges().is_empty():
		return
	var err := ResourceLoader.load_threaded_request(def.scene_path, "PackedScene")
	if err == OK:
		_threaded_requested_indices[idx] = def.scene_path
		_threaded_requests += 1


func _activate_chunk(idx: int, force_sync: bool) -> void:
	if _active_nodes.has(idx) or not _planned_defs.has(idx):
		return
	var def := _planned_defs[idx] as ChunkDefinition
	if def == null:
		return

	var packed := _load_packed_scene(idx, def.scene_path, force_sync)
	if packed == null:
		return

	var inst := packed.instantiate()
	if not (inst is Node3D):
		if inst != null:
			inst.free()
		return

	var chunk_node := inst as Node3D
	chunk_node.name = "Chunk_%04d_%s" % [idx, String(def.chunk_id)]
	var origin := _chunk_origins.get(idx, Transform3D.IDENTITY) as Transform3D
	chunk_node.transform = origin
	add_child(chunk_node)

	_active_nodes[idx] = chunk_node
	_instantiated += 1
	chunk_activated.emit(def.chunk_id, idx, origin)


func _instantiate_node_silent(idx: int) -> void:
	if _active_nodes.has(idx) or not _planned_defs.has(idx):
		return
	var def := _planned_defs[idx] as ChunkDefinition
	if def == null:
		return
	var packed := def.get_scene()
	if packed == null:
		return
	var inst := packed.instantiate()
	if not (inst is Node3D):
		if inst != null:
			inst.free()
		return
	var chunk_node := inst as Node3D
	chunk_node.name = "Chunk_%04d_%s" % [idx, String(def.chunk_id)]
	chunk_node.transform = _chunk_origins.get(idx, Transform3D.IDENTITY) as Transform3D
	add_child(chunk_node)
	_active_nodes[idx] = chunk_node


func _load_packed_scene(idx: int, path: String, force_sync: bool) -> PackedScene:
	if path.strip_edges().is_empty():
		return null

	if not force_sync and _threaded_requested_indices.has(idx):
		var req_path := str(_threaded_requested_indices[idx])
		_threaded_requested_indices.erase(idx)
		var status := ResourceLoader.load_threaded_get_status(req_path)
		if status == ResourceLoader.THREAD_LOAD_LOADED or status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			var res := ResourceLoader.load_threaded_get(req_path)
			if res is PackedScene:
				_threaded_hits += 1
				return res as PackedScene

	var sync_res := ResourceLoader.load(path)
	if sync_res is PackedScene:
		_sync_loads += 1
		return sync_res as PackedScene
	return null


func _recycle_chunk(idx: int) -> void:
	if not _active_nodes.has(idx):
		return
	var node := _active_nodes[idx] as Node3D
	_active_nodes.erase(idx)
	_threaded_requested_indices.erase(idx)
	if node != null and is_instance_valid(node):
		if node.get_parent() == self:
			remove_child(node)
		node.queue_free()
	_recycled += 1
	chunk_recycled.emit(get_chunk_id(idx), idx)


func _clear_active_nodes() -> void:
	var indices := get_active_indices()
	for idx in indices:
		var node := _active_nodes[idx] as Node3D
		if node != null and is_instance_valid(node):
			if node.get_parent() == self:
				remove_child(node)
			node.queue_free()
	_active_nodes.clear()


func _get_tuning() -> Node:
	if is_inside_tree():
		return get_node_or_null("/root/Tuning")
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		return (loop as SceneTree).root.get_node_or_null("Tuning")
	return null
