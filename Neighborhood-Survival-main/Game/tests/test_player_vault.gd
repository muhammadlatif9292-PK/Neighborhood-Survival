extends SceneTree

const TEST_SPEEDS: Array[float] = [4.0, 6.0, 8.0, 10.0, 11.0]
const REPEATS_PER_SPEED := 10
const OBSTACLE_HEIGHT_M := 0.80
const OBSTACLE_THICKNESS_M := 0.50
const OBSTACLE_WIDTH_M := 6.0
const OBSTACLE_FRONT_Z := -10.0
const OBSTACLE_FAR_Z := -10.50
const EXPECTED_VAULT_TICKS := 36
const END_POS_TOL_M := 0.05
const MIN_CLEARANCE_M := 0.10
const POST_VAULT_SPEED_TOL := 0.10
const POST_VAULT_SETTLE_TICKS := 6

var _passed: int = 0
var _failed: int = 0

var _player_script = null
var _player_scene = null
var _constraint_script = null
var _vault_layers_script = null
var _vault_obstacle_script = null
var _vault_profile_script = null
var _vault_query_script = null
var _vault_sensor_script = null


func _init() -> void:
	call_deferred("_run_all")


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("PASS: %s" % label)
	else:
		_failed += 1
		if detail.is_empty():
			print("FAIL: %s" % label)
		else:
			print("FAIL: %s (%s)" % [label, detail])


func _pump_process(frames: int) -> void:
	for _i in range(frames):
		await process_frame


