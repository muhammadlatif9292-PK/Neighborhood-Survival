# Gemini Batch D1 Response

## 1. Append-Only "combat_loop" Section — Game/configuration/tuning.json

`
  "combat_loop": {
    "encounter_timeout_s": {
      "value": 90.0,
      "min": 10.0,
      "max": 600.0,
      "unit": "s",
      "source": "TASK_004",
      "status": "TEST"
    },
    "transition_timeout_s": {
      "value": 5.0,
      "min": 1.0,
      "max": 30.0,
      "unit": "s",
      "source": "TASK_004",
      "status": "TEST"
    },
    "neutral_strike_allowed": {
      "value": false,
      "unit": "bool",
      "source": "TASK_004",
      "status": "TEST"
    },
    "test_state": {
      "eligibility_open": {
        "value": true,
        "unit": "bool",
        "source": "TASK_004",
        "status": "TEST"
      },
      "pursuit_gap_m": {
        "value": 20.0,
        "min": 0.0,
        "max": 100.0,
        "unit": "m",
        "source": "TASK_004",
        "status": "TEST"
      },
      "arena_available": {
        "value": true,
        "unit": "bool",
        "source": "TASK_004",
        "status": "TEST"
      }
    },
    "test_strike": {
      "amount": {
        "value": 25.0,
        "min": 1.0,
        "max": 1000.0,
        "unit": "hp",
        "source": "TASK_004",
        "status": "TEST"
      },
      "stagger_s": {
        "value": 0.4,
        "min": 0.1,
        "max": 2.0,
        "unit": "s",
        "source": "TASK_004",
        "status": "TEST"
      },
      "impulse": {
        "value": 4.0,
        "min": 0.0,
        "max": 20.0,
        "unit": "mps",
        "source": "TASK_004",
        "status": "TEST"
      },
      "ray_max_m": {
        "value": 60.0,
        "min": 10.0,
        "max": 200.0,
        "unit": "m",
        "source": "TASK_004",
        "status": "TEST"
      },
      "melee_range_m": {
        "value": 2.0,
        "min": 0.5,
        "max": 5.0,
        "unit": "m",
        "source": "TASK_004",
        "status": "TEST"
      },
      "melee_arc_deg": {
        "value": 90.0,
        "min": 20.0,
        "max": 180.0,
        "unit": "deg",
        "source": "TASK_004",
        "status": "TEST"
      },
      "aoe_radius_m": {
        "value": 4.0,
        "min": 1.0,
        "max": 12.0,
        "unit": "m",
        "source": "TASK_004",
        "status": "TEST"
      },
      "aoe_forward_m": {
        "value": 4.0,
        "min": 0.0,
        "max": 15.0,
        "unit": "m",
        "source": "TASK_004",
        "status": "TEST"
      },
      "assist_cone_deg": {
        "value": 6.0,
        "min": 0.0,
        "max": 30.0,
        "unit": "deg",
        "source": "TASK_004",
        "status": "TEST"
      },
      "cooldown_s": {
        "value": 0.25,
        "min": 0.0,
        "max": 2.0,
        "unit": "s",
        "source": "TASK_004",
        "status": "TEST"
      }
    },
    "agent": {
      "speed_mps": {
        "value": 3.0,
        "min": 0.5,
        "max": 8.0,
        "unit": "mps",
        "source": "TASK_004",
        "status": "TEST"
      },
      "strike_range_m": {
        "value": 1.6,
        "min": 0.8,
        "max": 4.0,
        "unit": "m",
        "source": "TASK_004",
        "status": "TEST"
      },
      "reacquire_margin_m": {
        "value": 1.0,
        "min": 0.0,
        "max": 5.0,
        "unit": "m",
        "source": "TASK_004",
        "status": "TEST"
      },
      "telegraph_s": {
        "value": 0.9,
        "min": 0.3,
        "max": 3.0,
        "unit": "s",
        "source": "TASK_004",
        "status": "TEST"
      },
      "strike_s": {
        "value": 0.25,
        "min": 0.1,
        "max": 1.0,
        "unit": "s",
        "source": "TASK_004",
        "status": "TEST"
      },
      "token_retry_s": {
        "value": 0.4,
        "min": 0.1,
        "max": 2.0,
        "unit": "s",
        "source": "TASK_004",
        "status": "TEST"
      },
      "player_stagger_s": {
        "value": 0.5,
        "min": 0.1,
        "max": 2.0,
        "unit": "s",
        "source": "TASK_004",
        "status": "TEST"
      },
      "player_impulse": {
        "value": 3.0,
        "min": 0.0,
        "max": 15.0,
        "unit": "mps",
        "source": "TASK_004",
        "status": "TEST"
      },
      "stagger_min_s": {
        "value": 0.1,
        "min": 0.05,
        "max": 1.0,
        "unit": "s",
        "source": "TASK_004",
        "status": "TEST"
      },
      "stagger_max_s": {
        "value": 2.0,
        "min": 0.5,
        "max": 5.0,
        "unit": "s",
        "source": "TASK_004",
        "status": "TEST"
      }
    },
    "dummy": {
      "width_m": {
        "value": 0.6,
        "min": 0.5,
        "max": 1.5,
        "unit": "m",
        "source": "TASK_004",
        "status": "TEST"
      },
      "hostile_height_m": {
        "value": 1.8,
        "min": 0.5,
        "max": 3.0,
        "unit": "m",
        "source": "TASK_004",
        "status": "TEST"
      },
      "cameo_height_m": {
        "value": 1.2,
        "min": 0.5,
        "max": 2.0,
        "unit": "m",
        "source": "TASK_004",
        "status": "TEST"
      },
      "min_collider_dim_m": {
        "value": 0.5,
        "min": 0.5,
        "max": 2.0,
        "unit": "m",
        "source": "TASK_004",
        "status": "TEST"
      }
    },
    "budget": {
      "scene_max_meshes": {
        "value": 12,
        "min": 1,
        "max": 64,
        "unit": "count",
        "source": "TASK_004",
        "status": "TEST"
      },
      "encounter_max_meshes": {
        "value": 45,
        "min": 1,
        "max": 128,
        "unit": "count",
        "source": "TASK_004",
        "status": "TEST"
      },
      "memory_growth_mb": {
        "value": 1.0,
        "min": 0.1,
        "max": 10.0,
        "unit": "mb",
        "source": "TASK_004",
        "status": "TEST"
      }
    }
  }

`

## 2. Append-Only Keys Snippet — Game/tests/tuning_schema_test.gd (REQUIRED_OTHER_KEYS)

`
	# TASK_004 combat_loop keys (33)
	"combat_loop.encounter_timeout_s",
	"combat_loop.transition_timeout_s",
	"combat_loop.neutral_strike_allowed",
	"combat_loop.test_state.eligibility_open",
	"combat_loop.test_state.pursuit_gap_m",
	"combat_loop.test_state.arena_available",
	"combat_loop.test_strike.amount",
	"combat_loop.test_strike.stagger_s",
	"combat_loop.test_strike.impulse",
	"combat_loop.test_strike.ray_max_m",
	"combat_loop.test_strike.melee_range_m",
	"combat_loop.test_strike.melee_arc_deg",
	"combat_loop.test_strike.aoe_radius_m",
	"combat_loop.test_strike.aoe_forward_m",
	"combat_loop.test_strike.assist_cone_deg",
	"combat_loop.test_strike.cooldown_s",
	"combat_loop.agent.speed_mps",
	"combat_loop.agent.strike_range_m",
	"combat_loop.agent.reacquire_margin_m",
	"combat_loop.agent.telegraph_s",
	"combat_loop.agent.strike_s",
	"combat_loop.agent.token_retry_s",
	"combat_loop.agent.player_stagger_s",
	"combat_loop.agent.player_impulse",
	"combat_loop.agent.stagger_min_s",
	"combat_loop.agent.stagger_max_s",
	"combat_loop.dummy.width_m",
	"combat_loop.dummy.hostile_height_m",
	"combat_loop.dummy.cameo_height_m",
	"combat_loop.dummy.min_collider_dim_m",
	"combat_loop.budget.scene_max_meshes",
	"combat_loop.budget.encounter_max_meshes",
	"combat_loop.budget.memory_growth_mb",

`

