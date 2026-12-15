class_name Player
extends CharacterBody3D
## Greybox third-person controller (Task 002a).
## Movement is relative to the camera yaw. Stick magnitude picks the speed:
## up to `sprint_threshold` it scales toward run_speed, beyond that it blends into sprint_speed.
## Swipes: up = jump, down = slide (placeholder), left/right = dodge (placeholder).
## The mesh lives in the PlayerVisual slot (BUILD-2 rule 1). Code only touches that node's
## transform, never its children, so a replacement model drops in without script changes.

signal jumped
signal slide_started
signal dodge_started(direction: int)   # -1 left, +1 right

enum State { MOVE, SLIDE, DODGE }

var touch: TouchInput
var camera_rig: Node3D

var run_speed := 6.0
var sprint_speed := 9.0
var accel := 30.0
var decel := 42.0
var turn_speed := 14.0
var gravity := 22.0
var jump_velocity := 7.0
var coyote_time := 0.10
var jump_buffer := 0.12
var slide_time := 0.6
var slide_speed_mult := 1.2
var slide_height := 0.9
var dodge_speed := 9.0
var dodge_time := 0.25
var dodge_cooldown := 0.4
var body_height := 1.75
var body_radius := 0.35
var sprint_threshold := 0.85

var state: State = State.MOVE
var speed_xz := 0.0
var move_input := Vector2.ZERO       # last stick or keyboard input, read by the camera rig

var _coyote := 0.0
var _jump_queue := 0.0
var _state_t := 0.0
var _dodge_cd := 0.0
var _dodge_vec := Vector3.ZERO
var _slide_dir := Vector3.FORWARD
var _capsule: CapsuleShape3D
var _col: CollisionShape3D
var _visual: Node3D


func _ready() -> void:
	_read_tuning()
	_col = get_node("CollisionShape3D") as CollisionShape3D
	_visual = get_node("PlayerVisual") as Node3D
	_capsule = CapsuleShape3D.new()
	_col.shape = _capsule
	_set_body_height(body_height)
	if _visual.get_child_count() == 0:
		_build_placeholder_visual()


func _read_tuning() -> void:
	run_speed = Tuning.f("player.run_speed", run_speed)
	sprint_speed = Tuning.f("player.sprint_speed", sprint_speed)
	accel = Tuning.f("player.accel", accel)
	decel = Tuning.f("player.decel", decel)
	turn_speed = Tuning.f("player.turn_speed", turn_speed)
	gravity = Tuning.f("player.gravity", gravity)
	jump_velocity = Tuning.f("player.jump_velocity", jump_velocity)
	coyote_time = Tuning.f("player.coyote_time", coyote_time)
	jump_buffer = Tuning.f("player.jump_buffer", jump_buffer)
	slide_time = Tuning.f("player.slide_time", slide_time)
	slide_speed_mult = Tuning.f("player.slide_speed_mult", slide_speed_mult)
	slide_height = Tuning.f("player.slide_height", slide_height)
	dodge_speed = Tuning.f("player.dodge_speed", dodge_speed)
	dodge_time = Tuning.f("player.dodge_time", dodge_time)
	dodge_cooldown = Tuning.f("player.dodge_cooldown", dodge_cooldown)
	body_height = Tuning.f("player.height", body_height)
	body_radius = Tuning.f("player.radius", body_radius)
	sprint_threshold = Tuning.f("touch.sprint_threshold", sprint_threshold)


## Called by Main after the touch node exists.
func bind_input(touch_input: TouchInput) -> void:
	touch = touch_input
	touch.swipe.connect(_on_swipe)


