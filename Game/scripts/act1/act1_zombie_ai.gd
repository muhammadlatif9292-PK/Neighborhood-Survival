class_name Act1ZombieAI
extends CharacterBody3D

## Architecture:
## Strictly typed Finite State Machine (Idle, Chase, Attack, Dead) for Act 1 street zombies.
## Builds lightweight procedural 3D meshes and a primitive capsule collider at runtime
## (zero .tscn or binary media dependencies, mobile-safe GL Compatibility).
##
## Narrative Invariant:
## Zombies explicitly target ONLY the player and strictly ignore any node in groups
## "infected_kid", "protected_kid", or "protected_cameo" — enforcing the story rule
## that the mildly infected Kid NPC is completely ignored by zombies.

enum State {
	IDLE,
	CHASE,
	ATTACK,
	DEAD,
}

signal state_changed(old_state: int, new_state: int)
signal strike_landed(zombie: Act1ZombieAI, damage: float, knockback_dir: Vector3)
signal defeated(zombie: Act1ZombieAI)

const MAX_HP: float = 60.0
const DETECT_RANGE_M: float = 13.0
const ATTACK_RANGE_M: float = 1.65
const CHASE_SPEED_MPS: float = 2.15
const ATTACK_WINDUP_S: float = 0.45
const ATTACK_COOLDOWN_S: float = 1.15
const ATTACK_DAMAGE: float = 24.0

var _state: int = State.IDLE
var _hp: float = MAX_HP
var _target: Node3D = null
var _state_timer_s: float = 0.0
var _attack_cooldown_s: float = 0.0
var _strike_emitted_in_cycle: bool = false
var _knockback_velocity: Vector3 = Vector3.ZERO
var _hit_flash_timer_s: float = 0.0

var _visual_root: Node3D = null
var _body_mat: StandardMaterial3D = null
var _eye_mat: StandardMaterial3D = null
var _base_body_color := Color(0.28, 0.34, 0.25)


func _ready() -> void:
	add_to_group("act1_zombie")
	_build_procedural_body()


func set_target(candidate: Node3D) -> void:
	if _is_valid_player_target(candidate):
		_target = candidate
	else:
		_target = null


func get_state() -> int:
	return _state


func get_hp() -> float:
	return _hp


func is_dead() -> bool:
	return _state == State.DEAD


func receive_hit(damage: float, knockback_dir: Vector3) -> void:
	if _state == State.DEAD or damage <= 0.0:
		return

	_hp = maxf(0.0, _hp - damage)
	_hit_flash_timer_s = 0.14
	if _body_mat != null:
		_body_mat.albedo_color = Color(0.92, 0.32, 0.24)

	var flat_kb := Vector3(knockback_dir.x, 0.0, knockback_dir.z)
	if flat_kb.length_squared() > 0.001:
		_knockback_velocity = flat_kb.normalized() * 5.0

	if _hp <= 0.0:
		_enter_dead_state()


func _physics_process(delta: float) -> void:
	if _hit_flash_timer_s > 0.0:
		_hit_flash_timer_s = maxf(0.0, _hit_flash_timer_s - delta)
		if _hit_flash_timer_s <= 0.0 and _body_mat != null:
			_body_mat.albedo_color = Color(0.18, 0.19, 0.18) if _state == State.DEAD else _base_body_color

	if _attack_cooldown_s > 0.0:
		_attack_cooldown_s = maxf(0.0, _attack_cooldown_s - delta)

	if _state == State.DEAD:
		_state_timer_s += delta
		if _visual_root != null:
			_visual_root.rotation.x = lerpf(_visual_root.rotation.x, -PI * 0.48, minf(1.0, delta * 8.0))
			_visual_root.position.y = lerpf(_visual_root.position.y, 0.22, minf(1.0, delta * 8.0))
		return

	if not _is_valid_player_target(_target):
		_target = null
		_set_state(State.IDLE)
		return

	var to_target: Vector3 = _target.global_position - global_position
	to_target.y = 0.0
	var dist: float = to_target.length()
	var dir: Vector3 = to_target / dist if dist > 0.001 else Vector3.FORWARD

	match _state:
		State.IDLE:
			_apply_motion(Vector3.ZERO, delta)
			if dist <= DETECT_RANGE_M:
				_set_state(State.CHASE)

		State.CHASE:
			_face_direction(dir, delta)
			if dist > DETECT_RANGE_M * 1.45:
				_set_state(State.IDLE)
			elif dist <= ATTACK_RANGE_M and _attack_cooldown_s <= 0.0:
				_set_state(State.ATTACK)
			else:
				_apply_motion(dir * CHASE_SPEED_MPS, delta)
				if _visual_root != null:
					_visual_root.rotation.z = sin(float(Time.get_ticks_msec()) * 0.007) * 0.08

		State.ATTACK:
			_face_direction(dir, delta)
			_apply_motion(Vector3.ZERO, delta)
			_state_timer_s += delta

			if _eye_mat != null:
				_eye_mat.emission_energy_multiplier = 2.6

			if not _strike_emitted_in_cycle and _state_timer_s >= ATTACK_WINDUP_S:
				_strike_emitted_in_cycle = true
				if dist <= ATTACK_RANGE_M + 0.55:
					strike_landed.emit(self, ATTACK_DAMAGE, dir)
				_attack_cooldown_s = ATTACK_COOLDOWN_S

			if _state_timer_s >= ATTACK_WINDUP_S + 0.25:
				if _eye_mat != null:
					_eye_mat.emission_energy_multiplier = 0.6
				_set_state(State.CHASE)


