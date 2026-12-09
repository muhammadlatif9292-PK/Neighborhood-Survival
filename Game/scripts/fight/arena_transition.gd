class_name ArenaTransition
extends RefCounted

signal entered_arena(arena_id: StringName)
signal returned_to_run(outcome: StringName)

const DEFAULT_ARENA_SCENE_PATH := "res://scenes/fight_test_arena.tscn"
const DEFAULT_ARENA_ID := &"fight_test_arena"

var _world_parent: Node = null
var _player: Player = null
var _chunk_manager: ChunkManager = null
var _router: GameplayRouter = null
var _fight_gate: FightGate = null
var _arena_scene_path: String = DEFAULT_ARENA_SCENE_PATH

var _in_arena: bool = false
var _active_arena: Node3D = null
var _saved_chunk_snapshot: Dictionary = {}
var _saved_mode: int = Player.GameplayMode.EXPLORATION
var _saved_constraint: MovementConstraint = null
var _saved_player_pos: Vector3 = Vector3.ZERO
var _saved_player_yaw: float = 0.0


func bind(
	p_world_parent: Node,
	p_player: Player,
	p_chunk_manager: ChunkManager = null,
	p_router: GameplayRouter = null,
	p_fight_gate: FightGate = null,
	p_arena_scene_path: String = DEFAULT_ARENA_SCENE_PATH
) -> void:
	_world_parent = p_world_parent
	_player = p_player
	_chunk_manager = p_chunk_manager
	_router = p_router
	_fight_gate = p_fight_gate
	_arena_scene_path = p_arena_scene_path if not p_arena_scene_path.strip_edges().is_empty() else DEFAULT_ARENA_SCENE_PATH


func is_in_arena() -> bool:
	return _in_arena


func get_active_arena() -> Node3D:
	return _active_arena


func get_last_snapshot() -> Dictionary:
	return _saved_chunk_snapshot.duplicate(true)


func enter(snapshot_override: Dictionary = {}) -> bool:
	if _in_arena or _world_parent == null or _player == null:
		return false
	if not ResourceLoader.exists(_arena_scene_path):
		return false

	var res: Resource = ResourceLoader.load(_arena_scene_path)
	var packed: PackedScene = res as PackedScene
	if packed == null:
		return false

	var inst_raw: Node = packed.instantiate()
	var arena_node: Node3D = inst_raw as Node3D
	if arena_node == null:
		if inst_raw != null:
			inst_raw.free()
		return false

	# Snapshot ChunkManager BEFORE pausing so saved "paused" flag stays false
	if snapshot_override.has("chunk_snapshot") and snapshot_override["chunk_snapshot"] is Dictionary:
		var raw_snap: Dictionary = snapshot_override["chunk_snapshot"] as Dictionary
		_saved_chunk_snapshot = raw_snap.duplicate(true)
	elif _chunk_manager != null:
		_saved_chunk_snapshot = _chunk_manager.snapshot()
	else:
		_saved_chunk_snapshot = {}

	if _chunk_manager != null:
		_chunk_manager.pause()

	_saved_mode = _player.get_gameplay_mode()
	_saved_constraint = _player.get_movement_constraint()
	_saved_player_pos = _player.global_position if _player.is_inside_tree() else _player.position
	_saved_player_yaw = float(_player.call("get_yaw")) if _player.has_method("get_yaw") else _player.rotation.y

	_active_arena = arena_node
	_world_parent.add_child(_active_arena)

	if _router != null:
		_router.set_mode(Player.GameplayMode.COMBAT)
	else:
		_player.set_gameplay_mode(Player.GameplayMode.COMBAT)
	_player.clear_movement_constraint()

	var spawn_pos: Vector3 = _active_arena.global_position if _active_arena.is_inside_tree() else _active_arena.position
	var spawn_yaw: float = 0.0
	var spawn_marker: Marker3D = _active_arena.get_node_or_null("PlayerSpawn") as Marker3D
	if spawn_marker != null:
		spawn_pos = spawn_marker.global_position if spawn_marker.is_inside_tree() else (_active_arena.transform * spawn_marker.position)
		spawn_yaw = spawn_marker.global_rotation.y if spawn_marker.is_inside_tree() else spawn_marker.rotation.y

	_player.teleport(spawn_pos, spawn_yaw)

	_in_arena = true
	entered_arena.emit(DEFAULT_ARENA_ID)
	return true


func return_to_run(outcome: StringName = &"ABORT", now_s: float = -1.0) -> bool:
	if not _in_arena:
		return false

	if _active_arena != null and is_instance_valid(_active_arena):
		var parent_node: Node = _active_arena.get_parent()
		if parent_node != null:
			parent_node.remove_child(_active_arena)
		_active_arena.queue_free()
	_active_arena = null

	if _chunk_manager != null:
		if not _saved_chunk_snapshot.is_empty():
			_chunk_manager.restore(_saved_chunk_snapshot)
		_chunk_manager.resume()

	if _player != null:
		if _router != null:
			_router.set_mode(_saved_mode)
		else:
			_player.set_gameplay_mode(_saved_mode)
		_player.teleport(_saved_player_pos, _saved_player_yaw)
		_player.set_movement_constraint(_saved_constraint)

	if _fight_gate != null:
		_fight_gate.notify_returned(outcome, now_s)

	_in_arena = false
	returned_to_run.emit(outcome)
	return true
