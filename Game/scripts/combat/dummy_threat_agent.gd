class_name DummyThreatAgent
extends Node

enum State {
	IDLE,
	PURSUE,
	REQUEST_TOKEN,
	TELEGRAPH,
	STRIKE,
	STAGGER,
	DEFEAT,
}

signal state_changed(old_state: int, new_state: int)
signal strike_executed(agent_id: StringName, stagger_s: float, impulse: Vector3)
signal strike_whiffed(agent_id: StringName)
signal defeated(agent_id: StringName)
signal transition_rejected(from_state: int, to_state: int, reason: StringName)

const EPSILON: float = 0.0001

const VALID_TRANSITIONS: Dictionary = {
	State.IDLE: [State.PURSUE],
	State.PURSUE: [State.REQUEST_TOKEN, State.STAGGER, State.DEFEAT, State.IDLE],
	State.REQUEST_TOKEN: [State.TELEGRAPH, State.PURSUE, State.STAGGER, State.DEFEAT, State.IDLE],
	State.TELEGRAPH: [State.STRIKE, State.PURSUE, State.STAGGER, State.DEFEAT, State.IDLE],
	State.STRIKE: [State.PURSUE, State.STAGGER, State.DEFEAT, State.IDLE],
	State.STAGGER: [State.PURSUE, State.DEFEAT, State.IDLE],
	State.DEFEAT: [],
}

const STATE_TINTS: Dictionary = {
	State.IDLE: Color(0.55, 0.25, 0.25, 1.0),
	State.PURSUE: Color(0.85, 0.20, 0.20, 1.0),
	State.REQUEST_TOKEN: Color(0.90, 0.45, 0.15, 1.0),
	State.TELEGRAPH: Color(1.00, 0.85, 0.10, 1.0),
	State.STRIKE: Color(1.00, 0.35, 0.05, 1.0),
	State.STAGGER: Color(0.30, 0.65, 1.00, 1.0),
	State.DEFEAT: Color(0.25, 0.25, 0.25, 1.0),
}

var _state: int = State.IDLE
var _state_ticks: int = 0
var _state_elapsed_s: float = 0.0
var _retry_elapsed_s: float = 0.0
var _token_requested_once: bool = false
var _stagger_remaining_s: float = 0.0
var _pending_stagger_s: float = 0.0
var _strikes_executed: int = 0
var _active: bool = false
var _defeated_emitted: bool = false
var _agent_id: StringName = &"dummy_agent"

var _owner_body: Variant = null
var _token_provider: Variant = null
var _pool: Variant = null
var _target: Variant = null
var _combat_target: Variant = null
var _visual_mesh: Variant = null


func _ready() -> void:
	set_physics_process(false)


func _exit_tree() -> void:
	_disconnect_combat_target()
	_release_token_if_held(&"exited")
	_active = false
	set_physics_process(false)


static func is_valid_transition(from_state: int, to_state: int) -> bool:
	if not VALID_TRANSITIONS.has(from_state):
		return false
	var allowed: Array = VALID_TRANSITIONS[from_state]
	return allowed.has(to_state)


static func _is_valid_obj(v: Variant) -> bool:
	return typeof(v) == TYPE_OBJECT and is_instance_valid(v)


static func _is_valid_node3d(v: Variant) -> bool:
	return _is_valid_obj(v) and v is Node3D


func setup(owner_body: Variant, token_provider: Variant, pool: Variant) -> void:
	_disconnect_combat_target()
	_owner_body = owner_body if _is_valid_node3d(owner_body) else null
	_token_provider = token_provider if _is_valid_obj(token_provider) else null
	_pool = pool if _is_valid_obj(pool) else null
	_visual_mesh = null
	_combat_target = null
	_agent_id = &"dummy_agent"

	if _is_valid_node3d(_owner_body):
		var body_node: Node = _owner_body as Node
		var safety_tag: Node = body_node.get_node_or_null("SafetyTag")
		if _is_valid_obj(safety_tag):
			var raw_id: Variant = safety_tag.get("entity_id")
			if (typeof(raw_id) == TYPE_STRING_NAME or typeof(raw_id) == TYPE_STRING) and not String(raw_id).is_empty():
				_agent_id = StringName(raw_id)
		if _agent_id == &"dummy_agent" and not String(body_node.name).is_empty():
			_agent_id = StringName(body_node.name)

		var visual: Node = body_node.get_node_or_null("Visual")
		if _is_valid_obj(visual) and visual is MeshInstance3D:
			_visual_mesh = visual

		var ct: Node = body_node.get_node_or_null("CombatTarget")
		if _is_valid_obj(ct):
			_combat_target = ct
			if ct.has_signal("stagger_requested") and not ct.is_connected("stagger_requested", _on_stagger_requested):
				ct.connect("stagger_requested", _on_stagger_requested)
			if ct.has_signal("died") and not ct.is_connected("died", _on_died):
				ct.connect("died", _on_died)

	_apply_visual_tint(_state)
	set_physics_process(_active and _state != State.IDLE and _state != State.DEFEAT)


