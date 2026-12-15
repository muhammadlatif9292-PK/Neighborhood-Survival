class_name Player
extends CharacterBody3D

enum GameplayMode { EXPLORATION, ESCAPE, COMBAT, HORROR }
enum LocomotionState { IDLE, MOVING, SPRINTING, AIRBORNE, VAULTING, SLIDING, DODGING, STAGGERED }
enum ActionIntent { JUMP, SLIDE, DODGE_LEFT, DODGE_RIGHT }

signal gameplay_mode_changed(old_mode: int, new_mode: int)
signal locomotion_state_changed(old_state: int, new_state: int)
signal jumped
signal landed(impact_speed: float)
signal slide_started
signal slide_ended
signal dodge_started(direction: int)
signal dodge_ended
signal staggered(duration: float)
signal stagger_ended
signal action_rejected(action: int, reason: StringName)
signal vault_started(plan_id: StringName)
signal vault_completed(plan_id: StringName)
signal vault_aborted(plan_id: StringName, reason: StringName)

const _PHYSICS_HZ := 60.0
const _VAULT_LANDING_NORMAL_MIN_Y := 0.7
const _VAULT_DEFAULT_ALLOWED_MODES := "ESCAPE,EXPLORATION"

const _PLAYER_DEFAULTS := {
	"run_speed": 5.5,
	"sprint_speed": 7.5,
	"accel": 28.0,
	"decel": 32.0,
	"air_accel": 10.0,
	"turn_rate": 12.0,
	"jump_velocity": 6.2,
	"gravity": 18.0,
	"coyote_time": 0.12,
	"jump_buffer_time": 0.12,
	"slide_speed": 8.5,
	"slide_duration": 0.55,
	"slide_cooldown": 0.45,
	"slide_min_speed": 3.0,
	"dodge_speed": 9.0,
	"dodge_duration": 0.28,
	"dodge_cooldown": 0.35,
	"stagger_default": 0.5,
	"stagger_drag": 8.0,
	"idle_speed_threshold": 0.3,
	"sprint_enter_intent": 0.85,
	"sprint_exit_intent": 0.75,
}

const _VAULT_DEFAULTS := {
	"duration_s": 0.60,
	"cooldown_s": 0.30,
}

const _MODE_DEFAULTS := {
	GameplayMode.EXPLORATION: {
		"speed_mult": 1.0,
		"sprint_enabled": true,
		"jump_enabled": true,
		"slide_enabled": true,
		"dodge_enabled": true,
	},
	GameplayMode.ESCAPE: {
		"speed_mult": 1.1,
		"sprint_enabled": true,
		"jump_enabled": true,
		"slide_enabled": true,
		"dodge_enabled": true,
	},
	GameplayMode.COMBAT: {
		"speed_mult": 0.85,
		"sprint_enabled": true,
		"jump_enabled": true,
		"slide_enabled": true,
		"dodge_enabled": true,
	},
	GameplayMode.HORROR: {
		"speed_mult": 0.6,
		"sprint_enabled": false,
		"jump_enabled": true,
		"slide_enabled": true,
		"dodge_enabled": true,
	},
}

var _gameplay_mode: int = GameplayMode.EXPLORATION
var _locomotion_state: int = LocomotionState.IDLE
var _move_intent: Vector2 = Vector2.ZERO
var _basis_yaw: float = 0.0
var _input_enabled: bool = true
var _constraint: MovementConstraint = null

var _sprint_latched: bool = false
var _was_on_floor: bool = false
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _just_jumped: bool = false

var _is_vaulting: bool = false
var _vault_plan: VaultPlan = null
var _vault_start_pos: Vector3 = Vector3.ZERO
var _vault_tick: int = 0
var _vault_total_ticks: int = 0
var _vault_cooldown_timer: float = 0.0
var _vault_last_horiz_vel: Vector3 = Vector3.ZERO