func _run_all() -> void:
	await _pump_process(2)

	_player_script = load("res://scripts/player.gd")
	_player_scene = load("res://scenes/player.tscn")
	_constraint_script = load("res://resources/movement_constraint.gd")
	_vault_layers_script = load("res://scripts/vault/vault_layers.gd")
	_vault_obstacle_script = load("res://scripts/vault/vault_obstacle.gd")
	_vault_profile_script = load("res://resources/vault_obstacle_profile.gd")
	_vault_query_script = load("res://scripts/vault/vault_query.gd")
	_vault_sensor_script = load("res://scripts/vault/vault_sensor.gd")

	var tuning: Node = root.get_node_or_null("Tuning")
	var owns_tuning := false
	if tuning == null:
		var tuning_script = load("res://scripts/tuning.gd")
		tuning = tuning_script.new()
		tuning.call("reload")
		owns_tuning = true

	var expected_ticks := EXPECTED_VAULT_TICKS
	if tuning != null and tuning.has_method("get_float"):
		var dur_s := float(tuning.call("get_float", "vault.duration_s", 0.60))
		expected_ticks = maxi(1, roundi(dur_s * 60.0))

	_check(expected_ticks == 36, "S3_0_default_vault_ticks_is_36", "ticks=%d" % expected_ticks)

	var host := Node3D.new()
	host.name = "S3VaultTestHost"
	root.add_child(host)

	var world_layer: int = int(_vault_layers_script.get("WORLD"))
	var player_layer: int = int(_vault_layers_script.get("PLAYER"))
	var vaultable_layer: int = int(_vault_layers_script.get("VAULTABLE"))

	# Arena floor (y = 0.0 top surface)
	_add_static_box(
		host,
		"Floor",
		Vector3(0.0, -0.5, -10.0),
		Vector3(24.0, 1.0, 60.0),
		world_layer
	)

	# Vaultable barrier: 0.80m tall x 0.50m thick, front face at z = -10.0, far face at z = -10.50
	var obs_body := _add_static_box(
		host,
		"VaultBarrier",
		Vector3(0.0, OBSTACLE_HEIGHT_M * 0.5, OBSTACLE_FRONT_Z - OBSTACLE_THICKNESS_M * 0.5),
		Vector3(OBSTACLE_WIDTH_M, OBSTACLE_HEIGHT_M, OBSTACLE_THICKNESS_M),
		world_layer | vaultable_layer
	)
	var obs_profile = _vault_profile_script.new()
	obs_profile.set("profile_id", &"s3_barrier_080")
	obs_profile.set("vaultable", true)
	obs_profile.set("top_height_m", OBSTACLE_HEIGHT_M)
	obs_profile.set("thickness_m", OBSTACLE_THICKNESS_M)
	obs_profile.set("max_approach_angle_deg", 25.0)
	var obs_comp = _vault_obstacle_script.new()
	obs_comp.name = "VaultObstacle"
	obs_comp.set("profile", obs_profile)
	obs_body.add_child(obs_comp)

	var player: CharacterBody3D = _player_scene.instantiate() as CharacterBody3D
	player.name = "TestPlayer"
	player.collision_layer = player_layer
	player.collision_mask = world_layer | vaultable_layer
	host.add_child(player)

	var sensor: Node3D = _vault_sensor_script.new() as Node3D
	sensor.name = "VaultSensor"
	host.add_child(sensor)

	await physics_frame
	await physics_frame

	var mode_escape: int = int(_player_script.GameplayMode.ESCAPE)
	var mode_horror: int = int(_player_script.GameplayMode.HORROR)
	var state_vaulting: int = int(_player_script.LocomotionState.VAULTING)
	var state_staggered: int = int(_player_script.LocomotionState.STAGGERED)
	var action_jump: int = int(_player_script.ActionIntent.JUMP)

	# =========================================================================
	# S3.1 - S3.5: 50 vaults (5 speeds x 10 repeats)
	# =========================================================================
	var total_vaults_run := 0
	var all_triggered := true
	var trigger_fail_detail := ""
	var all_exact_36_ticks := true
	var tick_fail_detail := ""
	var max_end_pos_err := 0.0
	var max_repeat_spread := 0.0
	var worst_min_clearance := 999.0
	var total_aborts := 0
	var total_tunnel_events := 0
	var all_state_transitions_ok := true
	var state_fail_detail := ""
	var all_constraints_intact := true
	var constraint_fail_detail := ""
	var max_post_speed_err := 0.0
	var action_reject_ok := true
	var mode_lock_ok := true

	var sim_time_s := 1.0

	for spd in TEST_SPEEDS:
		var repeat_end_positions: Array[Vector3] = []
		for rep in range(REPEATS_PER_SPEED):
			var c = _constraint_script.new()
			c.lock_heading = true
			c.use_lateral_bounds = true
			c.forward_axis = Vector3.FORWARD
			c.forward_speed = spd
			c.lateral_axis = Vector3.RIGHT
			c.lateral_speed = 5.0
			c.lateral_min = -7.0
			c.lateral_max = 7.0
			var orig_origin := Vector3(0.0, 0.0, -4.5)
			c.path_origin = orig_origin

			player.call("set_gameplay_mode", mode_escape)
			player.call("set_movement_constraint", c)
			player.call("set_move_intent", Vector2.ZERO, 0.0)
			player.call("teleport", Vector3(0.0, 0.0, -4.5), 0.0)
			await physics_frame
			await physics_frame

			var counters := {
				"enter_vault": 0,
				"exit_vault": 0,
				"started": 0,
				"completed": 0,
				"aborted": 0,
				"rejected_vaulting": false,
			}
			var on_state_changed := func(old_s: int, new_s: int) -> void:
				if new_s == state_vaulting:
					counters["enter_vault"] = int(counters["enter_vault"]) + 1
				if old_s == state_vaulting:
					counters["exit_vault"] = int(counters["exit_vault"]) + 1
			var on_started := func(_pid: StringName) -> void:
				counters["started"] = int(counters["started"]) + 1
			var on_completed := func(_pid: StringName) -> void:
				counters["completed"] = int(counters["completed"]) + 1
			var on_aborted := func(_pid: StringName, _reason: StringName) -> void:
				counters["aborted"] = int(counters["aborted"]) + 1
			var on_rejected := func(_act: int, reason: StringName) -> void:
				if reason == &"vaulting":
					counters["rejected_vaulting"] = true

			player.connect("locomotion_state_changed", on_state_changed)
			player.connect("vault_started", on_started)
			player.connect("vault_completed", on_completed)
			player.connect("vault_aborted", on_aborted)
			player.connect("action_rejected", on_rejected)

			var plan = null
			var approach_ticks := 0
			while approach_ticks < 240:
				await physics_frame
				sim_time_s += 1.0 / 60.0
				approach_ticks += 1
				var q = _vault_query_script.call(
					"make",
					player.global_position,
					Vector3.FORWARD,
					float(player.call("get_speed_xz")),
					bool(player.call("is_grounded")),
					sim_time_s
				)
				var cand = sensor.call("query", q)
				if cand != null and bool(cand.get("valid")):
					plan = cand.call("to_plan", 0.60, float(player.call("get_speed_xz")))
					var began := bool(player.call("begin_vault", plan))
					if not began:
						all_triggered = false
						trigger_fail_detail = "spd=%.1f rep=%d begin_vault=false" % [spd, rep]
					break

			if plan == null or not bool(player.call("is_vaulting")):
				all_triggered = false
				if trigger_fail_detail.is_empty():
					trigger_fail_detail = "spd=%.1f rep=%d sensor_never_valid" % [spd, rep]
				player.disconnect("locomotion_state_changed", on_state_changed)
				player.disconnect("vault_started", on_started)
				player.disconnect("vault_completed", on_completed)
				player.disconnect("vault_aborted", on_aborted)
				player.disconnect("action_rejected", on_rejected)
				continue

			total_vaults_run += 1
			var vault_ticks := 0
			var rep_min_clearance := 999.0
			var tested_mid_guards := false

			while bool(player.call("is_vaulting")) and vault_ticks < 120:
				await physics_frame
				sim_time_s += 1.0 / 60.0
				vault_ticks += 1

				var pos := player.global_position
				if pos.y < -0.05:
					total_tunnel_events += 1
				if pos.z <= OBSTACLE_FRONT_Z and pos.z >= OBSTACLE_FAR_Z:
					var clr := pos.y - OBSTACLE_HEIGHT_M
					if clr < rep_min_clearance:
						rep_min_clearance = clr

				if not tested_mid_guards and vault_ticks == 5:
					tested_mid_guards = true
					if bool(player.call("set_gameplay_mode", mode_horror)):
						mode_lock_ok = false
					if bool(player.call("request_action", action_jump)):
						action_reject_ok = false

			if vault_ticks != expected_ticks:
				all_exact_36_ticks = false
				if tick_fail_detail.is_empty():
					tick_fail_detail = "spd=%.1f rep=%d ticks=%d!=%d" % [spd, rep, vault_ticks, expected_ticks]

			var end_pos := player.global_position
			var plan_end: Vector3 = plan.get("end_pos")
			var end_err := end_pos.distance_to(plan_end)
			if end_err > max_end_pos_err:
				max_end_pos_err = end_err
			repeat_end_positions.append(end_pos)

			if rep_min_clearance < worst_min_clearance:
				worst_min_clearance = rep_min_clearance

			total_aborts += int(counters["aborted"])
			if not bool(counters["rejected_vaulting"]):
				action_reject_ok = false

			if int(counters["enter_vault"]) != 1 or int(counters["exit_vault"]) != 1 or int(counters["started"]) != 1 or int(counters["completed"]) != 1:
				all_state_transitions_ok = false
				if state_fail_detail.is_empty():
					state_fail_detail = "spd=%.1f rep=%d enter=%d exit=%d started=%d completed=%d" % [
						spd, rep,
						int(counters["enter_vault"]),
						int(counters["exit_vault"]),
						int(counters["started"]),
						int(counters["completed"]),
					]

			var post_c = player.call("get_movement_constraint")
			if post_c != c or not (c.path_origin as Vector3).is_equal_approx(orig_origin):
				all_constraints_intact = false
				constraint_fail_detail = "spd=%.1f rep=%d same=%s origin=%s" % [spd, rep, str(post_c == c), str(c.path_origin)]

			# Verify horizontal speed matches forward_speed +/- 0.1 within 0.1s (6 ticks)
			for _t in range(POST_VAULT_SETTLE_TICKS):
				await physics_frame
				sim_time_s += 1.0 / 60.0
			var post_speed := float(player.call("get_speed_xz"))
			var post_err := absf(post_speed - spd)
			if post_err > max_post_speed_err:
				max_post_speed_err = post_err

			player.disconnect("locomotion_state_changed", on_state_changed)
			player.disconnect("vault_started", on_started)
			player.disconnect("vault_completed", on_completed)
			player.disconnect("vault_aborted", on_aborted)
			player.disconnect("action_rejected", on_rejected)

		for i in range(repeat_end_positions.size()):
			for j in range(i + 1, repeat_end_positions.size()):
				var spread := repeat_end_positions[i].distance_to(repeat_end_positions[j])
				if spread > max_repeat_spread:
					max_repeat_spread = spread

	_check(
		total_vaults_run == 50 and all_triggered,
		"S3_1_50_vaults_triggered_across_5_speeds",
		"run=%d detail=%s" % [total_vaults_run, trigger_fail_detail]
	)
	_check(
		all_exact_36_ticks,
		"S3_2_every_vault_exact_36_physics_ticks",
		tick_fail_detail
	)

	# S3.2b: 30fps vs 60fps render cap independence
	var fps_prev := Engine.get_max_fps()
	var res_30 := await _run_single_vault_at_fps(player, sensor, mode_escape, 6.0, 30)
	var res_60 := await _run_single_vault_at_fps(player, sensor, mode_escape, 6.0, 60)
	Engine.set_max_fps(fps_prev)
	var fps_pos_diff: float = (res_30["end_pos"] as Vector3).distance_to(res_60["end_pos"] as Vector3)
	_check(
		int(res_30["ticks"]) == expected_ticks
		and int(res_60["ticks"]) == expected_ticks
		and fps_pos_diff <= END_POS_TOL_M,
		"S3_2_30fps_vs_60fps_tick_and_endpoint_identical",
		"t30=%d t60=%d diff=%.5fm" % [int(res_30["ticks"]), int(res_60["ticks"]), fps_pos_diff]
	)

	_check(
		max_end_pos_err <= END_POS_TOL_M,
		"S3_3_final_pos_within_0_05m_of_plan_end",
		"max_err=%.5fm" % max_end_pos_err
	)
	_check(
		max_repeat_spread <= END_POS_TOL_M,
		"S3_3_repeat_spread_within_0_05m_across_10_repeats",
		"max_spread=%.5fm" % max_repeat_spread
	)
	_check(
		worst_min_clearance >= MIN_CLEARANCE_M and worst_min_clearance < 10.0,
		"S3_4_min_capsule_bottom_clearance_ge_0_10m",
		"min_clearance=%.4fm" % worst_min_clearance
	)
	_check(
		total_aborts == 0 and total_tunnel_events == 0,
		"S3_4_zero_aborts_and_zero_tunneling",
		"aborts=%d tunnel=%d" % [total_aborts, total_tunnel_events]
	)
	_check(
		all_state_transitions_ok and action_reject_ok and mode_lock_ok,
		"S3_5_exact_1_in_1_out_vaulting_and_mid_vault_locks",
		state_fail_detail
	)
	_check(
		all_constraints_intact,
		"S3_5_movement_constraint_identical_instance_and_origin",
		constraint_fail_detail
	)
	_check(
		max_post_speed_err <= POST_VAULT_SPEED_TOL,
		"S3_5_post_vault_speed_within_forward_speed_tol",
		"max_err=%.4fm/s" % max_post_speed_err
	)

	# =========================================================================
	# S3.7: Stagger at tick 10 aborts vault, restores constraint, recovers cleanly
	# =========================================================================
	var c_stag = _constraint_script.new()
	c_stag.lock_heading = true
	c_stag.use_lateral_bounds = true
	c_stag.forward_axis = Vector3.FORWARD
	c_stag.forward_speed = 6.0
	c_stag.lateral_axis = Vector3.RIGHT
	c_stag.lateral_speed = 5.0
	c_stag.lateral_min = -7.0
	c_stag.lateral_max = 7.0
	var stag_origin := Vector3(1.25, 0.0, -4.5)
	c_stag.path_origin = stag_origin

	player.call("set_gameplay_mode", mode_escape)
	player.call("set_movement_constraint", c_stag)
	player.call("set_move_intent", Vector2.ZERO, 0.0)
	player.call("teleport", Vector3(1.25, 0.0, -4.5), 0.0)
	await physics_frame
	await physics_frame

	var stag_abort_info := { "count": 0, "plan_id": &"", "reason": &"" }
	var on_stag_aborted := func(pid: StringName, reason: StringName) -> void:
		stag_abort_info["count"] = int(stag_abort_info["count"]) + 1
		stag_abort_info["plan_id"] = pid
		stag_abort_info["reason"] = reason
	player.connect("vault_aborted", on_stag_aborted)

	var stag_plan = null
	for _a in range(240):
		await physics_frame
		sim_time_s += 1.0 / 60.0
		var q_s = _vault_query_script.call(
			"make",
			player.global_position,
			Vector3.FORWARD,
			float(player.call("get_speed_xz")),
			bool(player.call("is_grounded")),
			sim_time_s
		)
		var cand_s = sensor.call("query", q_s)
		if cand_s != null and bool(cand_s.get("valid")):
			stag_plan = cand_s.call("to_plan", 0.60, float(player.call("get_speed_xz")))
			player.call("begin_vault", stag_plan)
			break

	var stag_began := stag_plan != null and bool(player.call("is_vaulting"))
	for _tk in range(10):
		await physics_frame
		sim_time_s += 1.0 / 60.0

	var was_vaulting_at_10 := bool(player.call("is_vaulting"))
	var stag_applied := bool(player.call("apply_stagger", 0.35, Vector3.ZERO))
	await physics_frame

	var post_stag_c = player.call("get_movement_constraint")
	var aborted_correctly: bool = (
		stag_began
		and was_vaulting_at_10
		and stag_applied
		and int(stag_abort_info["count"]) == 1
		and stag_abort_info["plan_id"] == stag_plan.get("plan_id")
		and stag_abort_info["reason"] == &"STAGGERED"
		and not bool(player.call("is_vaulting"))
		and bool(player.call("is_staggered"))
		and int(player.call("get_locomotion_state")) == state_staggered
	)
	_check(
		aborted_correctly,
		"S3_7_stagger_at_tick_10_emits_vault_aborted_STAGGERED",
		"cnt=%d reason=%s state=%d" % [int(stag_abort_info["count"]), String(stag_abort_info["reason"]), int(player.call("get_locomotion_state"))]
	)
	_check(
		post_stag_c == c_stag and (c_stag.path_origin as Vector3).is_equal_approx(stag_origin),
		"S3_7_stagger_restores_constraint_instance_and_origin"
	)

	# Pump recovery past 0.35s stagger and landing
	for _rec in range(45):
		await physics_frame
	var recovered_ok := (
		not bool(player.call("is_staggered"))
		and not bool(player.call("is_vaulting"))
		and bool(player.call("is_grounded"))
		and int(player.call("get_locomotion_state")) != state_staggered
	)
	_check(
		recovered_ok,
		"S3_7_stagger_abort_recovers_cleanly",
		"staggered=%s grounded=%s state=%d" % [
			str(player.call("is_staggered")),
			str(player.call("is_grounded")),
			int(player.call("get_locomotion_state")),
		]
	)
	player.disconnect("vault_aborted", on_stag_aborted)

	# Mode eligibility check: HORROR mode disallows vaulting
	player.call("clear_movement_constraint")
	player.call("set_gameplay_mode", mode_horror)
	player.call("teleport", Vector3(0.0, 0.0, -4.5), 0.0)
	await physics_frame
	await physics_frame
	var horror_vault := bool(player.call("begin_vault", stag_plan))
	_check(not horror_vault and not bool(player.call("is_vaulting")), "S3_mode_guard_rejects_vault_in_HORROR")

	await _run_s3_6_tests(host, player, sensor)

	# Guard 4 decoupling check on player.gd
	_check_player_guard_4()

	# Cleanup and zero orphan check
	root.remove_child(host)
	host.queue_free()
	await _pump_process(2)

	if owns_tuning and tuning != null:
		tuning.free()

	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphans == 0, "S3_cleanup_zero_orphan_nodes", "orphans=%d" % orphans)

	_finish()


