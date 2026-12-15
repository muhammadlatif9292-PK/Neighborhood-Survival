class_name Act1PlayerCombatAdapter
extends Node

## Architecture:
## Composition component attached to the Prologue street player (CharacterBody3D).
## Keeps the shared core Game/scripts/player.gd strictly decoupled and untouched
## while providing Act 1 survival health, low-health ESCAPE alert triggering,
## weapon controller ownership, and lightweight keyboard/action input handling.

signal health_changed(current_hp: float, max_hp: float)
signal low_health_escape_triggered(current_hp: float)
signal player_downed
signal interact_requested

const MAX_HEALTH: float = 100.0
const LOW_HEALTH_THRESHOLD: float = 35.0
const INVULN_DURATION_S: float = 0.55
const MOVE_SPEED_MPS: float = 4.8
const TURN_SPEED_RAD: float = 10.0

var _player_body: CharacterBody3D = null
var _weapon_controller: Act1WeaponController = null
var _target_provider: Callable = Callable()

var _health: float = MAX_HEALTH
var _invuln_timer_s: float = 0.0
var _escape_triggered: bool = false
var _knockback_velocity: Vector3 = Vector3.ZERO
var _move_input: Vector2 = Vector2.ZERO


func setup(player_body: CharacterBody3D, target_provider: Callable) -> void:
	_player_body = player_body
	_target_provider = target_provider

	if _weapon_controller == null:
		_weapon_controller = Act1WeaponController.new()
		_weapon_controller.name = "Act1WeaponController"
		add_child(_weapon_controller)

	_health = MAX_HEALTH
	_invuln_timer_s = 0.0
	_escape_triggered = false
	health_changed.emit(_health, MAX_HEALTH)


func get_weapon_controller() -> Act1WeaponController:
	return _weapon_controller


func get_health() -> float:
	return _health


func get_max_health() -> float:
	return MAX_HEALTH


func is_escape_triggered() -> bool:
	return _escape_triggered


func set_external_move_input(intent: Vector2) -> void:
	_move_input = intent.limit_length(1.0)


func trigger_primary_action() -> Dictionary:
	if _weapon_controller == null or not is_instance_valid(_player_body):
		return {"ok": false, "reason": &"NOT_READY", "hits": []}
	var candidates: Array[Node3D] = []
	if _target_provider.is_valid():
		var raw: Variant = _target_provider.call()
		if raw is Array:
			for item in raw:
				if item is Node3D and is_instance_valid(item):
					candidates.append(item as Node3D)
	var fwd: Vector3 = -_player_body.global_transform.basis.z
	return _weapon_controller.use_primary(_player_body.global_position, fwd, candidates)


func trigger_interact() -> void:
	interact_requested.emit()


func trigger_fix_revolver() -> bool:
	if _weapon_controller == null:
		return false
	return _weapon_controller.fix_revolver_with_oil()


func apply_zombie_hit(damage: float, knockback_dir: Vector3) -> bool:
	if damage <= 0.0 or _invuln_timer_s > 0.0 or _health <= 0.0:
		return false

	_health = maxf(0.0, _health - damage)
	_invuln_timer_s = INVULN_DURATION_S

	var flat_kb := Vector3(knockback_dir.x, 0.0, knockback_dir.z)
	if flat_kb.length_squared() > 0.001:
		_knockback_velocity = flat_kb.normalized() * 4.2

	health_changed.emit(_health, MAX_HEALTH)

	if not _escape_triggered and _health <= LOW_HEALTH_THRESHOLD and _health > 0.0:
		_escape_triggered = true
		low_health_escape_triggered.emit(_health)

	if _health <= 0.0:
		player_downed.emit()

	return true


func heal_for_retry() -> void:
	_health = MAX_HEALTH
	_invuln_timer_s = 0.0
	_escape_triggered = false
	_knockback_velocity = Vector3.ZERO
	health_changed.emit(_health, MAX_HEALTH)


func _physics_process(delta: float) -> void:
	if _invuln_timer_s > 0.0:
		_invuln_timer_s = maxf(0.0, _invuln_timer_s - delta)

	if not is_instance_valid(_player_body):
		return

	# Only drive direct capsule movement if the body has no dedicated production Player script.
	if _player_body.get_script() == null:
		var kb_vec := _read_keyboard_intent()
		var intent := kb_vec if kb_vec.length_squared() > 0.01 else _move_input
		var vel := Vector3(intent.x * MOVE_SPEED_MPS, _player_body.velocity.y, intent.y * MOVE_SPEED_MPS)
		vel.x += _knockback_velocity.x
		vel.z += _knockback_velocity.z
		_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, 14.0 * delta)

		if not _player_body.is_on_floor():
			vel.y -= 18.0 * delta
		else:
			vel.y = 0.0

		_player_body.velocity = vel
		_player_body.move_and_slide()

		# Keep Hamad within the 10x20m street bounds
		_player_body.position.x = clampf(_player_body.position.x, -4.6, 4.6)
		_player_body.position.z = clampf(_player_body.position.z, -19.4, -0.6)

		if intent.length_squared() > 0.04:
			var target_yaw := atan2(-intent.x, -intent.y)
			_player_body.rotation.y = lerp_angle(_player_body.rotation.y, target_yaw, minf(1.0, TURN_SPEED_RAD * delta))


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_ev := event as InputEventKey
	if not key_ev.pressed or key_ev.echo:
		return
	match key_ev.keycode:
		KEY_SPACE:
			trigger_primary_action()
		KEY_E:
			trigger_interact()
		KEY_F:
			trigger_fix_revolver()


func _read_keyboard_intent() -> Vector2:
	var x := 0.0
	var y := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		y += 1.0
	var v := Vector2(x, y)
	return v.normalized() if v.length_squared() > 1.0 else v


func _exit_tree() -> void:
	_player_body = null
	_target_provider = Callable()
	_weapon_controller = null