var _is_sliding: bool = false
var _slide_timer: float = 0.0
var _slide_cooldown_timer: float = 0.0
var _slide_dir: Vector3 = Vector3.FORWARD

var _is_dodging: bool = false
var _dodge_timer: float = 0.0
var _dodge_cooldown_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.RIGHT
var _dodge_sign: int = 1

var _is_staggering: bool = false
var _stagger_timer: float = 0.0

var _visual_root: Node3D = null
var _visual_body: MeshInstance3D = null
var _visual_mat: StandardMaterial3D = null


func _ready() -> void:
	_ensure_visual_nodes()


func set_gameplay_mode(mode: int) -> bool:
	if _is_vaulting:
		return false
	if not GameplayMode.values().has(mode):
		return false
	if mode == _gameplay_mode:
		return true
	var old_mode := _gameplay_mode
	_gameplay_mode = mode
	if not _get_mode_bool("sprint_enabled", true):
		_sprint_latched = false
	if _is_sliding and not _get_mode_bool("slide_enabled", true):
		_end_slide()
	if _is_dodging and not _get_mode_bool("dodge_enabled", true):
		_end_dodge()
	gameplay_mode_changed.emit(old_mode, _gameplay_mode)
	return true


func get_gameplay_mode() -> int:
	return _gameplay_mode


func set_move_intent(intent: Vector2, basis_yaw: float = 0.0) -> void:
	_move_intent = intent.limit_length(1.0)
	_basis_yaw = basis_yaw


func get_move_intent() -> Vector2:
	return _move_intent


func request_action(action: int) -> bool:
	if not _input_enabled:
		action_rejected.emit(action, &"input_disabled")
		return false
	if is_staggered():
		action_rejected.emit(action, &"staggered")
		return false
	if _is_vaulting:
		action_rejected.emit(action, &"vaulting")
		return false

	match action:
		ActionIntent.JUMP:
			return _try_jump()
		ActionIntent.SLIDE:
			return _try_slide()
		ActionIntent.DODGE_LEFT:
			return _try_dodge(-1, action)
		ActionIntent.DODGE_RIGHT:
			return _try_dodge(1, action)
		_:
			action_rejected.emit(action, &"unknown_action")
			return false


func begin_vault(plan: VaultPlan) -> bool:
	if plan == null:
		return false
	if _is_vaulting or is_staggered():
		return false
	if _vault_cooldown_timer > 0.0:
		return false
	if not is_grounded():
		return false
	if (
		_locomotion_state != LocomotionState.IDLE
		and _locomotion_state != LocomotionState.MOVING
		and _locomotion_state != LocomotionState.SPRINTING
	):
		return false
	if not _is_vault_mode_allowed():
		return false

	if _is_sliding:
		_end_slide()
	if _is_dodging:
		_end_dodge()

	_jump_buffer_timer = 0.0
	_coyote_timer = 0.0
	_just_jumped = false

	var dur_s := _get_vault_float("duration_s", 0.60)
	_vault_total_ticks = maxi(1, roundi(dur_s * _PHYSICS_HZ))
	_vault_tick = 0
	_vault_plan = plan
	_vault_start_pos = global_position if is_inside_tree() else position
	_vault_last_horiz_vel = Vector3(velocity.x, 0.0, velocity.z)
	_is_vaulting = true

	var fwd := _flat_unit(plan.forward, Vector3.FORWARD)
	rotation.y = atan2(-fwd.x, -fwd.z)

	vault_started.emit(plan.plan_id)
	return true


func is_vaulting() -> bool:
	return _is_vaulting


func try_vault() -> bool:
	return _is_vaulting


func set_movement_constraint(c: MovementConstraint) -> void:
	_constraint = c


func get_movement_constraint() -> MovementConstraint:
	return _constraint


func clear_movement_constraint() -> void:
	_constraint = null