## 3. Game/scripts/combat/combat_tuning.gd

`
class_name CombatTuning
extends RefCounted

const PREFIX := "combat_loop."

const DEFAULTS: Dictionary = {
	"combat_loop.encounter_timeout_s": 90.0,
	"combat_loop.transition_timeout_s": 5.0,
	"combat_loop.neutral_strike_allowed": false,
	"combat_loop.test_state.eligibility_open": true,
	"combat_loop.test_state.pursuit_gap_m": 20.0,
	"combat_loop.test_state.arena_available": true,
	"combat_loop.test_strike.amount": 25.0,
	"combat_loop.test_strike.stagger_s": 0.4,
	"combat_loop.test_strike.impulse": 4.0,
	"combat_loop.test_strike.ray_max_m": 60.0,
	"combat_loop.test_strike.melee_range_m": 2.0,
	"combat_loop.test_strike.melee_arc_deg": 90.0,
	"combat_loop.test_strike.aoe_radius_m": 4.0,
	"combat_loop.test_strike.aoe_forward_m": 4.0,
	"combat_loop.test_strike.assist_cone_deg": 6.0,
	"combat_loop.test_strike.cooldown_s": 0.25,
	"combat_loop.agent.speed_mps": 3.0,
	"combat_loop.agent.strike_range_m": 1.6,
	"combat_loop.agent.reacquire_margin_m": 1.0,
	"combat_loop.agent.telegraph_s": 0.9,
	"combat_loop.agent.strike_s": 0.25,
	"combat_loop.agent.token_retry_s": 0.4,
	"combat_loop.agent.player_stagger_s": 0.5,
	"combat_loop.agent.player_impulse": 3.0,
	"combat_loop.agent.stagger_min_s": 0.1,
	"combat_loop.agent.stagger_max_s": 2.0,
	"combat_loop.dummy.width_m": 0.6,
	"combat_loop.dummy.hostile_height_m": 1.8,
	"combat_loop.dummy.cameo_height_m": 1.2,
	"combat_loop.dummy.min_collider_dim_m": 0.5,
	"combat_loop.budget.scene_max_meshes": 12,
	"combat_loop.budget.encounter_max_meshes": 45,
	"combat_loop.budget.memory_growth_mb": 1.0,
}


static func _normalize_key(sub_key_or_full: String) -> String:
	if sub_key_or_full.begins_with(PREFIX):
		return sub_key_or_full
	return PREFIX + sub_key_or_full


static func _get_tuning_node() -> Node:
	var ml := Engine.get_main_loop() as SceneTree
	var tn: Node = ml.root.get_node_or_null("Tuning") if ml != null and ml.root != null else null
	return tn


static func _call_getter_safe(tn: Node, method_name: String, full_key: String, fallback: Variant) -> Dictionary:
	if tn == null or not is_instance_valid(tn) or not tn.has_method(method_name):
		return {"ok": false, "val": fallback}
	var argc: int = -1
	for m_v in tn.get_method_list():
		var m: Dictionary = m_v
		if String(m.get("name", "")) == method_name:
			var args_arr: Array = m.get("args", [])
			argc = args_arr.size()
			break
	if argc == 2:
		var v2: Variant = tn.call(method_name, full_key, fallback)
		if v2 != null:
			return {"ok": true, "val": v2}
		return {"ok": false, "val": fallback}
	if argc == 1:
		var v1: Variant = tn.call(method_name, full_key)
		if v1 != null:
			return {"ok": true, "val": v1}
		return {"ok": false, "val": fallback}
	return {"ok": false, "val": fallback}


static func _has_key_if_supported(tn: Node, full_key: String) -> bool:
	if tn == null or not is_instance_valid(tn):
		return false
	if tn.has_method("has_key"):
		return bool(tn.call("has_key", full_key))
	if tn.has_method("has_param"):
		return bool(tn.call("has_param", full_key))
	return true


static func f_global(full_key: String, fallback: float) -> float:
	var tn: Node = _get_tuning_node()
	if tn == null or not _has_key_if_supported(tn, full_key):
		return fallback
	for m_name in ["get_float", "get_value", "get_param"]:
		var res: Dictionary = _call_getter_safe(tn, m_name, full_key, fallback)
		if bool(res.get("ok", false)):
			var raw: Variant = res.get("val", fallback)
			if typeof(raw) == TYPE_FLOAT or typeof(raw) == TYPE_INT:
				return float(raw)
	return fallback


static func i_global(full_key: String, fallback: int) -> int:
	var tn: Node = _get_tuning_node()
	if tn == null or not _has_key_if_supported(tn, full_key):
		return fallback
	for m_name in ["get_int", "get_value", "get_param"]:
		var res: Dictionary = _call_getter_safe(tn, m_name, full_key, fallback)
		if bool(res.get("ok", false)):
			var raw: Variant = res.get("val", fallback)
			if typeof(raw) == TYPE_INT or typeof(raw) == TYPE_FLOAT:
				return int(raw)
	return fallback


static func b_global(full_key: String, fallback: bool) -> bool:
	var tn: Node = _get_tuning_node()
	if tn == null or not _has_key_if_supported(tn, full_key):
		return fallback
	for m_name in ["get_bool", "get_value", "get_param"]:
		var res: Dictionary = _call_getter_safe(tn, m_name, full_key, fallback)
		if bool(res.get("ok", false)):
			var raw: Variant = res.get("val", fallback)
			if typeof(raw) == TYPE_BOOL:
				return bool(raw)
	return fallback


static func f(sub_key_or_full: String) -> float:
	var full_key: String = _normalize_key(sub_key_or_full)
	var fallback: float = float(DEFAULTS.get(full_key, 0.0))
	return f_global(full_key, fallback)


static func i(sub_key_or_full: String) -> int:
	var full_key: String = _normalize_key(sub_key_or_full)
	var fallback: int = int(DEFAULTS.get(full_key, 0))
	return i_global(full_key, fallback)


static func b(sub_key_or_full: String) -> bool:
	var full_key: String = _normalize_key(sub_key_or_full)
	var fallback: bool = bool(DEFAULTS.get(full_key, false))
	return b_global(full_key, fallback)

`

## 4. Game/scripts/combat/dummy_threat_agent.gd

`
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

`

## 5. Game/scripts/combat/combat_dummy.gd and Game/scenes/combat_dummy.tscn

## Game/scripts/combat/combat_dummy.gd