func activate(target: Variant) -> bool:
	if _state == State.DEFEAT:
		return false
	if not _is_valid_node3d(target):
		return false
	if not _is_valid_node3d(_owner_body):
		return false
	if _is_valid_obj(_combat_target) and _combat_target.has_method("is_alive"):
		if not bool(_combat_target.call("is_alive")):
			return false

	_target = target
	_active = true
	if _state == State.IDLE:
		if not try_transition(State.PURSUE):
			_active = false
			_target = null
			return false
	set_physics_process(true)
	return true


func deactivate() -> void:
	_active = false
	_target = null
	set_physics_process(false)
	_release_token_if_held(&"deactivated")
	if _state != State.IDLE and _state != State.DEFEAT:
		try_transition(State.IDLE)


func try_transition(to_state: int) -> bool:
	var from_state: int = _state
	if not is_valid_transition(from_state, to_state):
		var reason: StringName = &"terminal_state" if from_state == State.DEFEAT else &"invalid_transition"
		transition_rejected.emit(from_state, to_state, reason)
		return false
	_apply_transition(from_state, to_state)
	return true


func step(delta: float) -> void:
	if not _active:
		return
	if _state == State.IDLE or _state == State.DEFEAT:
		return
	if delta <= 0.0:
		return
	if not _is_valid_node3d(_owner_body) or not _is_valid_node3d(_target):
		deactivate()
		return

	match _state:
		State.PURSUE:
			_step_pursue(delta)
		State.REQUEST_TOKEN:
			_step_request_token(delta)
		State.TELEGRAPH:
			_step_telegraph(delta)
		State.STRIKE:
			_step_strike(delta)
		State.STAGGER:
			_step_stagger(delta)


func get_state() -> int:
	return _state


func get_state_ticks() -> int:
	return _state_ticks


func get_strikes_executed() -> int:
	return _strikes_executed


func _physics_process(delta: float) -> void:
	if not _active:
		return
	if _state == State.IDLE or _state == State.DEFEAT:
		return
	step(delta)


func _apply_transition(old_state: int, new_state: int) -> void:
	_state = new_state
	_state_ticks = 0
	_state_elapsed_s = 0.0

	if new_state == State.REQUEST_TOKEN:
		_retry_elapsed_s = 0.0
		_token_requested_once = false
	elif new_state == State.STAGGER:
		_stagger_remaining_s = _pending_stagger_s if _pending_stagger_s > 0.0 else CombatTuning.f("agent.stagger_min_s")
		_pending_stagger_s = 0.0
	elif new_state == State.IDLE:
		_active = false
		set_physics_process(false)
	elif new_state == State.DEFEAT:
		_active = false
		set_physics_process(false)
		_release_token_if_held(&"defeated")

	_apply_visual_tint(new_state)
	state_changed.emit(old_state, new_state)

	if new_state == State.STRIKE:
		_execute_strike_on_entry()
	elif new_state == State.DEFEAT:
		if not _defeated_emitted:
			_defeated_emitted = true
			defeated.emit(_agent_id)