func apply_stagger(duration: float = -1.0, impulse: Vector3 = Vector3.ZERO) -> bool:
	var dur := duration if duration > 0.0 else _get_player_float("stagger_default", 0.5)
	if dur <= 0.0:
		return false
	if _is_vaulting:
		_abort_vault(&"STAGGERED")
	if _is_sliding:
		_end_slide()
	if _is_dodging:
		_end_dodge()
	_jump_buffer_timer = 0.0
	_sprint_latched = false
	_is_staggering = true
	_stagger_timer = maxf(_stagger_timer, dur)
	velocity += impulse
	staggered.emit(dur)
	return true


func is_staggered() -> bool:
	return _is_staggering or _stagger_timer > 0.0


func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled
	if not _input_enabled:
		_move_intent = Vector2.ZERO
		_sprint_latched = false
		_jump_buffer_timer = 0.0


func get_locomotion_state() -> int:
	return _locomotion_state


func get_horizontal_velocity() -> Vector3:
	if _is_vaulting:
		return _vault_last_horiz_vel
	return Vector3(velocity.x, 0.0, velocity.z)


func get_speed_xz() -> float:
	var hv := get_horizontal_velocity()
	return Vector2(hv.x, hv.z).length()


func is_grounded() -> bool:
	if not is_inside_tree():
		return false
	return is_on_floor()


func teleport(pos: Vector3, yaw: float = 0.0) -> void:
	if _is_vaulting:
		_abort_vault(&"TELEPORTED")
	if is_inside_tree():
		global_position = pos
	else:
		position = pos
	rotation = Vector3(0.0, yaw, 0.0)
	velocity = Vector3.ZERO
	_jump_buffer_timer = 0.0
	_coyote_timer = 0.0
	_vault_cooldown_timer = 0.0
	_vault_last_horiz_vel = Vector3.ZERO
	_sprint_latched = false
	_just_jumped = false
	if _is_sliding:
		_end_slide()
	if _is_dodging:
		_end_dodge()
	if _is_staggering:
		_is_staggering = false
		_stagger_timer = 0.0
		stagger_ended.emit()


func _physics_process(delta: float) -> void:
	_tick_timers(delta)

	if _is_vaulting:
		_step_vault_motion(delta)
		var grounded_vault := is_grounded()
		_was_on_floor = grounded_vault
		_resolve_locomotion_state(grounded_vault)
		_step_visual_feedback(delta, grounded_vault)
		return

	var grounded_before := is_grounded()
	if grounded_before and not _just_jumped:
		_coyote_timer = _get_player_float("coyote_time", 0.12)
	_just_jumped = false

	if _jump_buffer_timer > 0.0 and not is_staggered() and not _is_vaulting:
		if _get_mode_bool("jump_enabled", true) and (grounded_before or _coyote_timer > 0.0):
			_execute_jump()

	var effective_intent := _move_intent if _input_enabled else Vector2.ZERO
	_update_sprint_latch(effective_intent)

	if _is_staggering:
		_step_stagger_motion(delta)
	elif _is_sliding:
		_step_slide_motion(delta)
	elif _is_dodging:
		_step_dodge_motion(delta)
	else:
		_step_standard_motion(delta, effective_intent, grounded_before)

	if not grounded_before or velocity.y > 0.0:
		velocity.y -= _get_player_float("gravity", 18.0) * delta

	var pre_land_vy := velocity.y
	if is_inside_tree():
		move_and_slide()
	_apply_lateral_bounds()

	var grounded_after := is_grounded()
	if grounded_after and not _was_on_floor:
		landed.emit(absf(pre_land_vy))
	_was_on_floor = grounded_after

	_resolve_locomotion_state(grounded_after)
	_step_visual_feedback(delta, grounded_after)