func _set_state(new_state: int) -> void:
	if _state == new_state:
		return
	var prev: int = _state
	_state = new_state
	_state_timer_s = 0.0
	_strike_emitted_in_cycle = false
	state_changed.emit(prev, new_state)


func _enter_dead_state() -> void:
	_set_state(State.DEAD)
	velocity = Vector3.ZERO
	_knockback_velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0
	if _eye_mat != null:
		_eye_mat.emission_energy_multiplier = 0.0
	defeated.emit(self)


func _apply_motion(desired_xz: Vector3, delta: float) -> void:
	var vel := Vector3(desired_xz.x + _knockback_velocity.x, velocity.y, desired_xz.z + _knockback_velocity.z)
	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, 12.0 * delta)
	if not is_on_floor():
		vel.y -= 18.0 * delta
	else:
		vel.y = 0.0
	velocity = vel
	move_and_slide()


func _face_direction(dir: Vector3, delta: float) -> void:
	var target_yaw: float = atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 7.0))


func _is_valid_player_target(candidate: Node3D) -> bool:
	if not is_instance_valid(candidate) or not candidate.is_inside_tree():
		return false
	# Narrative & Safety Rule: Zombies completely ignore the mildly infected Kid NPC.
	if candidate.is_in_group("infected_kid") or candidate.is_in_group("protected_kid") or candidate.is_in_group("protected_cameo"):
		return false
	return candidate.is_in_group("player")


func _build_procedural_body() -> void:
	if _visual_root != null:
		return

	var col := CollisionShape3D.new()
	col.name = "ZombieCollider"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.68
	col.shape = cap
	col.position = Vector3(0.0, 0.84, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	_visual_root.name = "ZombieVisual"
	add_child(_visual_root)

	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = _base_body_color
	_body_mat.roughness = 0.88

	var coat_mat := StandardMaterial3D.new()
	coat_mat.albedo_color = Color(0.22, 0.21, 0.24)
	coat_mat.roughness = 0.92

	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = Color(0.95, 0.42, 0.18)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color(0.95, 0.35, 0.14)
	_eye_mat.emission_energy_multiplier = 0.6

	# Torso
	var torso := MeshInstance3D.new()
	var torso_mesh := BoxMesh.new()
	torso_mesh.size = Vector3(0.56, 0.72, 0.32)
	torso.mesh = torso_mesh
	torso.material_override = coat_mat
	torso.position = Vector3(0.0, 1.02, 0.0)
	torso.rotation_degrees = Vector3(12.0, 0.0, 0.0)
	_visual_root.add_child(torso)

	# Head
	var head := MeshInstance3D.new()
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.32, 0.34, 0.32)
	head.mesh = head_mesh
	head.material_override = _body_mat
	head.position = Vector3(0.0, 1.54, -0.08)
	_visual_root.add_child(head)

	# Glowing attack-telegraph visor strip
	var eyes := MeshInstance3D.new()
	var eye_mesh := BoxMesh.new()
	eye_mesh.size = Vector3(0.20, 0.05, 0.04)
	eyes.mesh = eye_mesh
	eyes.material_override = _eye_mat
	eyes.position = Vector3(0.0, 1.56, -0.25)
	_visual_root.add_child(eyes)

	# Outstretched arms
	for side in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		var arm_mesh := BoxMesh.new()
		arm_mesh.size = Vector3(0.14, 0.14, 0.64)
		arm.mesh = arm_mesh
		arm.material_override = _body_mat
		arm.position = Vector3(side * 0.36, 1.24, -0.32)
		_visual_root.add_child(arm)

	# Legs
	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var leg_mesh := BoxMesh.new()
		leg_mesh.size = Vector3(0.18, 0.68, 0.20)
		leg.mesh = leg_mesh
		leg.material_override = coat_mat
		leg.position = Vector3(side * 0.15, 0.34, 0.0)
		_visual_root.add_child(leg)


func _exit_tree() -> void:
	_target = null