func _step_pursue(delta: float) -> void:
	var owner_n3: Node3D = _owner_body as Node3D
	var target_n3: Node3D = _target as Node3D
	var dist_xz: float = _xz_distance(owner_n3.global_position, target_n3.global_position)
	var strike_range: float = CombatTuning.f("agent.strike_range_m")
	if dist_xz <= strike_range + EPSILON:
		try_transition(State.REQUEST_TOKEN)
		return

	_state_ticks += 1
	_state_elapsed_s += delta
	var speed: float = CombatTuning.f("agent.speed_mps")
	var remaining: float = maxf(0.0, dist_xz - strike_range)
	var step_dist: float = minf(speed * delta, remaining)
	var dir_xz: Vector3 = _xz_direction(owner_n3.global_position, target_n3.global_position)
	var motion: Vector3 = dir_xz * step_dist
	if owner_n3 is PhysicsBody3D and owner_n3.is_inside_tree():
		(owner_n3 as PhysicsBody3D).move_and_collide(motion)
	else:
		owner_n3.global_position += motion


func _step_request_token(delta: float) -> void:
	var owner_n3: Node3D = _owner_body as Node3D
	var target_n3: Node3D = _target as Node3D
	var dist_xz: float = _xz_distance(owner_n3.global_position, target_n3.global_position)
	var max_dist: float = CombatTuning.f("agent.strike_range_m") + CombatTuning.f("agent.reacquire_margin_m")
	if dist_xz > max_dist + EPSILON:
		_release_token_if_held(&"out_of_range")
		try_transition(State.PURSUE)
		return

	_state_ticks += 1
	_state_elapsed_s += delta

	if not _token_requested_once:
		_token_requested_once = true
		_retry_elapsed_s = 0.0
		if _request_token():
			try_transition(State.TELEGRAPH)
		return

	_retry_elapsed_s += delta
	var retry_s: float = CombatTuning.f("agent.token_retry_s")
	if _retry_elapsed_s + EPSILON >= retry_s:
		_retry_elapsed_s = 0.0
		if _request_token():
			try_transition(State.TELEGRAPH)


func _step_telegraph(delta: float) -> void:
	_state_ticks += 1
	_state_elapsed_s += delta
	if not _has_token() or not _refresh_token():
		_release_token_if_held(&"token_lost")
		try_transition(State.PURSUE)
		return

	var telegraph_s: float = CombatTuning.f("agent.telegraph_s")
	if _state_elapsed_s + EPSILON >= telegraph_s:
		try_transition(State.STRIKE)


func _step_strike(delta: float) -> void:
	_state_ticks += 1
	_state_elapsed_s += delta
	if not _has_token() or not _refresh_token():
		_release_token_if_held(&"token_lost")
		try_transition(State.PURSUE)
		return

	var strike_s: float = CombatTuning.f("agent.strike_s")
	if _state_elapsed_s + EPSILON >= strike_s:
		_release_token_if_held(&"completed")
		try_transition(State.PURSUE)


func _step_stagger(delta: float) -> void:
	_state_ticks += 1
	_state_elapsed_s += delta
	_stagger_remaining_s -= delta
	if _stagger_remaining_s <= EPSILON:
		try_transition(State.PURSUE)


func _execute_strike_on_entry() -> void:
	var can_hit: bool = _has_token() and _is_valid_node3d(_owner_body) and _is_valid_node3d(_target)
	if can_hit:
		var owner_n3: Node3D = _owner_body as Node3D
		var target_n3: Node3D = _target as Node3D
		var dist_xz: float = _xz_distance(owner_n3.global_position, target_n3.global_position)
		var max_dist: float = CombatTuning.f("agent.strike_range_m") + CombatTuning.f("agent.reacquire_margin_m")
		can_hit = dist_xz <= max_dist + EPSILON

	if can_hit:
		var owner_n3: Node3D = _owner_body as Node3D
		var target_n3: Node3D = _target as Node3D
		var dir_xz: Vector3 = _xz_direction(owner_n3.global_position, target_n3.global_position)
		var stagger_s: float = CombatTuning.f("agent.player_stagger_s")
		var impulse_mag: float = CombatTuning.f("agent.player_impulse")
		_strikes_executed += 1
		strike_executed.emit(_agent_id, stagger_s, dir_xz * impulse_mag)
	else:
		strike_whiffed.emit(_agent_id)