func _tick_timers(delta: float) -> void:
	if _coyote_timer > 0.0:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
	if _jump_buffer_timer > 0.0:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	if _slide_cooldown_timer > 0.0:
		_slide_cooldown_timer = maxf(0.0, _slide_cooldown_timer - delta)
	if _dodge_cooldown_timer > 0.0:
		_dodge_cooldown_timer = maxf(0.0, _dodge_cooldown_timer - delta)
	if _vault_cooldown_timer > 0.0:
		_vault_cooldown_timer = maxf(0.0, _vault_cooldown_timer - delta)

	if _is_staggering:
		_stagger_timer -= delta
		if _stagger_timer <= 0.0:
			_stagger_timer = 0.0
			_is_staggering = false
			stagger_ended.emit()

	if _is_sliding:
		_slide_timer -= delta
		if _slide_timer <= 0.0:
			_end_slide()

	if _is_dodging:
		_dodge_timer -= delta
		if _dodge_timer <= 0.0:
			_end_dodge()


func _step_vault_motion(delta: float) -> void:
	if _vault_plan == null:
		_abort_vault(&"INVALID_PLAN")
		return

	_vault_tick += 1
	var t := clampf(float(_vault_tick) / float(maxi(1, _vault_total_ticks)), 0.0, 1.0)
	var desired_xz_x := lerpf(_vault_start_pos.x, _vault_plan.end_pos.x, t)
	var desired_xz_z := lerpf(_vault_start_pos.z, _vault_plan.end_pos.z, t)
	var baseline := 0.5 * (_vault_start_pos.y + _vault_plan.end_pos.y)
	var h := maxf(0.0, _vault_plan.apex_pos.y - baseline)
	var desired_y := lerpf(_vault_start_pos.y, _vault_plan.end_pos.y, t) + 4.0 * h * t * (1.0 - t)
	var desired := Vector3(desired_xz_x, desired_y, desired_xz_z)

	var before_pos := global_position if is_inside_tree() else position
	var motion := desired - before_pos

	if is_inside_tree():
		var col := move_and_collide(motion, false, 0.01, true, 4)
		if col != null:
			if _vault_tick >= _vault_total_ticks and col.get_normal().y > _VAULT_LANDING_NORMAL_MIN_Y:
				var rem := col.get_remainder().slide(col.get_normal())
				if rem.length_squared() > 0.000001:
					move_and_collide(rem, false, 0.01, true, 4)
			else:
				_abort_vault(&"COLLIDED")
				return
	else:
		position = desired

	var after_pos := global_position if is_inside_tree() else position
	var inv_dt := 1.0 / maxf(delta, 0.0001)
	_vault_last_horiz_vel = Vector3(after_pos.x - before_pos.x, 0.0, after_pos.z - before_pos.z) * inv_dt
	velocity = Vector3(_vault_last_horiz_vel.x, (after_pos.y - before_pos.y) * inv_dt, _vault_last_horiz_vel.z)

	if _vault_tick >= _vault_total_ticks:
		_complete_vault()


func _complete_vault() -> void:
	var plan := _vault_plan
	var pid: StringName = plan.plan_id if plan != null else &""
	var fwd := _flat_unit(plan.forward if plan != null else Vector3.FORWARD, Vector3.FORWARD)
	var exit_speed := plan.speed_out_mps if plan != null else 0.0
	if _constraint != null and _constraint.lock_heading:
		exit_speed = clampf(exit_speed, 0.0, _constraint.forward_speed)

	_is_vaulting = false
	_vault_plan = null
	_vault_tick = 0
	_vault_total_ticks = 0
	_vault_cooldown_timer = _get_vault_float("cooldown_s", 0.30)
	_vault_last_horiz_vel = Vector3.ZERO

	velocity = Vector3(fwd.x * exit_speed, 0.0, fwd.z * exit_speed)
	if is_inside_tree():
		apply_floor_snap()
	vault_completed.emit(pid)