func _physics_process(delta: float) -> void:
	_dodge_cd = maxf(_dodge_cd - delta, 0.0)
	_jump_queue = maxf(_jump_queue - delta, 0.0)

	# Gravity, coyote time and the buffered jump.
	if is_on_floor():
		_coyote = coyote_time
	else:
		_coyote = maxf(_coyote - delta, 0.0)
		velocity.y -= gravity * delta
	if _jump_queue > 0.0 and _coyote > 0.0 and state != State.SLIDE:
		velocity.y = jump_velocity
		_jump_queue = 0.0
		_coyote = 0.0
		jumped.emit()

	match state:
		State.MOVE:
			_move_free(delta)
		State.SLIDE:
			_state_t -= delta
			var hv_s := _slide_dir * speed_xz
			velocity.x = hv_s.x
			velocity.z = hv_s.z
			if _state_t <= 0.0:
				_end_slide()
		State.DODGE:
			_state_t -= delta
			velocity.x = _dodge_vec.x * dodge_speed
			velocity.z = _dodge_vec.z * dodge_speed
			if _state_t <= 0.0:
				state = State.MOVE

	move_and_slide()
	speed_xz = Vector2(velocity.x, velocity.z).length()
	_face_heading(delta)


func _move_free(delta: float) -> void:
	var input := touch.get_move_vector() if touch != null else Vector2.ZERO
	move_input = input
	var mag := minf(input.length(), 1.0)
	var yaw := camera_rig.global_rotation.y if camera_rig != null else 0.0
	var dir := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)
	var target := Vector3.ZERO
	if mag > 0.0:
		var spd: float
		if mag <= sprint_threshold:
			spd = run_speed * mag
		else:
			spd = lerpf(run_speed * sprint_threshold, sprint_speed, (mag - sprint_threshold) / (1.0 - sprint_threshold))
		target = dir.normalized() * spd
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	hv = hv.move_toward(target, (accel if mag > 0.0 else decel) * delta)
	velocity.x = hv.x
	velocity.z = hv.z


func _on_swipe(dir: Vector2i) -> void:
	if dir.y < 0:
		_jump_queue = jump_buffer
	elif dir.y > 0:
		_try_slide()
	elif dir.x != 0:
		_try_dodge(dir.x)


func _try_slide() -> void:
	if state != State.MOVE or not is_on_floor():
		return
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	if hv.length() < 1.0:
		return
	state = State.SLIDE
	_state_t = slide_time
	_slide_dir = hv.normalized()
	speed_xz = maxf(hv.length() * slide_speed_mult, run_speed)
	_set_body_height(slide_height)
	_visual.scale = Vector3(1.0, slide_height / body_height, 1.0)
	slide_started.emit()


func _end_slide() -> void:
	state = State.MOVE
	_set_body_height(body_height)
	_visual.scale = Vector3.ONE


func _try_dodge(side: int) -> void:
	if state != State.MOVE or _dodge_cd > 0.0:
		return
	var yaw := camera_rig.global_rotation.y if camera_rig != null else 0.0
	_dodge_vec = Vector3(float(side), 0.0, 0.0).rotated(Vector3.UP, yaw)
	state = State.DODGE
	_state_t = dodge_time
	_dodge_cd = dodge_cooldown
	dodge_started.emit(side)


func _face_heading(delta: float) -> void:
	var hv := Vector2(velocity.x, velocity.z)
	if hv.length() < 0.5:
		return
	var want := atan2(-hv.x, -hv.y)
	_visual.rotation.y = lerp_angle(_visual.rotation.y, want, 1.0 - exp(-turn_speed * delta))


func _set_body_height(h: float) -> void:
	_capsule.radius = body_radius
	_capsule.height = maxf(h, body_radius * 2.0)
	_col.position.y = _capsule.height * 0.5


func state_name() -> String:
	return State.keys()[state]


## Placeholder only. Replace by putting a model under PlayerVisual (slot rule).
func _build_placeholder_visual() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.55, 0.2)
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = body_radius
	cap.height = body_height
	cap.radial_segments = 12
	cap.rings = 4
	body.mesh = cap
	body.material_override = mat
	body.position.y = body_height * 0.5
	_visual.add_child(body)
	var nose_mat := StandardMaterial3D.new()
	nose_mat.albedo_color = Color(0.95, 0.95, 0.95)
	var nose := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.18, 0.18, 0.3)
	nose.mesh = box
	nose.material_override = nose_mat
	nose.position = Vector3(0.0, body_height * 0.78, -body_radius - 0.12)
	_visual.add_child(nose)
