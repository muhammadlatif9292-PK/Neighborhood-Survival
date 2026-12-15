# Gemini Response (RESPONSE_04_GEMINI_002B_A6B)
- URL: https://gemini.google.com/app/eeea81c99cb6834d?pli=1
- Blocks: 1

## Game/tests/test_vault_sensor.gd
Heading: `File: Game/tests/test_vault_sensor.gd`
```gdscript
extends SceneTree

const VaultLayersScript := preload("res://scripts/vault/vault_layers.gd")
const VaultObstacleScript := preload("res://scripts/vault/vault_obstacle.gd")
const VaultQueryScript := preload("res://scripts/vault/vault_query.gd")
const VaultSensorScript := preload("res://scripts/vault/vault_sensor.gd")
const VaultProfileScript := preload("res://resources/vault_obstacle_profile.gd")
const VaultCandidateScript := preload("res://resources/vault_candidate.gd")
const VaultPlanScript := preload("res://resources/vault_plan.gd")

const NOMINAL_ORIGIN := Vector3(0.0, 0.0, 0.0)
const NOMINAL_SPEED := 6.0
const NOMINAL_NOW_S := 10.0
const LANDING_OFFSET_M := 0.80
const LANDING_POS_TOL_M := 0.02

var _passed: int = 0
var _failed: int = 0
var _total_query_usec: int = 0
var _total_query_count: int = 0
var _cast_limit_violations: int = 0
var _shapecast_enabled_violations: int = 0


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

	var tuning: Node = root.get_node_or_null("Tuning")
	var max_casts: int = 10
	if tuning != null and tuning.has_method("get_int"):
		max_casts = int(tuning.call("get_int", "vault.max_casts_per_query", 10))
	_check(max_casts <= 10, "S2_0_tuning_max_casts_checked", "max_casts=%d tuning=%s" % [max_casts, str(tuning != null)])

	var host := Node3D.new()
	host.name = "S2VaultHost"
	root.add_child(host)

	var sensor: VaultSensor = VaultSensorScript.new()
	sensor.name = "VaultSensor"
	host.add_child(sensor)
	await physics_frame

	var shape_cast: ShapeCast3D = sensor.get_node_or_null("VaultShapeCast") as ShapeCast3D
	_check(shape_cast != null and not shape_cast.enabled, "S2_0_shapecast_preallocated_and_disabled")

	var scenarios: Array[Dictionary] = _build_all_scenarios()
	_check(scenarios.size() == 40, "S2_0_40_scenarios_defined", "count=%d" % scenarios.size())

	# Pass 1: Execute all 40 scenarios and verify every individual assertion
	var pass1_snaps: Dictionary = {}
	for sc in scenarios:
		var snap: Dictionary = await _execute_scenario(sc, host, sensor, shape_cast, max_casts, true)
		var sc_id: String = str(sc["id"])
		pass1_snaps[sc_id] = snap

	# Pass 2: Re-execute all 40 scenarios for S2.1 determinism verification
	var pass2_snaps: Dictionary = {}
	for sc in scenarios:
		var snap2: Dictionary = await _execute_scenario(sc, host, sensor, shape_cast, max_casts, false)
		var sc_id: String = str(sc["id"])
		pass2_snaps[sc_id] = snap2

	# S2.1: Bit-identical Pass 1 vs Pass 2 across all 40 scenarios
	var mismatch_ids: PackedStringArray = PackedStringArray()
	for sc in scenarios:
		var sc_id: String = str(sc["id"])
		var s1: Dictionary = pass1_snaps[sc_id] as Dictionary
		var s2: Dictionary = pass2_snaps[sc_id] as Dictionary
		if not _snapshots_bit_identical(s1, s2):
			mismatch_ids.append(sc_id)
	_check(mismatch_ids.is_empty(), "S2_1_second_pass_bit_identical_all_40_scenarios", "mismatches=%s" % str(mismatch_ids))

	# S2.2: Cast count <= 10 and VaultShapeCast.enabled == false on every query
	_check(
		_cast_limit_violations == 0,
		"S2_2_all_queries_within_cast_budget",
		"violations=%d queries=%d limit=%d" % [_cast_limit_violations, _total_query_count, max_casts]
	)
	_check(
		_shapecast_enabled_violations == 0,
		"S2_2_shapecast_disabled_after_every_query",
		"violations=%d queries=%d" % [_shapecast_enabled_violations, _total_query_count]
	)

	# Cleanup host + sensor and check S2.3 orphan count & query latency
	root.remove_child(host)
	host.queue_free()
	await _pump_process(2)

	var orphan_count: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var mean_query_ms: float = (float(_total_query_usec) / float(maxi(1, _total_query_count))) / 1000.0
	print("S2_PERF mean_query_ms=%.4f queries=%d" % [mean_query_ms, _total_query_count])

	_check(orphan_count == 0, "S2_3_zero_orphan_nodes_after_cleanup", "orphans=%d" % orphan_count)
	_check(mean_query_ms <= 1.0, "S2_3_mean_query_time_le_1_0ms", "mean=%.4fms" % mean_query_ms)

	_finish()


func _make_base_scenario(id_str: String, expect_valid: bool, expect_reason: StringName) -> Dictionary:
	return {
		"id": id_str,
		"expect_valid": expect_valid,
		"expect_reason": expect_reason,
		"height": 0.80,
		"authored_height": 0.80,
		"thickness": 0.50,
		"authored_thickness": 0.50,
		"width": 4.0,
		"speed": NOMINAL_SPEED,
		"angle_deg": 0.0,
		"takeoff": 0.80,
		"grounded": true,
		"has_obstacle": true,
		"obstacle_layer": VaultLayersScript.WORLD | VaultLayersScript.VAULTABLE,
		"has_vault_child": true,
		"vaultable_flag": true,
		"floor_mode": "flat",
		"floor_slope_deg": 0.0,
		"landing_floor_y": 0.0,
		"ceiling_bottom_y": -1.0,
		"arc_beam": false,
		"landing_crate": false,
		"lifecycle_check": false,
	}


func _build_all_scenarios() -> Array[Dictionary]:
	var list: Array[Dictionary] = []

	# --- V01..V20 (Valid cases) ---
	# V01: nominal
	list.append(_make_base_scenario("V01", true, &"OK"))

	# V02: height 0.50
	var v02 := _make_base_scenario("V02", true, &"OK")
	v02["height"] = 0.50
	v02["authored_height"] = 0.50
	list.append(v02)

	# V03: height 1.10
	var v03 := _make_base_scenario("V03", true, &"OK")
	v03["height"] = 1.10
	v03["authored_height"] = 1.10
	list.append(v03)

	# V04: thickness 1.00
	var v04 := _make_base_scenario("V04", true, &"OK")
	v04["thickness"] = 1.00
	v04["authored_thickness"] = 1.00
	list.append(v04)

	# V05: speed 3.0
	var v05 := _make_base_scenario("V05", true, &"OK")
	v05["speed"] = 3.0
	list.append(v05)

	# V06: speed 11.0
	var v06 := _make_base_scenario("V06", true, &"OK")
	v06["speed"] = 11.0
	list.append(v06)

	# V07: angle +25 deg
	var v07 := _make_base_scenario("V07", true, &"OK")
	v07["angle_deg"] = 25.0
	list.append(v07)

	# V08: angle -25 deg
	var v08 := _make_base_scenario("V08", true, &"OK")
	v08["angle_deg"] = -25.0
	list.append(v08)

	# V09: takeoff 0.30
	var v09 := _make_base_scenario("V09", true, &"OK")
	v09["takeoff"] = 0.30
	list.append(v09)

	# V10: takeoff 1.20
	var v10 := _make_base_scenario("V10", true, &"OK")
	v10["takeoff"] = 1.20
	list.append(v10)

	# V11: height 1.10, thickness 1.00, speed 11.0
	var v11 := _make_base_scenario("V11", true, &"OK")
	v11["height"] = 1.10
	v11["authored_height"] = 1.10
	v11["thickness"] = 1.00
	v11["authored_thickness"] = 1.00
	v11["speed"] = 11.0
	list.append(v11)

	# V12: height 0.50, speed 3.0, takeoff 0.30
	var v12 := _make_base_scenario("V12", true, &"OK")
	v12["height"] = 0.50
	v12["authored_height"] = 0.50
	v12["speed"] = 3.0
	v12["takeoff"] = 0.30
	list.append(v12)

	# V13: height 0.60, thickness 0.70, speed 4.5, angle +10 deg, takeoff 0.60
	var v13 := _make_base_scenario("V13", true, &"OK")
	v13["height"] = 0.60
	v13["authored_height"] = 0.60
	v13["thickness"] = 0.70
	v13["authored_thickness"] = 0.70
	v13["speed"] = 4.5
	v13["angle_deg"] = 10.0
	v13["takeoff"] = 0.60
	list.append(v13)

	# V14: height 0.90, thickness 0.60, speed 8.0, angle -10 deg, takeoff 1.00
	var v14 := _make_base_scenario("V14", true, &"OK")
	v14["height"] = 0.90
	v14["authored_height"] = 0.90
	v14["thickness"] = 0.60
	v14["authored_thickness"] = 0.60
	v14["speed"] = 8.0
	v14["angle_deg"] = -10.0
	v14["takeoff"] = 1.00
	list.append(v14)

	# V15: height 0.70, thickness 0.90, speed 9.5, angle +20 deg, takeoff 0.50
	var v15 := _make_base_scenario("V15", true, &"OK")
	v15["height"] = 0.70
	v15["authored_height"] = 0.70
	v15["thickness"] = 0.90
	v15["authored_thickness"] = 0.90
	v15["speed"] = 9.5
	v15["angle_deg"] = 20.0
	v15["takeoff"] = 0.50
	list.append(v15)

	# V16: floor slope +3 deg around X passing through (0, 0, 0)
	var v16 := _make_base_scenario("V16", true, &"OK")
	v16["floor_mode"] = "slope"
	v16["floor_slope_deg"] = 3.0
	list.append(v16)

	# V17: obstacle width 14.0 m
	var v17 := _make_base_scenario("V17", true, &"OK")
	v17["width"] = 14.0
	list.append(v17)

	# V18: obstacle width 1.0 m
	var v18 := _make_base_scenario("V18", true, &"OK")
	v18["width"] = 1.0
	list.append(v18)

	# V19: ceiling 1.45 m above obstacle top (bottom at y = 2.25)
	var v19 := _make_base_scenario("V19", true, &"OK")
	v19["ceiling_bottom_y"] = 2.25
	list.append(v19)

	# V20: landing floor +0.10 m higher past the obstacle
	var v20 := _make_base_scenario("V20", true, &"OK")
	v20["floor_mode"] = "step"
	v20["landing_floor_y"] = 0.10
	list.append(v20)

	# --- I01..I20 (Invalid / Lifecycle cases) ---
	# I01: empty lane -> NO_HIT
	var i01 := _make_base_scenario("I01", false, &"NO_HIT")
	i01["has_obstacle"] = false
	list.append(i01)

	# I02: obstacle on WORLD layer only (1) -> NO_HIT
	var i02 := _make_base_scenario("I02", false, &"NO_HIT")
	i02["obstacle_layer"] = VaultLayersScript.WORLD
	list.append(i02)

	# I03: obstacle on WORLD|VAULTABLE without VaultObstacle child -> NO_PROFILE
	var i03 := _make_base_scenario("I03", false, &"NO_PROFILE")
	i03["has_vault_child"] = false
	list.append(i03)

	# I04: profile.vaultable = false -> NOT_VAULTABLE
	var i04 := _make_base_scenario("I04", false, &"NOT_VAULTABLE")
	i04["vaultable_flag"] = false
	list.append(i04)

	# I05: authored 0.80 vs measured 0.95 -> PROFILE_MISMATCH
	var i05 := _make_base_scenario("I05", false, &"PROFILE_MISMATCH")
	i05["height"] = 0.95
	i05["authored_height"] = 0.80
	list.append(i05)

	# I06: height 1.15 (authored 1.15) -> TOO_HIGH
	var i06 := _make_base_scenario("I06", false, &"TOO_HIGH")
	i06["height"] = 1.15
	i06["authored_height"] = 1.15
	list.append(i06)

	# I07: height 0.45 (authored 0.45) -> TOO_LOW
	var i07 := _make_base_scenario("I07", false, &"TOO_LOW")
	i07["height"] = 0.45
	i07["authored_height"] = 0.45
	list.append(i07)

	# I08: thickness 1.05 (authored 1.05) -> TOO_THICK
	var i08 := _make_base_scenario("I08", false, &"TOO_THICK")
	i08["thickness"] = 1.05
	i08["authored_thickness"] = 1.05
	list.append(i08)

	# I09: angle 30 deg -> BAD_ANGLE
	var i09 := _make_base_scenario("I09", false, &"BAD_ANGLE")
	i09["angle_deg"] = 30.0
	list.append(i09)

	# I10: takeoff 1.30 -> TAKEOFF_TOO_FAR
	var i10 := _make_base_scenario("I10", false, &"TAKEOFF_TOO_FAR")
	i10["takeoff"] = 1.30
	list.append(i10)

	# I11: takeoff 0.25 -> TAKEOFF_TOO_CLOSE
	var i11 := _make_base_scenario("I11", false, &"TAKEOFF_TOO_CLOSE")
	i11["takeoff"] = 0.25
	list.append(i11)

	# I12: speed 2.5 -> SPEED_LOW
	var i12 := _make_base_scenario("I12", false, &"SPEED_LOW")
	i12["speed"] = 2.5
	list.append(i12)

	# I13: speed 11.5 -> SPEED_HIGH
	var i13 := _make_base_scenario("I13", false, &"SPEED_HIGH")
	i13["speed"] = 11.5
	list.append(i13)

	# I14: not grounded -> NOT_GROUNDED
	var i14 := _make_base_scenario("I14", false, &"NOT_GROUNDED")
	i14["grounded"] = false
	list.append(i14)

	# I15: overhead beam on the arc -> ARC_BLOCKED
	var i15 := _make_base_scenario("I15", false, &"ARC_BLOCKED")
	i15["arc_beam"] = true
	list.append(i15)

	# I16: ceiling 1.30 m above obstacle top (bottom at y = 2.10) -> CEILING_BLOCKED
	var i16 := _make_base_scenario("I16", false, &"CEILING_BLOCKED")
	i16["ceiling_bottom_y"] = 2.10
	list.append(i16)

	# I17: crate at landing -> LANDING_BLOCKED
	var i17 := _make_base_scenario("I17", false, &"LANDING_BLOCKED")
	i17["landing_crate"] = true
	list.append(i17)

	# I18: pit at landing -> NO_FLOOR_AT_LANDING
	var i18 := _make_base_scenario("I18", false, &"NO_FLOOR_AT_LANDING")
	i18["floor_mode"] = "pit"
	list.append(i18)

	# I19: landing floor 0.60 m lower past obstacle -> LANDING_STEP_TOO_BIG
	var i19 := _make_base_scenario("I19", false, &"LANDING_STEP_TOO_BIG")
	i19["floor_mode"] = "step"
	i19["landing_floor_y"] = -0.60
	list.append(i19)

	# I20: lifecycle EXPIRED & POSE_MOVED on valid V01 candidate
	var i20 := _make_base_scenario("I20", true, &"OK")
	i20["lifecycle_check"] = true
	list.append(i20)

	return list


func _execute_scenario(
	sc: Dictionary,
	host: Node3D,
	sensor: VaultSensor,
	shape_cast: ShapeCast3D,
	max_casts: int,
	record_checks: bool
) -> Dictionary:
	var sc_id: String = str(sc["id"])
	var sc_root := Node3D.new()
	sc_root.name = "Scenario_" + sc_id

	var height_m: float = float(sc["height"])
	var authored_h: float = float(sc["authored_height"])
	var thickness_m: float = float(sc["thickness"])
	var authored_t: float = float(sc["authored_thickness"])
	var width_m: float = float(sc["width"])
	var speed_mps: float = float(sc["speed"])
	var angle_deg: float = float(sc["angle_deg"])
	var takeoff_m: float = float(sc["takeoff"])
	var grounded: bool = bool(sc["grounded"])
	var floor_mode: String = str(sc["floor_mode"])
	var slope_deg: float = float(sc["floor_slope_deg"])
	var landing_slab_y: float = float(sc["landing_floor_y"])

	var angle_rad: float = deg_to_rad(angle_deg)
	var fwd: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, angle_rad).normalized()
	var cos_ang: float = maxf(0.1, cos(angle_rad))
	# Place front face at z = -takeoff_m * cos(angle) so horizontal ray distance along fwd equals takeoff_m
	var z_front: float = takeoff_m * cos_ang
	var z_far: float = z_front + thickness_m

	# Floor geometry
	if floor_mode == "flat":
		_add_static_box(sc_root, "Floor", Vector3(0.0, -0.5, 0.0), Vector3(30.0, 1.0, 30.0), VaultLayersScript.WORLD)
	elif floor_mode == "slope":
		var slope_body := StaticBody3D.new()
		slope_body.name = "SlopedFloor"
		slope_body.collision_layer = VaultLayersScript.WORLD
		slope_body.collision_mask = 0
		slope_body.rotation_degrees = Vector3(slope_deg, 0.0, 0.0)
		var slope_col := CollisionShape3D.new()
		slope_col.name = "CollisionShape3D"
		slope_col.position = Vector3(0.0, -0.5, 0.0)
		var slope_box := BoxShape3D.new()
		slope_box.size = Vector3(30.0, 1.0, 30.0)
		slope_col.shape = slope_box
		slope_body.add_child(slope_col)
		sc_root.add_child(slope_body)
	elif floor_mode == "pit":
		# Floor ends at z = -1.50 (before z = -1.60), supporting takeoff and obstacle but leaving pit at landing z = -2.10
		var pit_front_len: float = 11.50
		var pit_center_z: float = 10.0 - pit_front_len * 0.5
		_add_static_box(sc_root, "FloorBeforePit", Vector3(0.0, -0.5, pit_center_z), Vector3(30.0, 1.0, pit_front_len), VaultLayersScript.WORLD)
	elif floor_mode == "step":
		# Main floor runs from z = +10.0 to z = -(z_far + 0.15)
		var split_z: float = -(z_far + 0.15)
		var main_len: float = 10.0 - split_z
		var main_center_z: float = 10.0 - main_len * 0.5
		_add_static_box(sc_root, "FloorMain", Vector3(0.0, -0.5, main_center_z), Vector3(30.0, 1.0, main_len), VaultLayersScript.WORLD)
		# Landing slab starts at split_z and continues to z = split_z - 14.0 with top at landing_slab_y
		var slab_len: float = 14.0
		var slab_center_z: float = split_z - slab_len * 0.5
		_add_static_box(sc_root, "FloorLandingSlab", Vector3(0.0, landing_slab_y - 0.5, slab_center_z), Vector3(30.0, 1.0, slab_len), VaultLayersScript.WORLD)

	# Obstacle geometry
	if bool(sc["has_obstacle"]):
		var obs_center_z: float = -(z_front + thickness_m * 0.5)
		var obs_layer: int = int(sc["obstacle_layer"])
		var obs_body: StaticBody3D = _add_static_box(
			sc_root,
			"Obstacle_" + sc_id,
			Vector3(0.0, height_m * 0.5, obs_center_z),
			Vector3(width_m, height_m, thickness_m),
			obs_layer
		)
		if bool(sc["has_vault_child"]):
			var prof: VaultObstacleProfile = VaultProfileScript.new()
			prof.profile_id = StringName("obs_" + sc_id)
			prof.vaultable = bool(sc["vaultable_flag"])
			prof.top_height_m = authored_h
			prof.thickness_m = authored_t
			prof.max_approach_angle_deg = 25.0

			var vo: VaultObstacle = VaultObstacleScript.new()
			vo.name = "VaultObstacle"
			vo.profile = prof
			obs_body.add_child(vo)

	# Optional ceiling
	var ceil_bottom_y: float = float(sc["ceiling_bottom_y"])
	if ceil_bottom_y > 0.0:
		var ceil_thickness: float = 0.50
		_add_static_box(
			sc_root,
			"Ceiling",
			Vector3(0.0, ceil_bottom_y + ceil_thickness * 0.5, -1.2),
			Vector3(8.0, ceil_thickness, 8.0),
			VaultLayersScript.WORLD
		)

	# Optional overhead arc beam (I15)
	if bool(sc["arc_beam"]):
		_add_static_box(
			sc_root,
			"ArcBeam",
			Vector3(0.0, 1.40 + 0.25, -0.25),
			Vector3(4.0, 0.50, 0.30),
			VaultLayersScript.WORLD
		)

	# Optional landing crate (I17)
	if bool(sc["landing_crate"]):
		_add_static_box(
			sc_root,
			"LandingCrate",
			Vector3(0.0, 0.40, -2.10),
			Vector3(0.80, 0.80, 0.80),
			VaultLayersScript.WORLD
		)

	host.add_child(sc_root)
	await physics_frame

	var q: VaultQuery = VaultQueryScript.make(NOMINAL_ORIGIN, fwd, speed_mps, grounded, NOMINAL_NOW_S)

	var t0_us: int = Time.get_ticks_usec()
	var cand: VaultCandidate = sensor.query(q)
	var elapsed_us: int = Time.get_ticks_usec() - t0_us
	_total_query_usec += elapsed_us
	_total_query_count += 1

	var casts_used: int = sensor.get_cast_count()
	if casts_used > max_casts:
		_cast_limit_violations += 1
	if shape_cast != null and shape_cast.enabled:
		_shapecast_enabled_violations += 1

	var lifecycle_exp_status: StringName = &""
	var lifecycle_move_status: StringName = &""
	if bool(sc["lifecycle_check"]):
		lifecycle_exp_status = cand.is_valid_at(NOMINAL_ORIGIN, NOMINAL_NOW_S + 0.30, 0.25)
		lifecycle_move_status = cand.is_valid_at(NOMINAL_ORIGIN + Vector3(0.40, 0.0, 0.0), NOMINAL_NOW_S, 0.25)

	if record_checks:
		if bool(sc["lifecycle_check"]):
			var ok_i20: bool = (
				cand.valid
				and cand.reason == &"OK"
				and lifecycle_exp_status == &"EXPIRED"
				and lifecycle_move_status == &"POSE_MOVED"
			)
			_check(
				ok_i20,
				"I20_lifecycle_expired_and_pose_moved",
				"valid=%s exp=%s move=%s" % [str(cand.valid), String(lifecycle_exp_status), String(lifecycle_move_status)]
			)
		elif bool(sc["expect_valid"]):
			var exp_far_face: Vector3 = fwd * (takeoff_m + thickness_m / cos_ang)
			var exp_landing_xz: Vector3 = exp_far_face + fwd * LANDING_OFFSET_M
			var exp_landing_y: float = landing_slab_y
			if floor_mode == "slope":
				exp_landing_y = -exp_landing_xz.z * tan(deg_to_rad(slope_deg))
			var exp_landing := Vector3(exp_landing_xz.x, exp_landing_y, exp_landing_xz.z)

			var horiz_err: float = Vector2(cand.landing_pos.x - exp_landing.x, cand.landing_pos.z - exp_landing.z).length()
			var y_err: float = absf(cand.landing_pos.y - exp_landing.y)
			var ok_v: bool = (
				cand.valid
				and cand.reason == &"OK"
				and horiz_err <= LANDING_POS_TOL_M
				and y_err <= LANDING_POS_TOL_M
			)
			_check(
				ok_v,
				sc_id + "_valid_and_landing_accurate",
				"valid=%s reason=%s herr=%.4f yerr=%.4f got=%s exp=%s casts=%d" % [
					str(cand.valid),
					String(cand.reason),
					horiz_err,
					y_err,
					str(cand.landing_pos),
					str(exp_landing),
					casts_used,
				]
			)
			if sc_id == "V01":
				var plan: VaultPlan = cand.to_plan(0.60, -1.0)
				_check(
					plan != null and plan.start_pos.is_equal_approx(cand.takeoff_pos) and plan.end_pos.is_equal_approx(cand.landing_pos),
					"V01_to_plan_matches_candidate"
				)
		else:
			var exp_reason: StringName = sc["expect_reason"] as StringName
			var ok_i: bool = (not cand.valid) and (cand.reason == exp_reason)
			_check(
				ok_i,
				"%s_invalid_%s" % [sc_id, String(exp_reason)],
				"valid=%s got=%s expected=%s casts=%d" % [str(cand.valid), String(cand.reason), String(exp_reason), casts_used]
			)
			if sc_id == "I01":
				var bad_plan: VaultPlan = cand.to_plan()
				_check(bad_plan == null, "I01_invalid_candidate_to_plan_returns_null")

	var snap: Dictionary = {
		"valid": cand.valid,
		"reason": String(cand.reason),
		"obstacle_id": String(cand.obstacle_id),
		"takeoff_pos": cand.takeoff_pos,
		"apex_pos": cand.apex_pos,
		"landing_pos": cand.landing_pos,
		"forward": cand.forward,
		"obstacle_top_y": cand.obstacle_top_y,
		"created_at_s": cand.created_at_s,
		"expires_at_s": cand.expires_at_s,
		"lifecycle_exp": String(lifecycle_exp_status),
		"lifecycle_move": String(lifecycle_move_status),
	}

	host.remove_child(sc_root)
	sc_root.queue_free()
	await process_frame
	return snap


func _snapshots_bit_identical(a: Dictionary, b: Dictionary) -> bool:
	var fields := [
		"valid",
		"reason",
		"obstacle_id",
		"takeoff_pos",
		"apex_pos",
		"landing_pos",
		"forward",
		"obstacle_top_y",
		"created_at_s",
		"expires_at_s",
		"lifecycle_exp",
		"lifecycle_move",
	]
	for f in fields:
		if var_to_bytes(a[f]) != var_to_bytes(b[f]):
			return false
	return true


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
	print("TEST_VAULT_SENSOR SUMMARY: %d/%d passed (%d failed)" % [_passed, total, _failed])
	quit(0 if _failed == 0 else 1)
```