func _abort_vault(reason: StringName) -> void:
	if not _is_vaulting:
		return
	var pid: StringName = _vault_plan.plan_id if _vault_plan != null else &""
	_is_vaulting = false
	_vault_plan = null
	_vault_tick = 0
	_vault_total_ticks = 0
	_vault_cooldown_timer = _get_vault_float("cooldown_s", 0.30)
	_vault_last_horiz_vel = Vector3.ZERO
	vault_aborted.emit(pid, reason)


func _update_sprint_latch(intent: Vector2) -> void:
	var sprint_enabled := _get_mode_bool("sprint_enabled", true)
	if not sprint_enabled or not _input_enabled or _is_staggering:
		_sprint_latched = false
		return
	var intent_len := intent.length()
	var enter_t := _get_player_float("sprint_enter_intent", 0.85)
	var exit_t := _get_player_float("sprint_exit_intent", 0.75)
	if _sprint_latched:
		if intent_len < exit_t:
			_sprint_latched = false
	else:
		if intent_len >= enter_t:
			_sprint_latched = true


func _step_stagger_motion(delta: float) -> void:
	var drag := _get_player_float("stagger_drag", 8.0)
	var horiz := get_horizontal_velocity()
	var new_horiz := horiz.move_toward(Vector3.ZERO, drag * delta)
	velocity.x = new_horiz.x
	velocity.z = new_horiz.z


func _step_slide_motion(_delta: float) -> void:
	var slide_spd := _get_player_float("slide_speed", 8.5)
	if _constraint != null and _constraint.lock_heading:
		var fwd := _flat_unit(_constraint.forward_axis, Vector3.FORWARD)
		var lat := _flat_unit(_constraint.lateral_axis, Vector3.RIGHT)
		var eff_x := _move_intent.x if _input_enabled else 0.0
		var v := fwd * maxf(slide_spd, _constraint.forward_speed) + lat * (eff_x * _constraint.lateral_speed * 0.5)
		velocity.x = v.x
		velocity.z = v.z
	else:
		velocity.x = _slide_dir.x * slide_spd
		velocity.z = _slide_dir.z * slide_spd


func _step_dodge_motion(_delta: float) -> void:
	var dodge_spd := _get_player_float("dodge_speed", 9.0)
	if _constraint != null and _constraint.lock_heading:
		var fwd := _flat_unit(_constraint.forward_axis, Vector3.FORWARD)
		var v := fwd * _constraint.forward_speed + _dodge_dir * dodge_spd
		velocity.x = v.x
		velocity.z = v.z
	else:
		velocity.x = _dodge_dir.x * dodge_spd
		velocity.z = _dodge_dir.z * dodge_spd


func _step_standard_motion(delta: float, intent: Vector2, grounded: bool) -> void:
	var horiz := get_horizontal_velocity()
	var accel := _get_player_float("accel", 28.0) if grounded else _get_player_float("air_accel", 10.0)
	var decel := _get_player_float("decel", 32.0) if grounded else _get_player_float("air_accel", 10.0)
	var turn_rate := _get_player_float("turn_rate", 12.0)

	if _constraint != null and _constraint.lock_heading:
		var fwd := _flat_unit(_constraint.forward_axis, Vector3.FORWARD)
		var lat := _flat_unit(_constraint.lateral_axis, Vector3.RIGHT)
		var target_xz := fwd * _constraint.forward_speed + lat * (intent.x * _constraint.lateral_speed)
		var new_horiz := horiz.move_toward(target_xz, accel * delta)
		velocity.x = new_horiz.x
		velocity.z = new_horiz.z
		_rotate_toward_dir(fwd, turn_rate, delta)
		return

	var intent_len := intent.length()
	var wish_dir := Vector3.ZERO
	if intent_len > 0.001:
		var local_dir := Vector3(intent.x, 0.0, intent.y).normalized()
		wish_dir = (Basis(Vector3.UP, _basis_yaw) * local_dir).normalized()

	var speed_mult := _get_mode_float("speed_mult", 1.0)
	var base_speed := _get_player_float("sprint_speed", 7.5) if _sprint_latched else _get_player_float("run_speed", 5.5)
	var target_vel := wish_dir * (base_speed * speed_mult * intent_len)
	var rate := accel if intent_len > 0.001 else decel
	var next_horiz := horiz.move_toward(target_vel, rate * delta)
	velocity.x = next_horiz.x
	velocity.z = next_horiz.z

	if wish_dir.length_squared() > 0.0001:
		_rotate_toward_dir(wish_dir, turn_rate, delta)


