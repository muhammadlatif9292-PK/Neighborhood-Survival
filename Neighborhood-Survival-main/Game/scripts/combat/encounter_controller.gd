class_name EncounterController
extends Node

const MARKER_NAMES: Array[String] = ["SpawnPoint_01", "SpawnPoint_02", "SpawnPoint_03"]
const DEFAULT_MAX_SPAWN: int = 3

signal encounter_started(spawned_count: int)
signal target_defeated(entity_id: StringName, remaining: int)
signal ended(outcome: StringName)

var _spawn_factory: Callable = Callable()
var _filter: SafetyTargetFilter = null
var _pool: AttackTokenPool = null
var _gate: Object = null
var _transition: Object = null

var _running: bool = false
var _ended_once: bool = false
var _outcome: StringName = &""

var _spawned_nodes: Array[Node3D] = []
var _alive_targets: Array[CombatTarget] = []
var _died_connections: Array[Dictionary] = []


func configure(spawn_factory: Callable, filter: SafetyTargetFilter, pool: AttackTokenPool) -> void:
	_spawn_factory = spawn_factory
	_filter = filter
	_pool = pool


func attach(gate: Variant, transition: Variant) -> void:
	if gate != null and typeof(gate) == TYPE_OBJECT and is_instance_valid(gate):
		_gate = gate as Object
	else:
		_gate = null

	if transition != null and typeof(transition) == TYPE_OBJECT and is_instance_valid(transition):
		_transition = transition as Object
	else:
		_transition = null


func begin(arena_root: Node3D) -> bool:
	if _running:
		return false
	if arena_root == null or not is_instance_valid(arena_root):
		return false
	if not _spawn_factory.is_valid() or _filter == null or _pool == null:
		return false

	var markers: Array[Marker3D] = []
	for m_name in MARKER_NAMES:
		var marker: Marker3D = arena_root.get_node_or_null(m_name) as Marker3D
		if marker == null:
			return false
		markers.append(marker)

	var raw_max_spawn: int = _get_tuning_int("combat_foundation.encounter.max_spawn", DEFAULT_MAX_SPAWN)
	var spawn_count: int = clampi(raw_max_spawn, 1, MARKER_NAMES.size())

	_disconnect_died_listeners()
	_spawned_nodes.clear()
	_alive_targets.clear()

	for index in range(spawn_count):
		var marker: Marker3D = markers[index]
		var spawned_var: Variant = _spawn_factory.call(index, marker)
		if spawned_var == null or typeof(spawned_var) != TYPE_OBJECT or not is_instance_valid(spawned_var):
			continue
		if not (spawned_var is Node3D):
			continue

		var spawned: Node3D = spawned_var as Node3D
		if spawned.get_parent() == null:
			arena_root.add_child(spawned)
		if arena_root.is_inside_tree() and marker.is_inside_tree():
			spawned.global_transform = marker.global_transform
		else:
			spawned.transform = marker.transform

		_spawned_nodes.append(spawned)

		var is_prot: bool = _filter.is_protected(spawned) or _filter.classify(spawned) != int(SafetyTypes.Faction.HOSTILE)
		if not is_prot:
			var ct: CombatTarget = spawned.get_node_or_null("CombatTarget") as CombatTarget
			if ct != null and ct.is_alive():
				_alive_targets.append(ct)
				var cb: Callable = Callable(self, "_on_hostile_died").bind(ct)
				ct.died.connect(cb)
				_died_connections.append({
					"ct": ct,
					"cb": cb,
				})

	_running = true
	_ended_once = false
	_outcome = &""
	encounter_started.emit(_spawned_nodes.size())
	return true


func request_attack_token(attacker: Variant) -> bool:
	if not _running or _ended_once or _filter == null or _pool == null:
		return false
	if attacker == null or typeof(attacker) != TYPE_OBJECT or not is_instance_valid(attacker):
		return false
	if _filter.is_protected(attacker) or _filter.classify(attacker) != int(SafetyTypes.Faction.HOSTILE):
		return false
	return _pool.request_token(attacker)


func release_attack_token(attacker: Variant) -> void:
	if _pool != null:
		_pool.release_token(attacker)


func request_retreat() -> bool:
	return _end_encounter(&"RETREAT")


func abort(reason: StringName = &"ABORT") -> bool:
	return _end_encounter(reason)


func is_running() -> bool:
	return _running


func get_hostile_remaining() -> int:
	return _alive_targets.size()


func get_outcome() -> StringName:
	return _outcome


func _on_hostile_died(eid: StringName, ct: CombatTarget) -> void:
	if not _running or _ended_once:
		return
	if not _alive_targets.has(ct):
		return
	_alive_targets.erase(ct)
	target_defeated.emit(eid, _alive_targets.size())
	if _alive_targets.is_empty():
		_end_encounter(&"WON")


func _end_encounter(outcome: StringName) -> bool:
	if not _running or _ended_once:
		return false

	_ended_once = true
	_running = false
	_outcome = outcome

	_disconnect_died_listeners()
	_free_spawned_nodes()
	_alive_targets.clear()

	if _pool != null:
		_pool.clear()

	ended.emit(outcome)

	var has_transition: bool = _transition != null and is_instance_valid(_transition)
	var has_gate: bool = _gate != null and is_instance_valid(_gate)

	if has_transition:
		var did_ret: bool = bool(_transition.call("return_to_run", outcome))
		if (not did_ret) and has_gate and _transition.get("_fight_gate") != _gate:
			_gate.call("notify_returned", outcome)
	elif has_gate:
		_gate.call("notify_returned", outcome)

	return true


func _disconnect_died_listeners() -> void:
	for conn in _died_connections:
		var raw_ct: Variant = conn["ct"]
		var cb: Callable = conn["cb"] as Callable
		if raw_ct != null and typeof(raw_ct) == TYPE_OBJECT and is_instance_valid(raw_ct):
			var ct: CombatTarget = raw_ct as CombatTarget
			if ct.died.is_connected(cb):
				ct.died.disconnect(cb)
	_died_connections.clear()


func _free_spawned_nodes() -> void:
	for node in _spawned_nodes:
		if node != null and is_instance_valid(node):
			var parent_node: Node = node.get_parent()
			if parent_node != null:
				parent_node.remove_child(node)
			node.queue_free()
	_spawned_nodes.clear()


func _exit_tree() -> void:
	_disconnect_died_listeners()
	_alive_targets.clear()
	_spawned_nodes.clear()
	_gate = null
	_transition = null
	_running = false


func _get_tuning() -> Node:
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree:
		var tree: SceneTree = loop as SceneTree
		if tree.root != null:
			return tree.root.get_node_or_null("Tuning")
	return null


func _get_tuning_int(key: String, fallback: int) -> int:
	var tuning: Node = _get_tuning()
	if tuning != null and tuning.has_method("get_int"):
		return int(tuning.call("get_int", key, fallback))
	return fallback