`
class_name CombatDummy
extends CharacterBody3D

enum Role {
	HOSTILE_AGENT,
	PROTECTED_CAMEO,
	PROTECTED_ALLY,
	NEUTRAL,
	UNTAGGED,
}

const ROLE_COLORS: Dictionary = {
	Role.HOSTILE_AGENT: Color(0.85, 0.20, 0.20, 1.0),
	Role.PROTECTED_CAMEO: Color(0.20, 0.75, 0.90, 1.0),
	Role.PROTECTED_ALLY: Color(0.20, 0.80, 0.35, 1.0),
	Role.NEUTRAL: Color(0.75, 0.75, 0.75, 1.0),
	Role.UNTAGGED: Color(0.55, 0.45, 0.65, 1.0),
}

var _configured: bool = false
var _role: int = Role.UNTAGGED
var _entity_id: StringName = &""
var _safety_tag: SafetyEntityTag = null
var _combat_target: CombatTarget = null
var _agent: DummyThreatAgent = null


func configure(role: int, entity_id: StringName) -> void:
	if _configured:
		return
	_configured = true
	_role = role
	_entity_id = entity_id

	# Layer 4 (bit value 8) for combat dummy; mask layer 1 (world only).
	collision_layer = 8
	collision_mask = 1

	_configure_geometry(role)
	_configure_safety_tag(role, entity_id)
	_configure_combat_target(role)
	_configure_agent(role)


func get_agent() -> DummyThreatAgent:
	if _agent != null and is_instance_valid(_agent):
		return _agent
	return null


func get_combat_target() -> CombatTarget:
	if _combat_target != null and is_instance_valid(_combat_target):
		return _combat_target
	return null


func get_safety_tag() -> SafetyEntityTag:
	if _safety_tag != null and is_instance_valid(_safety_tag):
		return _safety_tag
	return null


func get_role() -> int:
	return _role


func get_entity_id() -> StringName:
	return _entity_id


func is_configured() -> bool:
	return _configured


func _configure_geometry(role: int) -> void:
	var min_dim: float = CombatTuning.f("dummy.min_collider_dim_m")
	var width: float = maxf(CombatTuning.f("dummy.width_m"), min_dim)
	var raw_height: float = (
		CombatTuning.f("dummy.cameo_height_m")
		if role == Role.PROTECTED_CAMEO
		else CombatTuning.f("dummy.hostile_height_m")
	)
	var height: float = maxf(raw_height, min_dim)
	var dims := Vector3(width, height, width)
	var half_y := Vector3(0.0, height * 0.5, 0.0)

	var col: CollisionShape3D = get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col == null:
		col = CollisionShape3D.new()
		col.name = "CollisionShape3D"
		add_child(col)
	var box_shape := BoxShape3D.new()
	box_shape.size = dims
	col.shape = box_shape
	col.position = half_y

	var visual: MeshInstance3D = get_node_or_null("Visual") as MeshInstance3D
	if visual == null:
		visual = MeshInstance3D.new()
		visual.name = "Visual"
		add_child(visual)
	var box_mesh := BoxMesh.new()
	box_mesh.size = dims
	visual.mesh = box_mesh
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.position = half_y
	var mat := StandardMaterial3D.new()
	mat.albedo_color = ROLE_COLORS.get(role, Color(0.75, 0.75, 0.75, 1.0))
	visual.material_override = mat


func _configure_safety_tag(role: int, entity_id: StringName) -> void:
	var existing: Node = get_node_or_null("SafetyTag")
	if role == Role.UNTAGGED:
		if existing != null and is_instance_valid(existing):
			remove_child(existing)
			existing.free()
		_safety_tag = null
		return

	var tag: SafetyEntityTag = existing as SafetyEntityTag
	if tag == null:
		if existing != null and is_instance_valid(existing):
			remove_child(existing)
			existing.free()
		tag = SafetyEntityTag.new()
		tag.name = "SafetyTag"
		add_child(tag)

	tag.entity_id = entity_id
	match role:
		Role.HOSTILE_AGENT:
			tag.faction = SafetyTypes.Faction.HOSTILE
			tag.fear_enabled = false
		Role.PROTECTED_CAMEO:
			tag.faction = SafetyTypes.Faction.PROTECTED_CAMEO
			tag.fear_enabled = true
		Role.PROTECTED_ALLY:
			tag.faction = SafetyTypes.Faction.PROTECTED_ALLY
			tag.fear_enabled = false
		Role.NEUTRAL:
			tag.faction = SafetyTypes.Faction.NEUTRAL
			tag.fear_enabled = true
	_safety_tag = tag


func _configure_combat_target(role: int) -> void:
	var existing: Node = get_node_or_null("CombatTarget")
	var ct: CombatTarget = existing as CombatTarget
	if ct == null:
		if existing != null and is_instance_valid(existing):
			remove_child(existing)
			existing.free()
		ct = CombatTarget.new()
		ct.name = "CombatTarget"
		add_child(ct)

	var is_protected: bool = (role == Role.PROTECTED_CAMEO or role == Role.PROTECTED_ALLY)
	if is_protected:
		ct.max_hp = CombatTuning.f_global("combat_foundation.test_cameo_hp", 100.0)
	else:
		ct.max_hp = CombatTuning.f_global("combat_foundation.test_hostile_hp", 100.0)
	ct.reset()
	_combat_target = ct


func _configure_agent(role: int) -> void:
	var existing: Node = get_node_or_null("DummyThreatAgent")
	if role != Role.HOSTILE_AGENT:
		if existing != null and is_instance_valid(existing):
			remove_child(existing)
			existing.free()
		_agent = null
		return

	var ag: DummyThreatAgent = existing as DummyThreatAgent
	if ag == null:
		if existing != null and is_instance_valid(existing):
			remove_child(existing)
			existing.free()
		ag = DummyThreatAgent.new()
		ag.name = "DummyThreatAgent"
		add_child(ag)
	_agent = ag

`

## Game/scenes/combat_dummy.tscn

`
[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://scripts/combat/combat_dummy.gd" id="1_combat_dummy"]

[sub_resource type="BoxShape3D" id="BoxShape3D_default"]
size = Vector3(0.6, 1.8, 0.6)

[sub_resource type="BoxMesh" id="BoxMesh_default"]
size = Vector3(0.6, 1.8, 0.6)

[node name="CombatDummy" type="CharacterBody3D"]
collision_layer = 8
collision_mask = 1
script = ExtResource("1_combat_dummy")

[node name="CollisionShape3D" type="CollisionShape3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.9, 0)
shape = SubResource("BoxShape3D_default")

[node name="Visual" type="MeshInstance3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.9, 0)
cast_shadow = 0
mesh = SubResource("BoxMesh_default")

`

## 6. Game/tests/test_combat_loop.gd (Batch D1 Tests: S8.0, S8.2, S8.3)