func _rotate_toward_dir(dir: Vector3, turn_rate: float, delta: float) -> void:
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(turn_rate * delta, 0.0, 1.0))


func _apply_lateral_bounds() -> void:
	if _is_vaulting:
		return
	if _constraint == null or not _constraint.use_lateral_bounds:
		return
	var lat := _flat_unit(_constraint.lateral_axis, Vector3.RIGHT)
	var pos := global_position if is_inside_tree() else position
	var rel := pos - _constraint.path_origin
	var lat_disp := rel.dot(lat)
	var clamped := clampf(lat_disp, _constraint.lateral_min, _constraint.lateral_max)
	var correction := clamped - lat_disp
	if absf(correction) > 0.00001:
		var next_pos := pos + lat * correction
		if is_inside_tree():
			global_position = next_pos
		else:
			position = next_pos
		var lat_vel := velocity.dot(lat)
		if (correction > 0.0 and lat_vel < 0.0) or (correction < 0.0 and lat_vel > 0.0):
			velocity -= lat * lat_vel


func _resolve_locomotion_state(grounded: bool) -> void:
	var next_state := LocomotionState.IDLE
	var speed_xz := get_speed_xz()
	var idle_thresh := _get_player_float("idle_speed_threshold", 0.3)
	var run_spd := _get_player_float("run_speed", 5.5)
	var speed_mult := _get_mode_float("speed_mult", 1.0)
	var sprint_enabled := _get_mode_bool("sprint_enabled", true)

	if _is_staggering:
		next_state = LocomotionState.STAGGERED
	elif _is_vaulting:
		next_state = LocomotionState.VAULTING
	elif _is_sliding:
		next_state = LocomotionState.SLIDING
	elif _is_dodging:
		next_state = LocomotionState.DODGING
	elif not grounded:
		next_state = LocomotionState.AIRBORNE
	elif sprint_enabled and _sprint_latched and speed_xz >= 0.9 * run_spd * speed_mult:
		next_state = LocomotionState.SPRINTING
	elif speed_xz >= idle_thresh:
		next_state = LocomotionState.MOVING
	else:
		next_state = LocomotionState.IDLE

	if next_state != _locomotion_state:
		var old_state := _locomotion_state
		_locomotion_state = next_state
		locomotion_state_changed.emit(old_state, _locomotion_state)


func _ensure_visual_nodes() -> void:
	if _visual_root == null:
		_visual_root = get_node_or_null("PlayerVisual") as Node3D
	if _visual_mat == null and _visual_root != null:
		var body_mesh := _visual_root.get_node_or_null("BodyMesh") as MeshInstance3D
		if body_mesh != null:
			_visual_body = body_mesh
			var existing := body_mesh.get_surface_override_material(0)
			if existing is StandardMaterial3D:
				_visual_mat = (existing as StandardMaterial3D).duplicate() as StandardMaterial3D
			else:
				_visual_mat = StandardMaterial3D.new()
			body_mesh.set_surface_override_material(0, _visual_mat)