func _run_single_vault_at_fps(player: CharacterBody3D, sensor: Node3D, mode_escape: int, spd: float, fps_cap: int) -> Dictionary:
	Engine.set_max_fps(fps_cap)
	var c = _constraint_script.new()
	c.lock_heading = true
	c.use_lateral_bounds = true
	c.forward_axis = Vector3.FORWARD
	c.forward_speed = spd
	c.lateral_axis = Vector3.RIGHT
	c.lateral_speed = 5.0
	c.lateral_min = -7.0
	c.lateral_max = 7.0
	c.path_origin = Vector3(0.0, 0.0, -4.5)

	player.call("set_gameplay_mode", mode_escape)
	player.call("set_movement_constraint", c)
	player.call("set_move_intent", Vector2.ZERO, 0.0)
	player.call("teleport", Vector3(0.0, 0.0, -4.5), 0.0)
	await physics_frame
	await physics_frame

	var sim_t := 50.0
	for _a in range(240):
		await physics_frame
		sim_t += 1.0 / 60.0
		var q = _vault_query_script.call(
			"make",
			player.global_position,
			Vector3.FORWARD,
			float(player.call("get_speed_xz")),
			bool(player.call("is_grounded")),
			sim_t
		)
		var cand = sensor.call("query", q)
		if cand != null and bool(cand.get("valid")):
			var plan = cand.call("to_plan", 0.60, float(player.call("get_speed_xz")))
			player.call("begin_vault", plan)
			break

	var ticks := 0
	while bool(player.call("is_vaulting")) and ticks < 120:
		await physics_frame
		ticks += 1

	return {
		"ticks": ticks,
		"end_pos": player.global_position,
	}