func _on_stagger_requested(stagger_s: Variant, _impulse: Variant) -> void:
	if _state == State.DEFEAT:
		return
	if _is_valid_obj(_combat_target) and _combat_target.has_method("is_alive"):
		if not bool(_combat_target.call("is_alive")):
			return

	var raw_s: float = float(stagger_s) if (typeof(stagger_s) == TYPE_FLOAT or typeof(stagger_s) == TYPE_INT) else 0.0
	var min_s: float = CombatTuning.f("agent.stagger_min_s")
	var max_s: float = CombatTuning.f("agent.stagger_max_s")
	var clamped_s: float = clampf(raw_s, min_s, max_s)

	_release_token_if_held(&"staggered")

	if _state == State.STAGGER:
		_stagger_remaining_s = maxf(_stagger_remaining_s, clamped_s)
		return
	if _state == State.IDLE:
		return

	_pending_stagger_s = clamped_s
	try_transition(State.STAGGER)


func _on_died(_entity_id: Variant = &"") -> void:
	if _state == State.DEFEAT:
		return
	_apply_transition(_state, State.DEFEAT)


func _request_token() -> bool:
	if not _is_valid_node3d(_owner_body):
		return false
	if _is_valid_obj(_token_provider):
		if _token_provider.has_method("request_attack_token"):
			return bool(_token_provider.call("request_attack_token", _owner_body))
		if _token_provider.has_method("request_token"):
			return bool(_token_provider.call("request_token", _owner_body))
	if _is_valid_obj(_pool) and _pool.has_method("request_token"):
		return bool(_pool.call("request_token", _owner_body))
	return false


func _has_token() -> bool:
	if not _is_valid_node3d(_owner_body):
		return false
	if _is_valid_obj(_pool) and _pool.has_method("has_token"):
		return bool(_pool.call("has_token", _owner_body))
	if _is_valid_obj(_token_provider) and _token_provider.has_method("has_token"):
		return bool(_token_provider.call("has_token", _owner_body))
	return false


func _refresh_token() -> bool:
	if not _is_valid_node3d(_owner_body):
		return false
	if _is_valid_obj(_pool) and _pool.has_method("refresh_token"):
		return bool(_pool.call("refresh_token", _owner_body))
	if _is_valid_obj(_token_provider) and _token_provider.has_method("refresh_token"):
		return bool(_token_provider.call("refresh_token", _owner_body))
	return false


func _release_token_if_held(reason: StringName = &"RELEASED") -> void:
	if not _has_token():
		return
	if _is_valid_obj(_token_provider) and _token_provider.has_method("release_attack_token"):
		_token_provider.call("release_attack_token", _owner_body)
		if not _has_token():
			return
	if _is_valid_obj(_pool) and _pool.has_method("release_token"):
		_pool.call("release_token", _owner_body, reason)


func _disconnect_combat_target() -> void:
	if not _is_valid_obj(_combat_target):
		_combat_target = null
		return
	if _combat_target.is_connected("stagger_requested", _on_stagger_requested):
		_combat_target.disconnect("stagger_requested", _on_stagger_requested)
	if _combat_target.is_connected("died", _on_died):
		_combat_target.disconnect("died", _on_died)
	_combat_target = null


func _apply_visual_tint(for_state: int) -> void:
	if not _is_valid_obj(_visual_mesh) or not (_visual_mesh is MeshInstance3D):
		return
	var mesh_inst: MeshInstance3D = _visual_mesh as MeshInstance3D
	var mat: StandardMaterial3D = mesh_inst.material_override as StandardMaterial3D
	if mat == null:
		mat = StandardMaterial3D.new()
		mesh_inst.material_override = mat
	var tint: Color = STATE_TINTS.get(for_state, Color(0.85, 0.20, 0.20, 1.0))
	mat.albedo_color = tint


static func _xz_distance(a: Vector3, b: Vector3) -> float:
	var dx: float = b.x - a.x
	var dz: float = b.z - a.z
	return sqrt(dx * dx + dz * dz)


static func _xz_direction(from_pos: Vector3, to_pos: Vector3) -> Vector3:
	var v := Vector3(to_pos.x - from_pos.x, 0.0, to_pos.z - from_pos.z)
	var len_sq: float = v.length_squared()
	if len_sq <= 0.00000001:
		return Vector3.ZERO
	return v / sqrt(len_sq)