func _step_visual_feedback(delta: float, grounded: bool) -> void:
	_ensure_visual_nodes()
	if _visual_root == null:
		return

	var target_scale := Vector3.ONE
	var target_rot := Vector3.ZERO
	var target_color := Color(0.26, 0.56, 0.86, 1.0)
	var rate := 12.0

	if _is_staggering:
		target_scale = Vector3(1.06, 0.86, 1.06)
		target_rot = Vector3(-0.26, 0.0, 0.0)
		target_color = Color(0.94, 0.25, 0.25, 1.0)
		rate = 14.0
	elif _is_vaulting:
		target_scale = Vector3(1.04, 0.76, 1.04)
		target_rot = Vector3(-0.42, 0.0, 0.0)
		target_color = Color(0.35, 0.90, 0.48, 1.0)
		rate = 20.0
	elif _is_sliding:
		target_scale = Vector3(1.18, 0.48, 1.18)
		target_rot = Vector3(0.55, 0.0, 0.0)
		target_color = Color(0.20, 0.88, 0.96, 1.0)
		rate = 18.0
	elif _is_dodging:
		target_scale = Vector3(0.92, 0.90, 0.92)
		target_rot = Vector3(0.0, 0.0, -0.32 * float(_dodge_sign))
		target_color = Color(0.96, 0.72, 0.20, 1.0)
		rate = 20.0
	elif not grounded:
		target_scale = Vector3(0.92, 1.12, 0.92)
		target_rot = Vector3(-0.08, 0.0, 0.0)
	elif _locomotion_state == LocomotionState.SPRINTING:
		target_rot = Vector3(-0.14, 0.0, 0.0)

	var alpha := clampf(1.0 - exp(-rate * maxf(delta, 0.0)), 0.0, 1.0)
	_visual_root.scale = _visual_root.scale.lerp(target_scale, alpha)
	_visual_root.rotation = _visual_root.rotation.lerp(target_rot, alpha)
	if _visual_mat != null:
		_visual_mat.albedo_color = _visual_mat.albedo_color.lerp(target_color, alpha)


func _try_jump() -> bool:
	if not _get_mode_bool("jump_enabled", true):
		action_rejected.emit(ActionIntent.JUMP, &"mode_disabled")
		return false
	if is_grounded() or _coyote_timer > 0.0:
		_execute_jump()
		return true
	_jump_buffer_timer = _get_player_float("jump_buffer_time", 0.12)
	return true


func _execute_jump() -> void:
	if _is_sliding:
		_end_slide()
	if _is_dodging:
		_end_dodge()
	velocity.y = _get_player_float("jump_velocity", 6.2)
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_just_jumped = true
	jumped.emit()


func _try_slide() -> bool:
	if not _get_mode_bool("slide_enabled", true):
		action_rejected.emit(ActionIntent.SLIDE, &"mode_disabled")
		return false
	if _is_sliding:
		action_rejected.emit(ActionIntent.SLIDE, &"already_sliding")
		return false
	if _is_dodging:
		action_rejected.emit(ActionIntent.SLIDE, &"dodging")
		return false
	if _slide_cooldown_timer > 0.0:
		action_rejected.emit(ActionIntent.SLIDE, &"cooldown")
		return false
	if not is_grounded():
		action_rejected.emit(ActionIntent.SLIDE, &"airborne")
		return false
	var min_spd := _get_player_float("slide_min_speed", 3.0)
	if get_speed_xz() < min_spd:
		action_rejected.emit(ActionIntent.SLIDE, &"speed_too_low")
		return false

	var horiz := get_horizontal_velocity()
	if horiz.length_squared() > 0.0001:
		_slide_dir = horiz.normalized()
	else:
		_slide_dir = -global_transform.basis.z.normalized() if is_inside_tree() else Vector3.FORWARD
	_is_sliding = true
	_slide_timer = _get_player_float("slide_duration", 0.55)
	var slide_spd := _get_player_float("slide_speed", 8.5)
	velocity.x = _slide_dir.x * slide_spd
	velocity.z = _slide_dir.z * slide_spd
	slide_started.emit()
	return true


func _end_slide() -> void:
	if not _is_sliding:
		return
	_is_sliding = false
	_slide_timer = 0.0
	_slide_cooldown_timer = _get_player_float("slide_cooldown", 0.45)
	slide_ended.emit()