func _check_player_guard_4() -> void:
	var f := FileAccess.open("res://scripts/player.gd", FileAccess.READ)
	var src := f.get_as_text() if f != null else ""
	if f != null:
		f.close()

	var forbidden_ci := [
		"touchinput",
		"camerarig",
		"camera3d",
		"springarm",
		"shapecast",
		"raycast",
		"vaultsensor",
		"vaultcandidate",
		"vaultobstacle",
		"chunk",
		"rundirector",
		"fight",
		"hazard",
		"weapon",
		"ammo",
		"hitbox",
		"hurtbox",
		"damage",
		"enemy",
		"zombie",
		"inventory",
	]
	var lower_src := src.to_lower()
	var hits := PackedStringArray()
	for tok in forbidden_ci:
		if lower_src.contains(tok):
			hits.append(tok)

	# Allow uppercase enum identifier COMBAT only; reject any other casing of combat
	var scrubbed := src.replace("COMBAT", "")
	if scrubbed.to_lower().contains("combat"):
		hits.append("combat")

	_check(hits.is_empty(), "S3_guard4_player_gd_zero_forbidden_tokens", "found=%s" % str(hits))


func _add_static_box(
	parent: Node3D,
	body_name: String,
	pos: Vector3,
	box_size: Vector3,
	layer_bits: int
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.position = pos
	body.collision_layer = layer_bits
	body.collision_mask = 0

	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var shape := BoxShape3D.new()
	shape.size = box_size
	col.shape = shape
	body.add_child(col)

	parent.add_child(body)
	return body


func _finish() -> void:
	var total := _passed + _failed
	print("TEST_PLAYER_VAULT SUMMARY: %d/%d passed (%d failed)" % [_passed, total, _failed])
	quit(0 if _failed == 0 else 1)


func _run_s3_6_tests(host: Node3D, player: CharacterBody3D, sensor: Node3D) -> void:
	var touch_script = load("res://scripts/touch_input.gd")
	var cam_script = load("res://scripts/camera_rig.gd")
	var router_script = load("res://scripts/gameplay_router.gd")
	var plan_script = load("res://resources/vault_plan.gd")

	var touch_input: Node = touch_script.new()
	touch_input.name = "S36TouchInput"
	var camera_rig: Node3D = cam_script.new() as Node3D
	camera_rig.name = "S36CameraRig"
	var router: Node = router_script.new()
	router.name = "S36GameplayRouter"

	host.add_child(camera_rig)
	host.add_child(touch_input)
	host.add_child(router)
	await physics_frame

	touch_input.call("clear_ignore_rects")
	router.call("bind", touch_input, player, camera_rig, sensor)
	await physics_frame

	var mode_exploration: int = int(_player_script.GameplayMode.EXPLORATION)
	var mode_escape: int = int(_player_script.GameplayMode.ESCAPE)
	var mode_combat: int = int(_player_script.GameplayMode.COMBAT)
	var mode_horror: int = int(_player_script.GameplayMode.HORROR)

	var vp_size: Vector2 = root.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		vp_size = Vector2(1612.0, 720.0)
	var right_origin := Vector2(vp_size.x * 0.75, vp_size.y * 0.72)
	var swipe_dy: float = -minf(140.0, maxf(96.0, right_origin.y - 24.0))
	var sim_ms: int = Time.get_ticks_msec() + 5000

	var counters: Dictionary = {
		"vault_started": 0,
		"vault_completed": 0,
		"vault_aborted": 0,
		"jumped": 0,
	}
	var on_v_started := func(_pid: StringName) -> void:
		counters["vault_started"] = int(counters["vault_started"]) + 1
	var on_v_completed := func(_pid: StringName) -> void:
		counters["vault_completed"] = int(counters["vault_completed"]) + 1
	var on_v_aborted := func(_pid: StringName, _reason: StringName) -> void:
		counters["vault_aborted"] = int(counters["vault_aborted"]) + 1
	var on_jumped := func() -> void:
		counters["jumped"] = int(counters["jumped"]) + 1

	player.connect("vault_started", on_v_started)
	player.connect("vault_completed", on_v_completed)
	player.connect("vault_aborted", on_v_aborted)
	player.connect("jumped", on_jumped)

	# a) S3_6_no_auto_vault_10_approaches
	var approached_all: bool = true
	counters["vault_started"] = 0
	for _run_i in range(10):
		touch_input.call("clear_all_touches")
		router.call("set_mode", mode_exploration)
		player.call("teleport", Vector3(0.0, 0.0, -4.5), 0.0)
		await physics_frame
		router.call("set_mode", mode_escape)
		for _t in range(75):
			await physics_frame
		if player.global_position.z > -8.0:
			approached_all = false

	_check(
		approached_all and int(counters["vault_started"]) == 0,
		"S3_6_no_auto_vault_10_approaches",
		"approached=%s vaults=%d" % [str(approached_all), int(counters["vault_started"])]
	)

	# b) S3_6_swipe_up_triggers_router_vault
	counters["vault_started"] = 0
	counters["vault_completed"] = 0
	counters["vault_aborted"] = 0
	touch_input.call("clear_all_touches")
	router.call("set_mode", mode_exploration)
	player.call("teleport", Vector3(0.0, 0.0, -4.5), 0.0)
	await physics_frame
	router.call("set_mode", mode_escape)

	var swipe_injected: bool = false
	var swipe_plan = null
	for _a in range(240):
		await physics_frame
		var now_s: float = float(Time.get_ticks_msec()) / 1000.0
		var spd: float = float(player.call("get_speed_xz"))
		var grounded: bool = bool(player.call("is_grounded"))
		var q = _vault_query_script.call("make", player.global_position, Vector3.FORWARD, spd, grounded, now_s)
		var cand = sensor.call("query", q)
		if cand != null and bool(cand.get("valid")):
			swipe_plan = cand.call("to_plan", 0.60, spd)
			sim_ms += 400
			var ev_down := InputEventScreenTouch.new()
			ev_down.index = 1
			ev_down.position = right_origin
			ev_down.pressed = true
			var ev_drag := InputEventScreenDrag.new()
			ev_drag.index = 1
			ev_drag.position = right_origin + Vector2(0.0, swipe_dy)
			ev_drag.relative = Vector2(0.0, swipe_dy)
			var ev_up := InputEventScreenTouch.new()
			ev_up.index = 1
			ev_up.position = right_origin + Vector2(0.0, swipe_dy)
			ev_up.pressed = false
			touch_input.call("inject_event", ev_down, sim_ms)
			touch_input.call("inject_event", ev_drag, sim_ms + 50)
			touch_input.call("inject_event", ev_up, sim_ms + 70)
			swipe_injected = true
			break

	var wait_ticks: int = 0
	while bool(player.call("is_vaulting")) and wait_ticks < 80:
		await physics_frame
		wait_ticks += 1

	var cleared_barrier: bool = player.global_position.z < OBSTACLE_FAR_Z
	_check(
		swipe_injected
		and int(counters["vault_started"]) == 1
		and int(counters["vault_completed"]) == 1
		and int(counters["vault_aborted"]) == 0
		and cleared_barrier,
		"S3_6_swipe_up_triggers_router_vault",
		"injected=%s started=%d completed=%d aborted=%d z=%.2f" % [
			str(swipe_injected),
			int(counters["vault_started"]),
			int(counters["vault_completed"]),
			int(counters["vault_aborted"]),
			player.global_position.z,
		]
	)

	# c) S3_6_jump_fallback_no_obstacle
	counters["vault_started"] = 0
	counters["jumped"] = 0
	touch_input.call("clear_all_touches")
	router.call("set_mode", mode_exploration)
	player.call("teleport", Vector3(0.0, 0.0, -15.0), 0.0)
	await physics_frame
	router.call("set_mode", mode_escape)
	for _g in range(6):
		await physics_frame

	sim_ms += 500
	var fb_down := InputEventScreenTouch.new()
	fb_down.index = 1
	fb_down.position = right_origin
	fb_down.pressed = true
	var fb_drag := InputEventScreenDrag.new()
	fb_drag.index = 1
	fb_drag.position = right_origin + Vector2(0.0, swipe_dy)
	fb_drag.relative = Vector2(0.0, swipe_dy)
	var fb_up := InputEventScreenTouch.new()
	fb_up.index = 1
	fb_up.position = right_origin + Vector2(0.0, swipe_dy)
	fb_up.pressed = false
	touch_input.call("inject_event", fb_down, sim_ms)
	touch_input.call("inject_event", fb_drag, sim_ms + 50)
	touch_input.call("inject_event", fb_up, sim_ms + 70)
	await physics_frame

	_check(
		int(counters["jumped"]) == 1 and int(counters["vault_started"]) == 0,
		"S3_6_jump_fallback_no_obstacle",
		"jumped=%d vault_started=%d" % [int(counters["jumped"]), int(counters["vault_started"])]
	)

	# d) S3_6_reject_combat_horror_staggered
	var valid_plan = swipe_plan
	if valid_plan == null:
		valid_plan = plan_script.new()
		valid_plan.set("plan_id", &"s36_fallback_plan")
		valid_plan.set("start_pos", Vector3(0.0, 0.0, -9.2))
		valid_plan.set("apex_pos", Vector3(0.0, 1.05, -10.25))
		valid_plan.set("end_pos", Vector3(0.0, 0.0, -11.3))
		valid_plan.set("forward", Vector3.FORWARD)
		valid_plan.set("duration_s", 0.60)
		valid_plan.set("speed_out_mps", 6.0)

	touch_input.call("clear_all_touches")
	router.call("set_mode", mode_combat)
	player.call("teleport", Vector3(0.0, 0.0, -4.5), 0.0)
	for _c in range(4):
		await physics_frame
	var combat_rejected: bool = not bool(player.call("begin_vault", valid_plan))

	router.call("set_mode", mode_horror)
	player.call("teleport", Vector3(0.0, 0.0, -4.5), 0.0)
	for _h in range(4):
		await physics_frame
	var horror_rejected: bool = not bool(player.call("begin_vault", valid_plan))

	router.call("set_mode", mode_escape)
	player.call("teleport", Vector3(0.0, 0.0, -4.5), 0.0)
	for _e in range(4):
		await physics_frame
	var stag_ok: bool = bool(player.call("apply_stagger", 0.40, Vector3.ZERO))
	await physics_frame
	await physics_frame
	var staggered_rejected: bool = stag_ok and bool(player.call("is_staggered")) and (not bool(player.call("begin_vault", valid_plan)))

	_check(
		combat_rejected and horror_rejected and staggered_rejected,
		"S3_6_reject_combat_horror_staggered",
		"combat=%s horror=%s staggered=%s" % [str(combat_rejected), str(horror_rejected), str(staggered_rejected)]
	)

	player.disconnect("vault_started", on_v_started)
	player.disconnect("vault_completed", on_v_completed)
	player.disconnect("vault_aborted", on_v_aborted)
	player.disconnect("jumped", on_jumped)
	player.call("clear_movement_constraint")

	host.remove_child(router)
	router.queue_free()
	host.remove_child(touch_input)
	touch_input.queue_free()
	host.remove_child(camera_rig)
	camera_rig.queue_free()
	await _pump_process(2)
