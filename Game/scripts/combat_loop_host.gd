class_name CombatLoopHost
extends Node

var _gate: Variant = null
var _transition: Variant = null
var _encounter: Variant = null
var _filter: SafetyTargetFilter = null
var _pool: AttackTokenPool = null

var _player: Node3D = null
var _camera_rig: Node3D = null
var _arena_world: Node3D = null
var _router: CombatRouter = null
var _debug_panel: CombatDebugPanel = null
var _return_marker: Marker3D = null
var _initialized: bool = false


func _ready() -> void:
	_setup_host()


func _exit_tree() -> void:
	if _router != null and is_instance_valid(_router):
		_router.unbind()


func _maybe_add_child(obj: Variant, node_name: String) -> void:
	if typeof(obj) == TYPE_OBJECT and is_instance_valid(obj) and obj is Node:
		var n: Node = obj as Node
		n.name = node_name
		add_child(n)


func _setup_host() -> void:
	if _initialized:
		return
	_initialized = true

	var scene_root: Node = get_parent()
	if scene_root == null:
		return

	_player = scene_root.get_node_or_null("Player") as Node3D
	_camera_rig = scene_root.get_node_or_null("CameraRig") as Node3D
	_arena_world = scene_root.get_node_or_null("ArenaWorld") as Node3D
	_router = scene_root.get_node_or_null("CombatRouter") as CombatRouter
	_debug_panel = scene_root.get_node_or_null("DebugLayer/CombatDebugPanel") as CombatDebugPanel
	_return_marker = scene_root.get_node_or_null("ReturnMarker") as Marker3D

	var player_spawn: Marker3D = scene_root.get_node_or_null("PlayerSpawn") as Marker3D
	if _player != null and player_spawn != null:
		if _player.has_method("teleport"):
			_player.call("teleport", player_spawn.global_position, player_spawn.rotation.y)
		else:
			_player.global_position = player_spawn.global_position

	_wire_camera_to_player()

	_filter = SafetyTargetFilter.new()
	_maybe_add_child(_filter, "SafetyTargetFilter")
	_filter.setup(get_tree())

	var max_active: int = CombatTuning.i_global("combat_foundation.max_active_attackers", 2)
	var ttl_s: float = CombatTuning.f_global("combat_foundation.token_ttl_s", 6.0)
	_pool = AttackTokenPool.new()
	_maybe_add_child(_pool, "AttackTokenPool")
	_pool.setup(max_active, ttl_s)

	_gate = FightGate.new()
	_maybe_add_child(_gate, "FightGate")

	_transition = ArenaTransition.new()
	_maybe_add_child(_transition, "ArenaTransition")
	if _transition.has_method("bind"):
		_transition.call("bind", _arena_world, _player, null, null, _gate)

	_encounter = EncounterController.new()
	_maybe_add_child(_encounter, "EncounterController")

	if _router != null:
		_router.set_arena_parent_ok(_arena_world != null)
		_router.set_snapshot_provider(Callable(self, "_build_return_snapshot"))
		_router.bind({
			"player": _player,
			"camera_rig": _camera_rig,
			"gate": _gate,
			"transition": _transition,
			"encounter": _encounter,
			"filter": _filter,
			"pool": _pool,
		})
		if _debug_panel != null:
			_router.bind_debug_ui(_debug_panel)


func _wire_camera_to_player() -> void:
	if _camera_rig == null or _player == null:
		return
	if _camera_rig.has_method("set_target"):
		_camera_rig.call("set_target", _player)
	elif _camera_rig.has_method("bind"):
		_camera_rig.call("bind", _player)
	elif _camera_rig.has_method("setup"):
		_camera_rig.call("setup", _player)


func _build_return_snapshot() -> Dictionary:
	var pos: Vector3 = Vector3.ZERO
	var yaw: float = 0.0
	if _return_marker != null and is_instance_valid(_return_marker):
		pos = _return_marker.global_position
		yaw = _return_marker.rotation.y
	elif _player != null and is_instance_valid(_player):
		pos = _player.global_position
		yaw = _player.rotation.y
	return {
		"position": pos,
		"yaw": yaw,
	}


func get_router() -> CombatRouter:
	return _router


func get_debug_panel() -> CombatDebugPanel:
	return _debug_panel


func get_player() -> Node3D:
	return _player


func get_camera_rig() -> Node3D:
	return _camera_rig


func get_arena_world() -> Node3D:
	return _arena_world


func get_fight_gate() -> Variant:
	return _gate


func get_arena_transition() -> Variant:
	return _transition


func get_encounter_controller() -> Variant:
	return _encounter


func get_safety_filter() -> SafetyTargetFilter:
	return _filter


func get_token_pool() -> AttackTokenPool:
	return _pool