func _try_dodge(dir_sign: int, action: int) -> bool:
	if not _get_mode_bool("dodge_enabled", true):
		action_rejected.emit(action, &"mode_disabled")
		return false
	if _is_dodging:
		action_rejected.emit(action, &"already_dodging")
		return false
	if _is_sliding:
		action_rejected.emit(action, &"sliding")
		return false
	if _dodge_cooldown_timer > 0.0:
		action_rejected.emit(action, &"cooldown")
		return false

	_dodge_sign = 1 if dir_sign >= 0 else -1
	if _constraint != null and _constraint.lock_heading:
		_dodge_dir = _flat_unit(_constraint.lateral_axis, Vector3.RIGHT) * float(dir_sign)
	else:
		_dodge_dir = (Basis(Vector3.UP, _basis_yaw) * Vector3(float(dir_sign), 0.0, 0.0)).normalized()

	_is_dodging = true
	_dodge_timer = _get_player_float("dodge_duration", 0.28)
	var dodge_spd := _get_player_float("dodge_speed", 9.0)
	if _constraint != null and _constraint.lock_heading:
		var fwd := _flat_unit(_constraint.forward_axis, Vector3.FORWARD)
		var v := fwd * _constraint.forward_speed + _dodge_dir * dodge_spd
		velocity.x = v.x
		velocity.z = v.z
	else:
		velocity.x = _dodge_dir.x * dodge_spd
		velocity.z = _dodge_dir.z * dodge_spd
	dodge_started.emit(dir_sign)
	return true


func _end_dodge() -> void:
	if not _is_dodging:
		return
	_is_dodging = false
	_dodge_timer = 0.0
	_dodge_cooldown_timer = _get_player_float("dodge_cooldown", 0.35)
	dodge_ended.emit()


func _is_vault_mode_allowed() -> bool:
	var allowed_csv := _get_vault_str("allowed_modes", _VAULT_DEFAULT_ALLOWED_MODES)
	var current_name := _mode_key(_gameplay_mode).to_upper()
	var parts := allowed_csv.split(",", false)
	for part in parts:
		if part.strip_edges().to_upper() == current_name:
			return true
	return false


func _flat_unit(v: Vector3, fallback: Vector3) -> Vector3:
	var flat := Vector3(v.x, 0.0, v.z)
	if flat.length_squared() < 0.0001:
		return fallback
	return flat.normalized()


func _mode_key(mode: int) -> String:
	var keys := GameplayMode.keys()
	if mode >= 0 and mode < keys.size():
		return str(keys[mode]).to_lower()
	return str(keys[0]).to_lower()


func _get_tuning() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/Tuning")


func _get_player_float(field: String, fallback: float) -> float:
	var def_val := float(_PLAYER_DEFAULTS.get(field, fallback))
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", "player." + field, def_val))
	return def_val


func _get_vault_float(field: String, fallback: float) -> float:
	var def_val := float(_VAULT_DEFAULTS.get(field, fallback))
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", "vault." + field, def_val))
	return def_val


func _get_vault_str(field: String, fallback: String) -> String:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_str"):
		return str(tuning.call("get_str", "vault." + field, fallback))
	return fallback


func _get_mode_float(field: String, fallback: float) -> float:
	var mode_dict: Dictionary = _MODE_DEFAULTS.get(_gameplay_mode, {}) as Dictionary
	var def_val := float(mode_dict.get(field, fallback))
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", "modes.%s.%s" % [_mode_key(_gameplay_mode), field], def_val))
	return def_val


func _get_mode_bool(field: String, fallback: bool) -> bool:
	var mode_dict: Dictionary = _MODE_DEFAULTS.get(_gameplay_mode, {}) as Dictionary
	var def_val := bool(mode_dict.get(field, fallback))
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_bool"):
		return bool(tuning.call("get_bool", "modes.%s.%s" % [_mode_key(_gameplay_mode), field], def_val))
	return def_val