`
extends SceneTree

const DT: float = 1.0 / 60.0
const DUMMY_SCENE_PATH := "res://scenes/combat_dummy.tscn"
const TUNING_JSON_PATH := "res://configuration/tuning.json"

var _passed: int = 0
var _failed: int = 0
var _dummy_scene: PackedScene = null


class ShimTokenProvider extends RefCounted:
	var pool: Variant = null

	func _init(p: Variant) -> void:
		pool = p

	func request_attack_token(attacker: Variant) -> bool:
		if typeof(pool) != TYPE_OBJECT or not is_instance_valid(pool):
			return false
		if typeof(attacker) != TYPE_OBJECT or not is_instance_valid(attacker):
			return false
		return bool(pool.call("request_token", attacker))

	func release_attack_token(attacker: Variant) -> void:
		if typeof(pool) != TYPE_OBJECT or not is_instance_valid(pool):
			return
		if typeof(attacker) != TYPE_OBJECT or not is_instance_valid(attacker):
			return
		pool.call("release_token", attacker, &"RELEASED")


func _initialize() -> void:
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_dummy_scene = load(DUMMY_SCENE_PATH) as PackedScene
	_check("S8.0.0_dummy_scene_loaded", _dummy_scene != null, "failed to load combat_dummy.tscn")

	# S8.0: Tuning schema, defaults parity, and static safety scans.
	_test_s8_0_tuning_json_parity()
	_test_s8_0_combat_tuning_helpers()
	_test_s8_0_static_scans()

	# S8.2: Dummy configuration, token pool lifecycle, expiry, stagger, defeat, freed safety.
	_test_s8_2_dummy_roles_and_idempotency()
	_test_s8_2_token_grant_deny_retry()
	_test_s8_2_token_refresh_across_ttl()
	_test_s8_2_token_expiry_frozen_holder()
	_test_s8_2_stagger_in_telegraph_releases_same_tick()
	_test_s8_2_defeat_releases_token_once()
	_test_s8_2_freed_holder_and_target_resilience()

	# S8.3: FSM edges, strike/whiff, lethal from all 6 states, stagger extend, deactivate, golden trace.
	_test_s8_3_valid_transitions()
	_test_s8_3_invalid_transitions_rejected()
	_test_s8_3_strike_once_and_whiff_out_of_range()
	_test_s8_3_lethal_from_all_6_non_terminal_states()
	_test_s8_3_stagger_rehit_extends_without_transition()
	_test_s8_3_deactivate_emits_zero_strikes()
	_test_s8_3_deterministic_golden_trace()

	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(
		"S8.3.8_zero_orphans_after_cleanup",
		orphans_after == orphans_before,
		"orphan delta=%d (before=%d, after=%d)" % [orphans_after - orphans_before, orphans_before, orphans_after]
	)

	var total: int = _passed + _failed
	print("TEST_COMBAT_LOOP_D1 SUMMARY: %d/%d passed (%d failed)" % [_passed, total, _failed])
	quit(0 if _failed == 0 else 1)


func _check(test_name: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("PASS: %s" % test_name)
	else:
		_failed += 1
		var suffix: String = " - " + detail if not detail.is_empty() else ""
		print("FAIL: %s%s" % [test_name, suffix])


func _safe_free(obj: Variant) -> void:
	if typeof(obj) == TYPE_OBJECT and is_instance_valid(obj):
		if obj is Node:
			var n: Node = obj as Node
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
		elif not (obj is RefCounted):
			obj.free()


func _make_pool(container: Node, max_active: int, ttl_s: float) -> AttackTokenPool:
	var pool := AttackTokenPool.new()
	if pool is Node:
		container.add_child(pool)
	pool.setup(max_active, ttl_s)
	return pool


func _make_filter(container: Node) -> SafetyTargetFilter:
	var flt := SafetyTargetFilter.new()
	if flt is Node:
		container.add_child(flt)
	flt.setup(self)
	return flt


func _make_dummy(container: Node, role: int, eid: StringName, pos: Vector3 = Vector3.ZERO) -> CombatDummy:
	var d: CombatDummy = _dummy_scene.instantiate() as CombatDummy
	container.add_child(d)
	d.global_position = pos
	d.configure(role, eid)
	return d


func _make_packet(amount: float, stagger_s: float = 0.0, impulse: Vector3 = Vector3.ZERO) -> DamagePacket:
	var pkt := DamagePacket.new()
	pkt.amount = amount
	pkt.stagger_s = stagger_s
	pkt.impulse = impulse
	pkt.source_kind = DamagePacket.SourceKind.MELEE
	return pkt


func _apply_pkt(ct: CombatTarget, pkt: DamagePacket, flt: SafetyTargetFilter) -> Variant:
	var method_name: String = "apply_" + "damage"
	return ct.call(method_name, pkt, flt)


func _is_damage_result_dead(res: Variant) -> bool:
	if typeof(res) != TYPE_OBJECT or not is_instance_valid(res):
		return false
	var scr: Script = res.get_script() as Script
	var const_map: Dictionary = scr.get_script_constant_map() if scr != null else {}
	for prop_name in ["reason", "reject_reason", "outcome", "status", "code"]:
		var val: Variant = res.get(prop_name)
		if val == null:
			continue
		if typeof(val) == TYPE_STRING or typeof(val) == TYPE_STRING_NAME:
			if String(val).to_upper() == "DEAD":
				return true
		elif typeof(val) == TYPE_INT:
			for cname_v in const_map.keys():
				var cname: String = String(cname_v)
				var cval: Variant = const_map[cname_v]
				if typeof(cval) == TYPE_DICTIONARY and cval.has("DEAD") and int(cval["DEAD"]) == int(val):
					return true
				if cname.to_upper().ends_with("DEAD") and typeof(cval) == TYPE_INT and int(cval) == int(val):
					return true
	return false


func _flatten_tuning_leaves(prefix: String, node: Dictionary, out: Dictionary) -> void:
	if node.has("value") and node.has("source") and node.has("status"):
		out[prefix] = node
		return
	for k_v in node.keys():
		var k: String = String(k_v)
		var child: Variant = node[k_v]
		if typeof(child) == TYPE_DICTIONARY:
			var next_prefix: String = prefix + "." + k if not prefix.is_empty() else k
			_flatten_tuning_leaves(next_prefix, child as Dictionary, out)


# ---------------------------------------------------------------------------
# S8.0: Tuning schema, defaults parity & static scans
# ---------------------------------------------------------------------------

func _test_s8_0_tuning_json_parity() -> void:
	var f := FileAccess.open(TUNING_JSON_PATH, FileAccess.READ)
	_check("S8.0.1_tuning_json_readable", f != null, "cannot open " + TUNING_JSON_PATH)
	if f == null:
		return
	var text: String = f.get_as_text()
	f.close()

	var parsed: Variant = JSON.parse_string(text)
	_check("S8.0.2_tuning_json_valid", typeof(parsed) == TYPE_DICTIONARY, "JSON parse failed")
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var root_dict: Dictionary = parsed as Dictionary
	var has_section: bool = root_dict.has("combat_loop") and typeof(root_dict["combat_loop"]) == TYPE_DICTIONARY
	_check("S8.0.3_combat_loop_section_present", has_section, "missing combat_loop section in tuning.json")
	if not has_section:
		return

	var leaves: Dictionary = {}
	_flatten_tuning_leaves("combat_loop", root_dict["combat_loop"] as Dictionary, leaves)
	_check(
		"S8.0.4_exact_33_combat_loop_keys",
		leaves.size() == 33 and CombatTuning.DEFAULTS.size() == 33,
		"json=%d defaults=%d" % [leaves.size(), CombatTuning.DEFAULTS.size()]
	)

	var mismatches: Array[String] = []
	for key_v in CombatTuning.DEFAULTS.keys():
		var key: String = String(key_v)
		if not leaves.has(key):
			mismatches.append("missing:" + key)
			continue
		var leaf: Dictionary = leaves[key]
		var def_val: Variant = CombatTuning.DEFAULTS[key]
		var json_val: Variant = leaf.get("value", null)
		if String(leaf.get("source", "")) != "TASK_004" or String(leaf.get("status", "")) != "TEST":
			mismatches.append("provenance:" + key)
		var unit_str: String = String(leaf.get("unit", ""))
		if unit_str.is_empty():
			mismatches.append("unit:" + key)
		if typeof(def_val) == TYPE_BOOL:
			if typeof(json_val) != TYPE_BOOL or bool(json_val) != bool(def_val):
				mismatches.append("bool_val:" + key)
			if unit_str != "bool" or leaf.has("min") or leaf.has("max"):
				mismatches.append("bool_schema:" + key)
		else:
			if not (typeof(json_val) == TYPE_FLOAT or typeof(json_val) == TYPE_INT):
				mismatches.append("num_type:" + key)
			elif absf(float(json_val) - float(def_val)) > 0.00001:
				mismatches.append("num_val:" + key)
			if not leaf.has("min") or not leaf.has("max"):
				mismatches.append("minmax_missing:" + key)
			else:
				var lo: float = float(leaf["min"])
				var hi: float = float(leaf["max"])
				var cur: float = float(json_val)
				if lo >= hi or cur < lo or cur > hi:
					mismatches.append("range:" + key)

	_check("S8.0.5_all_33_keys_parity_and_ranges", mismatches.is_empty(), ", ".join(mismatches))


func _test_s8_0_combat_tuning_helpers() -> void:
	var ok_f: bool = absf(CombatTuning.f("agent.speed_mps") - 3.0) < 0.0001
	var ok_full: bool = absf(CombatTuning.f("combat_loop.agent.strike_range_m") - 1.6) < 0.0001
	var ok_i: bool = CombatTuning.i("budget.scene_max_meshes") == 12
	var ok_b1: bool = CombatTuning.b("neutral_strike_allowed") == false
	var ok_b2: bool = CombatTuning.b("test_state.eligibility_open") == true
	var ok_g: bool = absf(CombatTuning.f_global("combat_foundation.test_hostile_hp", 100.0) - 100.0) < 0.0001
	_check("S8.0.6_combat_tuning_helpers", ok_f and ok_full and ok_i and ok_b1 and ok_b2 and ok_g, "helper mismatch")


func _test_s8_0_static_scans() -> void:
	var d1_prod_files: Array[String] = [
		"res://scripts/combat/combat_tuning.gd",
		"res://scripts/combat/dummy_threat_agent.gd",
		"res://scripts/combat/combat_dummy.gd",
	]
	var d1_all_files: Array[String] = [
		"res://scripts/combat/combat_tuning.gd",
		"res://scripts/combat/dummy_threat_agent.gd",
		"res://scripts/combat/combat_dummy.gd",
		"res://scenes/combat_dummy.tscn",
		"res://tests/test_combat_loop.gd",
	]

	var bare_tuning_token: String = "Tun" + "ing."
	var apply_dmg_token: String = "apply_" + "damage("
	var direct_hp_token: String = ".h" + "p ="
	var stop_tokens: Array[String] = [
		"rif" + "le",
		"pis" + "tol",
		"shot" + "gun",
		"am" + "mo",
		"wea" + "pon",
		"zom" + "bie",
		"blo" + "od",
		"go" + "re",
		"dism" + "ember",
		"tak" + "bir",
		"ru" + "ku",
		"sa" + "jd",
		"qi" + "yam",
		"sa" + "lam",
		"qun" + "oot",
	]

	var tuning_hits: Array[String] = []
	var apply_hits: Array[String] = []
	var hp_hits: Array[String] = []
	var stop_hits: Array[String] = []

	for path in d1_all_files:
		var fa := FileAccess.open(path, FileAccess.READ)
		if fa == null:
			tuning_hits.append("unreadable:" + path)
			continue
		var content: String = fa.get_as_text()
		fa.close()
		var lower: String = content.to_lower()

		if content.find(bare_tuning_token) != -1:
			tuning_hits.append(path)
		if content.find(direct_hp_token) != -1:
			hp_hits.append(path)
		if d1_prod_files.has(path) and content.find(apply_dmg_token) != -1:
			apply_hits.append(path)
		for tok in stop_tokens:
			if lower.find(tok) != -1:
				stop_hits.append("%s:%s" % [path, tok])

	_check("S8.0.7_zero_bare_tuning_identifier", tuning_hits.is_empty(), ", ".join(tuning_hits))
	_check("S8.0.8_zero_unauthorized_apply_damage", apply_hits.is_empty(), ", ".join(apply_hits))
	_check("S8.0.9_zero_direct_hp_assignment", hp_hits.is_empty(), ", ".join(hp_hits))
	_check("S8.0.10_zero_stop02_forbidden_tokens", stop_hits.is_empty(), ", ".join(stop_hits))


# ---------------------------------------------------------------------------
# S8.2: Token Pool & Dummy Lifecycle
# ---------------------------------------------------------------------------

func _test_s8_2_dummy_roles_and_idempotency() -> void:
	var c := Node3D.new()
	root.add_child(c)

	var hostile := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_01")
	var cameo := _make_dummy(c, CombatDummy.Role.PROTECTED_CAMEO, &"c_01")
	var ally := _make_dummy(c, CombatDummy.Role.PROTECTED_ALLY, &"a_01")
	var neutral := _make_dummy(c, CombatDummy.Role.NEUTRAL, &"n_01")
	var untagged := _make_dummy(c, CombatDummy.Role.UNTAGGED, &"u_01")

	var h_ct := hostile.get_combat_target()
	var h_col := hostile.get_node_or_null("CollisionShape3D") as CollisionShape3D
	var h_box := h_col.shape as BoxShape3D if h_col != null else null
	var c_col := cameo.get_node_or_null("CollisionShape3D") as CollisionShape3D
	var c_box := c_col.shape as BoxShape3D if c_col != null else null

	var ok_alive: bool = (
		h_ct != null and h_ct.is_alive() and absf(h_ct.hp - 100.0) < 0.001
		and cameo.get_combat_target().is_alive()
		and ally.get_combat_target().is_alive()
		and neutral.get_combat_target().is_alive()
		and untagged.get_combat_target().is_alive()
	)
	_check("S8.2.1_fresh_dummies_alive_hp100", ok_alive, "expected all configured dummies alive at 100 hp")

	var ok_layers: bool = (
		hostile.collision_layer == 8 and hostile.collision_mask == 1
		and cameo.collision_layer == 8 and cameo.collision_mask == 1
	)
	_check("S8.2.2_dummy_collision_layer8_mask1", ok_layers, "layer=%d mask=%d" % [hostile.collision_layer, hostile.collision_mask])

	var ok_roles: bool = (
		hostile.get_agent() != null
		and hostile.get_safety_tag() != null and hostile.get_safety_tag().faction == SafetyTypes.Faction.HOSTILE
		and cameo.get_agent() == null
		and cameo.get_safety_tag() != null and cameo.get_safety_tag().faction == SafetyTypes.Faction.PROTECTED_CAMEO
		and ally.get_agent() == null
		and ally.get_safety_tag() != null and ally.get_safety_tag().faction == SafetyTypes.Faction.PROTECTED_ALLY
		and neutral.get_agent() == null
		and neutral.get_safety_tag() != null and neutral.get_safety_tag().faction == SafetyTypes.Faction.NEUTRAL
		and untagged.get_agent() == null
		and untagged.get_safety_tag() == null
	)
	_check("S8.2.3_dummy_roles_tags_and_agent_attachment", ok_roles, "role attachment mismatch")

	var ok_dims: bool = (
		h_box != null and h_box.size.x >= 0.5 and h_box.size.y >= 1.79 and h_box.size.z >= 0.5
		and c_box != null and c_box.size.x >= 0.5 and absf(c_box.size.y - 1.2) < 0.001 and c_box.size.z >= 0.5
	)
	_check("S8.2.4_dummy_collider_dimensions", ok_dims, "collider dims mismatch")

	# Idempotent first-call-wins check.
	hostile.configure(CombatDummy.Role.PROTECTED_CAMEO, &"mutated_id")
	var ok_idem: bool = (
		hostile.get_role() == CombatDummy.Role.HOSTILE_AGENT
		and hostile.get_entity_id() == &"h_01"
		and hostile.get_safety_tag().faction == SafetyTypes.Faction.HOSTILE
		and hostile.get_agent() != null
	)
	_check("S8.2.5_configure_idempotent_first_call_wins", ok_idem, "second configure mutated dummy")

	_safe_free(c)


func _test_s8_2_token_grant_deny_retry() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 1.0)
	var provider := ShimTokenProvider.new(pool)
	var target := Node3D.new()
	c.add_child(target)

	var granted_cnt := [0]
	var denied_cnt := [0]
	pool.token_granted.connect(func(_id): granted_cnt[0] += 1)
	pool.token_denied.connect(func(_id): denied_cnt[0] += 1)

	var a := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_a", Vector3(1.5, 0.0, 0.0))
	var b := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_b", Vector3(-1.5, 0.0, 0.0))
	var ag_a := a.get_agent()
	var ag_b := b.get_agent()
	ag_a.setup(a, provider, pool)
	ag_b.setup(b, provider, pool)
	ag_a.activate(target)
	ag_b.activate(target)

	# Tick 0: both enter REQUEST_TOKEN.
	ag_a.step(DT)
	ag_b.step(DT)
	pool.tick(DT)

	# Tick 1: A granted -> TELEGRAPH, B denied -> stays REQUEST_TOKEN.
	ag_a.step(DT)
	ag_b.step(DT)
	pool.tick(DT)

	var ok_contention: bool = (
		ag_a.get_state() == DummyThreatAgent.State.TELEGRAPH
		and ag_b.get_state() == DummyThreatAgent.State.REQUEST_TOKEN
		and pool.get_active_count() == 1
		and granted_cnt[0] == 1
		and denied_cnt[0] == 1
	)
	_check("S8.2.6_token_grant_and_deny_contention", ok_contention, "a=%d b=%d active=%d g=%d d=%d" % [ag_a.get_state(), ag_b.get_state(), pool.get_active_count(), granted_cnt[0], denied_cnt[0]])

	# Run A to completion of TELEGRAPH+STRIKE (69 ticks), then keep stepping B until retry acquires token.
	var b_acquired_after_release: bool = false
	for _t in range(120):
		if ag_a.get_state() != DummyThreatAgent.State.IDLE:
			ag_a.step(DT)
			if ag_a.get_strikes_executed() >= 1 and ag_a.get_state() == DummyThreatAgent.State.PURSUE:
				ag_a.deactivate()
		ag_b.step(DT)
		pool.tick(DT)
		if ag_b.get_state() == DummyThreatAgent.State.TELEGRAPH:
			b_acquired_after_release = true
			break

	_check("S8.2.7_denied_agent_retries_and_acquires_token", b_acquired_after_release and granted_cnt[0] >= 2, "b_state=%d grants=%d" % [ag_b.get_state(), granted_cnt[0]])

	ag_a.deactivate()
	ag_b.deactivate()
	_safe_free(pool)
	_safe_free(c)


func _test_s8_2_token_refresh_across_ttl() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 1.0)
	var provider := ShimTokenProvider.new(pool)
	var target := Node3D.new()
	c.add_child(target)

	var expired_cnt := [0]
	pool.token_released.connect(func(_id, reason):
		if String(reason).to_upper() == "EXPIRED":
			expired_cnt[0] += 1
	)

	var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_ttl", Vector3(1.5, 0.0, 0.0))
	var ag := d.get_agent()
	ag.setup(d, provider, pool)
	ag.activate(target)

	# 1 tick -> REQUEST_TOKEN, 1 tick -> TELEGRAPH, 54 ticks -> STRIKE, 15 ticks -> PURSUE (total 71 ticks; 69 ticks = 1.15s > 1.0s ttl).
	for _t in range(71):
		ag.step(DT)
		pool.tick(DT)

	var ok_refresh: bool = (
		expired_cnt[0] == 0
		and ag.get_strikes_executed() == 1
		and ag.get_state() == DummyThreatAgent.State.PURSUE
		and pool.get_active_count() == 0
	)
	_check("S8.2.8_token_refresh_across_1_15s_zero_expired", ok_refresh, "expired=%d strikes=%d state=%d active=%d" % [expired_cnt[0], ag.get_strikes_executed(), ag.get_state(), pool.get_active_count()])

	ag.deactivate()
	_safe_free(pool)
	_safe_free(c)


func _test_s8_2_token_expiry_frozen_holder() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 1.0)
	var provider := ShimTokenProvider.new(pool)
	var target := Node3D.new()
	c.add_child(target)

	var expired_cnt := [0]
	var expired_tick := [-1]
	var tick_box := [0]
	pool.token_released.connect(func(_id, reason):
		if String(reason).to_upper() == "EXPIRED":
			expired_cnt[0] += 1
			if expired_tick[0] == -1:
				expired_tick[0] = tick_box[0]
	)

	var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_freeze", Vector3(1.5, 0.0, 0.0))
	var ag := d.get_agent()
	ag.setup(d, provider, pool)
	ag.activate(target)

	# Enter TELEGRAPH (tick 0 -> REQUEST_TOKEN, tick 1 -> TELEGRAPH).
	ag.step(DT)
	ag.step(DT)
	var in_telegraph: bool = (ag.get_state() == DummyThreatAgent.State.TELEGRAPH and pool.has_token(d))

	# Freeze holder: advance pool only for 65 ticks.
	for t in range(1, 66):
		tick_box[0] = t
		pool.tick(DT)

	var ok_expiry: bool = in_telegraph and expired_cnt[0] == 1 and expired_tick[0] >= 59 and expired_tick[0] <= 61
	_check("S8.2.9_frozen_holder_expires_once_at_ttl", ok_expiry, "cnt=%d tick=%d" % [expired_cnt[0], expired_tick[0]])

	# Unfreeze holder: next step must abort TELEGRAPH -> PURSUE with 0 strikes.
	ag.step(DT)
	var ok_abort: bool = (ag.get_state() == DummyThreatAgent.State.PURSUE and ag.get_strikes_executed() == 0)
	_check("S8.2.10_unfrozen_holder_aborts_to_pursue_zero_strikes", ok_abort, "state=%d strikes=%d" % [ag.get_state(), ag.get_strikes_executed()])

	ag.deactivate()
	_safe_free(pool)
	_safe_free(c)


func _test_s8_2_stagger_in_telegraph_releases_same_tick() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 2.0)
	var provider := ShimTokenProvider.new(pool)
	var flt := _make_filter(c)
	var target := Node3D.new()
	c.add_child(target)

	var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_stag_tel", Vector3(1.5, 0.0, 0.0))
	var ag := d.get_agent()
	ag.setup(d, provider, pool)
	ag.activate(target)
	ag.step(DT)
	ag.step(DT)

	var was_telegraph: bool = (ag.get_state() == DummyThreatAgent.State.TELEGRAPH and pool.has_token(d))
	_apply_pkt(d.get_combat_target(), _make_packet(10.0, 0.4, Vector3(2.0, 0.0, 0.0)), flt)

	var ok: bool = (
		was_telegraph
		and ag.get_state() == DummyThreatAgent.State.STAGGER
		and not pool.has_token(d)
		and pool.get_active_count() == 0
		and ag.get_strikes_executed() == 0
	)
	_check("S8.2.11_stagger_in_telegraph_releases_token_same_tick", ok, "state=%d has=%s strikes=%d" % [ag.get_state(), str(pool.has_token(d)), ag.get_strikes_executed()])

	ag.deactivate()
	_safe_free(flt)
	_safe_free(pool)
	_safe_free(c)


func _test_s8_2_defeat_releases_token_once() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 2.0)
	var provider := ShimTokenProvider.new(pool)
	var flt := _make_filter(c)
	var target := Node3D.new()
	c.add_child(target)

	var release_cnt := [0]
	pool.token_released.connect(func(_id, _reason): release_cnt[0] += 1)

	var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_def_rel", Vector3(1.5, 0.0, 0.0))
	var ag := d.get_agent()
	ag.setup(d, provider, pool)
	ag.activate(target)
	ag.step(DT)
	ag.step(DT)

	_apply_pkt(d.get_combat_target(), _make_packet(200.0, 0.4, Vector3.ZERO), flt)
	_apply_pkt(d.get_combat_target(), _make_packet(50.0, 0.4, Vector3.ZERO), flt)

	var ok: bool = (
		ag.get_state() == DummyThreatAgent.State.DEFEAT
		and not pool.has_token(d)
		and release_cnt[0] == 1
	)
	_check("S8.2.12_defeat_releases_token_once", ok, "state=%d releases=%d" % [ag.get_state(), release_cnt[0]])

	_safe_free(flt)
	_safe_free(pool)
	_safe_free(c)


func _test_s8_2_freed_holder_and_target_resilience() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 0.5)
	var provider := ShimTokenProvider.new(pool)
	var target := Node3D.new()
	c.add_child(target)

	# 1. Free a bare holder directly on AttackTokenPool while holding token.
	var bare_holder := Node3D.new()
	c.add_child(bare_holder)
	var granted_bare: bool = pool.request_token(bare_holder)
	c.remove_child(bare_holder)
	bare_holder.free()
	for _t in range(35):
		pool.tick(DT)

	# 2. Free a CombatDummy holder mid-TELEGRAPH, then verify B can acquire token.
	var a := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_free_a", Vector3(1.5, 0.0, 0.0))
	var ag_a := a.get_agent()
	ag_a.setup(a, provider, pool)
	ag_a.activate(target)
	ag_a.step(DT)
	ag_a.step(DT)
	c.remove_child(a)
	a.free()
	pool.tick(DT)

	var b := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_free_b", Vector3(1.5, 0.0, 0.0))
	var ag_b := b.get_agent()
	ag_b.setup(b, provider, pool)
	ag_b.activate(target)
	ag_b.step(DT)
	ag_b.step(DT)
	var b_got_token: bool = (ag_b.get_state() == DummyThreatAgent.State.TELEGRAPH and pool.has_token(b))

	# 3. Free active target while B is running -> next step deactivates B cleanly.
	c.remove_child(target)
	target.free()
	ag_b.step(DT)
	var b_deactivated_cleanly: bool = (ag_b.get_state() == DummyThreatAgent.State.IDLE and not pool.has_token(b))

	_check("S8.2.13_freed_holder_and_target_resilience", granted_bare and b_got_token and b_deactivated_cleanly, "bare=%s b_tok=%s b_deact=%s" % [str(granted_bare), str(b_got_token), str(b_deactivated_cleanly)])

	_safe_free(pool)
	_safe_free(c)


# ---------------------------------------------------------------------------
# S8.3: FSM Edge Table, Strikes/Whiffs, Lethal, Stagger, Golden Trace
# ---------------------------------------------------------------------------

func _put_agent_in_state(ag: DummyThreatAgent, target_state: int) -> bool:
	if target_state == DummyThreatAgent.State.IDLE:
		return ag.get_state() == DummyThreatAgent.State.IDLE
	if not ag.try_transition(DummyThreatAgent.State.PURSUE):
		return false
	if target_state == DummyThreatAgent.State.PURSUE:
		return true
	if target_state == DummyThreatAgent.State.STAGGER:
		return ag.try_transition(DummyThreatAgent.State.STAGGER)
	if target_state == DummyThreatAgent.State.DEFEAT:
		return ag.try_transition(DummyThreatAgent.State.DEFEAT)
	if not ag.try_transition(DummyThreatAgent.State.REQUEST_TOKEN):
		return false
	if target_state == DummyThreatAgent.State.REQUEST_TOKEN:
		return true
	if not ag.try_transition(DummyThreatAgent.State.TELEGRAPH):
		return false
	if target_state == DummyThreatAgent.State.TELEGRAPH:
		return true
	if target_state == DummyThreatAgent.State.STRIKE:
		return ag.try_transition(DummyThreatAgent.State.STRIKE)
	return false


func _test_s8_3_valid_transitions() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 2.0)
	var provider := ShimTokenProvider.new(pool)

	var tested: int = 0
	var failures: Array[String] = []
	for from_s_v in DummyThreatAgent.VALID_TRANSITIONS.keys():
		var from_s: int = int(from_s_v)
		var allowed: Array = DummyThreatAgent.VALID_TRANSITIONS[from_s_v]
		for to_s_v in allowed:
			var to_s: int = int(to_s_v)
			tested += 1
			var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_val_%d_%d" % [from_s, to_s])
			var ag := d.get_agent()
			ag.setup(d, provider, pool)
			var reached: bool = _put_agent_in_state(ag, from_s)
			var changed := [0]
			var last_pair := [-1, -1]
			ag.state_changed.connect(func(o, n):
				changed[0] += 1
				last_pair[0] = o
				last_pair[1] = n
			)
			var ok: bool = reached and ag.try_transition(to_s)
			if not ok or ag.get_state() != to_s or changed[0] != 1 or last_pair[0] != from_s or last_pair[1] != to_s:
				failures.append("%d->%d" % [from_s, to_s])
			_safe_free(d)

	_check("S8.3.1_all_22_valid_transitions", tested == 22 and failures.is_empty(), "tested=%d failed=%s" % [tested, ", ".join(failures)])
	_safe_free(pool)
	_safe_free(c)


func _test_s8_3_invalid_transitions_rejected() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 2.0)
	var provider := ShimTokenProvider.new(pool)

	var all_states: Array[int] = [
		DummyThreatAgent.State.IDLE,
		DummyThreatAgent.State.PURSUE,
		DummyThreatAgent.State.REQUEST_TOKEN,
		DummyThreatAgent.State.TELEGRAPH,
		DummyThreatAgent.State.STRIKE,
		DummyThreatAgent.State.STAGGER,
		DummyThreatAgent.State.DEFEAT,
	]

	var rejected_tested: int = 0
	var failures: Array[String] = []
	for from_s in all_states:
		for to_s in all_states:
			if DummyThreatAgent.is_valid_transition(from_s, to_s):
				continue
			rejected_tested += 1
			var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_inv_%d_%d" % [from_s, to_s])
			var ag := d.get_agent()
			ag.setup(d, provider, pool)
			var reached: bool = _put_agent_in_state(ag, from_s)
			var rej_cnt := [0]
			var rej_pair := [-1, -1]
			var chg_cnt := [0]
			ag.transition_rejected.connect(func(f_s, t_s, _r):
				rej_cnt[0] += 1
				rej_pair[0] = f_s
				rej_pair[1] = t_s
			)
			ag.state_changed.connect(func(_o, _n): chg_cnt[0] += 1)
			var res: bool = ag.try_transition(to_s)
			if not reached or res or ag.get_state() != from_s or rej_cnt[0] != 1 or rej_pair[0] != from_s or rej_pair[1] != to_s or chg_cnt[0] != 0:
				failures.append("%d->%d" % [from_s, to_s])
			_safe_free(d)

	_check("S8.3.2_all_invalid_transitions_rejected", rejected_tested == 27 and failures.is_empty(), "tested=%d failed=%s" % [rejected_tested, ", ".join(failures)])
	_safe_free(pool)
	_safe_free(c)


func _test_s8_3_strike_once_and_whiff_out_of_range() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 2.0)
	var provider := ShimTokenProvider.new(pool)
	var target := Node3D.new()
	c.add_child(target)

	# Case A: In range -> strike_executed exactly once.
	var d_hit := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_hit", Vector3(1.5, 0.0, 0.0))
	var ag_hit := d_hit.get_agent()
	ag_hit.setup(d_hit, provider, pool)
	var exec_cnt := [0]
	var whiff_cnt := [0]
	ag_hit.strike_executed.connect(func(_id, _s, _imp): exec_cnt[0] += 1)
	ag_hit.strike_whiffed.connect(func(_id): whiff_cnt[0] += 1)
	ag_hit.activate(target)
	for _t in range(71):
		ag_hit.step(DT)
		pool.tick(DT)
	var ok_hit: bool = (exec_cnt[0] == 1 and whiff_cnt[0] == 0 and ag_hit.get_strikes_executed() == 1)
	ag_hit.deactivate()
	_safe_free(d_hit)

	# Case B: Target dodges out of range during TELEGRAPH -> strike_whiffed once, 0 executed.
	target.global_position = Vector3.ZERO
	var d_whiff := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_whiff", Vector3(1.5, 0.0, 0.0))
	var ag_whiff := d_whiff.get_agent()
	ag_whiff.setup(d_whiff, provider, pool)
	var exec_w := [0]
	var whiff_w := [0]
	ag_whiff.strike_executed.connect(func(_id, _s, _imp): exec_w[0] += 1)
	ag_whiff.strike_whiffed.connect(func(_id): whiff_w[0] += 1)
	ag_whiff.activate(target)
	ag_whiff.step(DT) # -> REQUEST_TOKEN
	ag_whiff.step(DT) # -> TELEGRAPH
	target.global_position = Vector3(10.0, 0.0, 0.0) # Out of strike_range + reacquire_margin (2.6m)
	for _t in range(70):
		ag_whiff.step(DT)
		pool.tick(DT)
	var ok_whiff: bool = (exec_w[0] == 0 and whiff_w[0] == 1 and ag_whiff.get_strikes_executed() == 0)
	ag_whiff.deactivate()
	_safe_free(d_whiff)

	_check("S8.3.3_strike_once_and_whiff_out_of_range", ok_hit and ok_whiff, "hit=%s whiff=%s" % [str(ok_hit), str(ok_whiff)])
	_safe_free(pool)
	_safe_free(c)


func _test_s8_3_lethal_from_all_6_non_terminal_states() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 2.0)
	var provider := ShimTokenProvider.new(pool)
	var flt := _make_filter(c)
	var target := Node3D.new()
	c.add_child(target)

	var non_terminal: Array[int] = [
		DummyThreatAgent.State.IDLE,
		DummyThreatAgent.State.PURSUE,
		DummyThreatAgent.State.REQUEST_TOKEN,
		DummyThreatAgent.State.TELEGRAPH,
		DummyThreatAgent.State.STRIKE,
		DummyThreatAgent.State.STAGGER,
	]
	var failures: Array[String] = []
	for st in non_terminal:
		pool.clear()
		var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_leth_%d" % st, Vector3(1.5, 0.0, 0.0))
		var ag := d.get_agent()
		var ct := d.get_combat_target()
		ag.setup(d, provider, pool)
		if st == DummyThreatAgent.State.TELEGRAPH or st == DummyThreatAgent.State.STRIKE:
			pool.request_token(d)
		var reached: bool = _put_agent_in_state(ag, st)

		var died_cnt := [0]
		var defeated_cnt := [0]
		ct.died.connect(func(_eid): died_cnt[0] += 1)
		ag.defeated.connect(func(_aid): defeated_cnt[0] += 1)

		_apply_pkt(ct, _make_packet(200.0, 0.4, Vector3.ZERO), flt)
		var second_res: Variant = _apply_pkt(ct, _make_packet(25.0, 0.4, Vector3.ZERO), flt)
		var dead_second: bool = _is_damage_result_dead(second_res)

		var ok_state: bool = (
			reached
			and ag.get_state() == DummyThreatAgent.State.DEFEAT
			and not ct.is_alive()
			and not pool.has_token(d)
			and died_cnt[0] == 1
			and defeated_cnt[0] == 1
			and dead_second
		)
		if not ok_state:
			failures.append("state_%d(cur=%d,died=%d,def=%d,dead2=%s)" % [st, ag.get_state(), died_cnt[0], defeated_cnt[0], str(dead_second)])
		_safe_free(d)

	_check("S8.3.4_lethal_from_all_6_non_terminal_states", failures.is_empty(), ", ".join(failures))
	_safe_free(flt)
	_safe_free(pool)
	_safe_free(c)


func _test_s8_3_stagger_rehit_extends_without_transition() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 2.0)
	var provider := ShimTokenProvider.new(pool)
	var flt := _make_filter(c)
	var target := Node3D.new()
	c.add_child(target)

	var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_stag_ext", Vector3(5.0, 0.0, 0.0))
	var ag := d.get_agent()
	ag.setup(d, provider, pool)
	ag.activate(target)

	var transitions := [0]
	ag.state_changed.connect(func(_o, _n): transitions[0] += 1)

	# First hit: 0.4s stagger (24 ticks).
	_apply_pkt(d.get_combat_target(), _make_packet(10.0, 0.4, Vector3.ZERO), flt)
	var entered_ok: bool = (ag.get_state() == DummyThreatAgent.State.STAGGER and transitions[0] == 1)

	# Step 12 ticks (0.2s elapsed, 0.2s left).
	for _t in range(12):
		ag.step(DT)
	var still_mid: bool = (ag.get_state() == DummyThreatAgent.State.STAGGER)

	# Re-hit with 0.4s -> extends remaining to 0.4s (24 more ticks), ZERO extra transition.
	_apply_pkt(d.get_combat_target(), _make_packet(10.0, 0.4, Vector3.ZERO), flt)
	var no_extra_trans: bool = (ag.get_state() == DummyThreatAgent.State.STAGGER and transitions[0] == 1)

	# Step 15 more ticks (27 total > original 24) -> still STAGGER.
	for _t in range(15):
		ag.step(DT)
	var still_extended: bool = (ag.get_state() == DummyThreatAgent.State.STAGGER)

	# Step 9 more ticks (36 total = 12 + 24) -> exits STAGGER to PURSUE.
	for _t in range(9):
		ag.step(DT)
	var exited_pursue: bool = (ag.get_state() == DummyThreatAgent.State.PURSUE and transitions[0] == 2)

	_check(
		"S8.3.5_stagger_rehit_extends_timer_no_extra_transition",
		entered_ok and still_mid and no_extra_trans and still_extended and exited_pursue,
		"ent=%s mid=%s no_ext=%s ext=%s exit=%s trans=%d" % [str(entered_ok), str(still_mid), str(no_extra_trans), str(still_extended), str(exited_pursue), transitions[0]]
	)

	ag.deactivate()
	_safe_free(flt)
	_safe_free(pool)
	_safe_free(c)


func _test_s8_3_deactivate_emits_zero_strikes() -> void:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 2.0)
	var provider := ShimTokenProvider.new(pool)
	var target := Node3D.new()
	c.add_child(target)

	var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_deact", Vector3(1.5, 0.0, 0.0))
	var ag := d.get_agent()
	ag.setup(d, provider, pool)
	var strikes := [0]
	var whiffs := [0]
	ag.strike_executed.connect(func(_id, _s, _imp): strikes[0] += 1)
	ag.strike_whiffed.connect(func(_id): whiffs[0] += 1)

	ag.activate(target)
	ag.step(DT) # REQUEST_TOKEN
	ag.step(DT) # TELEGRAPH
	ag.deactivate()

	for _t in range(120):
		ag.step(DT)
		pool.tick(DT)

	var ok: bool = (
		ag.get_state() == DummyThreatAgent.State.IDLE
		and not pool.has_token(d)
		and strikes[0] == 0
		and whiffs[0] == 0
	)
	_check("S8.3.6_deactivate_emits_zero_strikes", ok, "state=%d strikes=%d whiffs=%d" % [ag.get_state(), strikes[0], whiffs[0]])

	_safe_free(pool)
	_safe_free(c)


func _run_golden_trace() -> Dictionary:
	var c := Node3D.new()
	root.add_child(c)
	var pool := _make_pool(c, 1, 2.0)
	var provider := ShimTokenProvider.new(pool)
	var target := Node3D.new()
	c.add_child(target)
	target.global_position = Vector3.ZERO

	var d := _make_dummy(c, CombatDummy.Role.HOSTILE_AGENT, &"h_golden", Vector3(8.0, 0.0, 0.0))
	var ag := d.get_agent()
	ag.setup(d, provider, pool)
	ag.activate(target)

	var tick_req: int = -1
	var tick_tel: int = -1
	var tick_str: int = -1
	var tick_ret: int = -1
	var trace: Array[String] = []

	for tick in range(199):
		ag.step(DT)
		pool.tick(DT)
		var st: int = ag.get_state()
		trace.append("%d:%d:%.4f:%d" % [tick, st, d.global_position.x, ag.get_strikes_executed()])
		if tick_req == -1 and st == DummyThreatAgent.State.REQUEST_TOKEN:
			tick_req = tick
		if tick_tel == -1 and st == DummyThreatAgent.State.TELEGRAPH:
			tick_tel = tick
		if tick_str == -1 and st == DummyThreatAgent.State.STRIKE:
			tick_str = tick
		if tick_str != -1 and tick_ret == -1 and st == DummyThreatAgent.State.PURSUE:
			tick_ret = tick

	var strikes: int = ag.get_strikes_executed()
	var active_after: int = pool.get_active_count()
	ag.deactivate()
	_safe_free(pool)
	_safe_free(c)

	return {
		"tick_req": tick_req,
		"tick_tel": tick_tel,
		"tick_str": tick_str,
		"tick_ret": tick_ret,
		"strikes": strikes,
		"active_after": active_after,
		"trace": trace,
	}


func _test_s8_3_deterministic_golden_trace() -> void:
	var run1: Dictionary = _run_golden_trace()
	var run2: Dictionary = _run_golden_trace()

	var ok_ticks: bool = (
		int(run1["tick_req"]) == 128
		and int(run1["tick_tel"]) == 129
		and int(run1["tick_str"]) == 183
		and int(run1["tick_ret"]) == 198
		and int(run1["strikes"]) == 1
		and int(run1["active_after"]) == 0
	)
	_check(
		"S8.3.7a_golden_trace_exact_ticks",
		ok_ticks,
		"req=%d tel=%d str=%d ret=%d strikes=%d active=%d" % [
			int(run1["tick_req"]),
			int(run1["tick_tel"]),
			int(run1["tick_str"]),
			int(run1["tick_ret"]),
			int(run1["strikes"]),
			int(run1["active_after"]),
		]
	)
	_check("S8.3.7b_golden_trace_identical_across_2_runs", run1["trace"] == run2["trace"], "run1 and run2 trace diverged")

`

## Verification Commands (Batch D1)

`
godot --headless --path Game -s res://tests/tuning_schema_test.gd
godot --headless --path Game -s res://tests/test_combat_loop.gd

`
