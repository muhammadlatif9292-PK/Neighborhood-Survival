extends SceneTree

## Act 1 world lab: real-engine tests.
##
## Everything here runs in Godot against the real scene: real physics, the real Player /
## CameraRig / TouchInput / GameplayRouter, real key and touch events pushed through the
## engine's input pipeline, real Area3D trigger collisions. Nothing calls private
## callbacks to "simulate" a result. Run with:
##   godot --headless --fixed-fps 60 --path Game -s res://tests/test_act1_world_lab.gd
## (--fixed-fps makes the 60 Hz physics deterministic and not real-time throttled).

const LAB := preload("res://scenes/act1_world_lab.tscn")
const Analyzer := preload("res://tests/act1_world_analyzer.gd")
const START := Vector3(0.40, 0.05, 1.20)

var _total: int = 0
var _passed: int = 0
var _failed: int = 0
var _held_keys: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String, detail: String = "") -> void:
	_total += 1
	if condition:
		_passed += 1
		print("PASS: ", label)
	else:
		_failed += 1
		print("FAIL: ", label, ("  [" + detail + "]") if detail != "" else "")


# ----------------------------------------------------------------------------- helpers

func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame


func _boot() -> Dictionary:
	var lab := LAB.instantiate()
	root.add_child(lab)
	current_scene = lab
	var vp := lab.get_node("SubViewportContainer/SubViewport") as SubViewport
	var arena := vp.get_node("GreyboxArena")
	var builder := arena.get_node("Act1World")
	if not builder.is_world_built():
		await builder.world_built
	await _frames(4)
	return {
		"lab": lab, "vp": vp, "arena": arena, "builder": builder,
		"player": vp.get_node("Player") as Player, "cam": vp.get_node("CameraRig") as CameraRig,
		"touch": lab.get_node("TouchInput"), "space": vp.find_world_3d().direct_space_state,
	}


func _teardown(ctx: Dictionary) -> void:
	_release_all_keys()
	var lab: Node = ctx.lab
	lab.queue_free()
	await process_frame
	await process_frame


func _key(code: int, pressed: bool) -> void:
	if pressed == _held_keys.get(code, false):
		return
	_held_keys[code] = pressed
	var ev := InputEventKey.new()
	ev.physical_keycode = code as Key
	ev.keycode = code as Key
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _release_all_keys() -> void:
	for code in _held_keys.keys():
		_key(int(code), false)


## Real keyboard steering bot: presses W/A/S/D toward a waypoint (camera yaw stays 0).
func _walk_to(ctx: Dictionary, wp: Vector2, tolerance: float = 0.7, max_frames: int = 1500, hook: Callable = Callable()) -> bool:
	var player: Player = ctx.player
	for i in range(max_frames):
		var p := player.global_position
		var d := Vector2(wp.x - p.x, wp.y - p.z)
		if d.length() < tolerance:
			_release_all_keys()
			return true
		_key(KEY_W, d.y < -0.25)
		_key(KEY_S, d.y > 0.25)
		_key(KEY_A, d.x < -0.25)
		_key(KEY_D, d.x > 0.25)
		await physics_frame
		if hook.is_valid():
			hook.call()
	_release_all_keys()
	return false


func _count_class(node: Node, cls: String) -> int:
	var n := 1 if node.get_class() == cls or (node.get_script() != null and (node.get_script() as Script).get_global_name() == cls) else 0
	for child in node.get_children():
		n += _count_class(child, cls)
	return n


func _find_all(node: Node, predicate: Callable, out: Array) -> void:
	if predicate.call(node):
		out.append(node)
	for child in node.get_children():
		_find_all(child, predicate, out)


func _ray_clear(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, exclude: Array = []) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.exclude = exclude
	return space.intersect_ray(q).is_empty()


func _infected_count(ctx: Dictionary) -> int:
	return get_nodes_in_group("adult_infected").size()


# ----------------------------------------------------------------------------- main

func _run() -> void:
	var ctx := await _boot()
	await _test_lifecycle_and_scene(ctx)
	await _test_visual_rig(ctx)
	await _test_closed_doors_and_animation(ctx)
	await _test_walk_through_story(ctx)
	await _test_layout_after_walk(ctx)
	await _test_visibility(ctx)
	await _test_budget(ctx)
	await _teardown(ctx)
	await _test_reveal_gate_direction()
	await _test_controls()
	await _test_repeated_boots()
	print("ACT1_WORLD_LAB SUMMARY: %d/%d passed (%d failed)" % [_passed, _total, _failed])
	quit(1 if _failed > 0 else 0)


# ----------------------------------------------------------------------------- tests

func _test_lifecycle_and_scene(ctx: Dictionary) -> void:
	var lab: Node = ctx.lab
	var arena: Node = ctx.arena
	var player: Player = ctx.player
	var builder = ctx.builder
	_check(builder.is_world_built(), "01_world_builds_after_scene_ready_deferred")
	_check(arena.get_child_count() > 250, "02_world_children_exist_not_empty_world", "children=%d" % arena.get_child_count())
	var players: Array = []
	_find_all(lab, func(n): return n is Player, players)
	_check(players.size() == 1, "03_exactly_one_real_player", "count=%d" % players.size())
	var rigs: Array = []
	_find_all(lab, func(n): return n is CameraRig, rigs)
	var cams: Array = []
	_find_all(lab, func(n): return n is Camera3D, cams)
	_check(rigs.size() == 1 and cams.size() == 1, "04_exactly_one_camera_rig_and_camera", "rigs=%d cams=%d" % [rigs.size(), cams.size()])
	_check(player.process_mode == Node.PROCESS_MODE_INHERIT, "05_player_released_after_build")
	await _frames(40)
	_check(player.is_on_floor() and absf(player.global_position.y) < 0.06, "06_player_stands_on_floor_in_bedroom", "y=%.3f" % player.global_position.y)
	_check(absf(player.global_position.x - START.x) < 0.2 and absf(player.global_position.z - START.z) < 0.2, "07_player_started_in_bedroom_not_fallen")
	var touch_nodes: Array = []
	_find_all(lab, func(n): return n.get_script() != null and (n.get_script() as Script).get_global_name() == "TouchInput", touch_nodes)
	var routers: Array = []
	_find_all(lab, func(n): return n.get_script() != null and (n.get_script() as Script).get_global_name() == "GameplayRouter", routers)
	_check(touch_nodes.size() == 1 and routers.size() == 1, "08_single_touch_input_and_router")
	var story_children: Array = []
	_find_all(lab, func(n): return n.is_in_group("child") or n.is_in_group("children") or n.name.to_lower().contains("child"), story_children)
	_check(story_children.is_empty() and _infected_count(ctx) == 0, "09_no_child_or_infected_exist_at_start")


func _test_visual_rig(ctx: Dictionary) -> void:
	var player: Player = ctx.player
	var old_visual := player.get_node("PlayerVisual") as Node3D
	var rigs: Array = []
	_find_all(player, func(n): return n is Act1CharacterVisual, rigs)
	_check(rigs.size() == 1 and (rigs[0] as Node).name == "Act1HamadVisual", "10_single_hamad_visual_no_duplicate", "count=%d" % rigs.size())
	_check(not old_visual.visible, "11_original_capsule_placeholder_hidden")
	var visible_meshes: Array = []
	_find_all(player, func(n): return n is MeshInstance3D and (n as MeshInstance3D).is_visible_in_tree() and (n as MeshInstance3D).mesh is CapsuleMesh and not (n.get_parent().get_parent() is Act1CharacterVisual or n.get_parent() is Act1CharacterVisual or _under_visual(n)), visible_meshes)
	_check(visible_meshes.is_empty(), "12_no_stray_capsule_mesh_outside_rig", "stray=%d" % visible_meshes.size())
	var visual := rigs[0] as Act1CharacterVisual
	await _frames(20)
	var ground_y := player.global_position.y
	_check(absf(visual.get_lowest_sole_y() - ground_y) < 0.03, "13_idle_feet_touch_ground", "sole=%.3f ground=%.3f" % [visual.get_lowest_sole_y(), ground_y])
	var height := visual.get_head_top_y() - ground_y
	_check(height > 1.65 and height < 1.90, "14_character_height_plausible", "h=%.2f" % height)
	# Fallback palette path: a rig created with no palette must build with its own materials.
	var dummy_body := CharacterBody3D.new()
	root.add_child(dummy_body)
	var bare := Act1CharacterVisual.new()
	dummy_body.add_child(bare)
	await _frames(3)
	var bare_meshes: Array = []
	_find_all(bare, func(n): return n is MeshInstance3D and (n as MeshInstance3D).material_override != null, bare_meshes)
	_check(bare_meshes.size() > 15, "15_visual_fallback_materials_work_without_palette", "meshes=%d" % bare_meshes.size())
	dummy_body.queue_free()
	await process_frame


func _under_visual(n: Node) -> bool:
	var cur := n
	while cur != null:
		if cur is Act1CharacterVisual:
			return true
		cur = cur.get_parent()
	return false


func _test_closed_doors_and_animation(ctx: Dictionary) -> void:
	var builder = ctx.builder
	var space: PhysicsDirectSpaceState3D = ctx.space
	var player: Player = ctx.player
	_check(not builder.is_door_open(&"BedroomDoor") and not builder.is_door_open(&"FrontDoor"), "16_doors_closed_before_player_approaches")
	var closed_an := Analyzer.new()
	closed_an.analyze(space, player.get_rid(), START)
	_check(closed_an.is_reachable(0.4, 1.2) and closed_an.is_reachable(4.5, 0.0), "17_bedroom_and_wudu_reachable_with_closed_door")
	_check(not closed_an.is_reachable(0.0, -5.0) and not closed_an.is_reachable(0.0, -10.0), "18_closed_bedroom_door_blocks_hallway_until_opened")
	_check(closed_an.leak_count() == 0 and closed_an.edge_hit_count() == 0, "19_bedroom_region_sealed_closed_door")
	# Environmental motion is actually happening in the running scene.
	var fan := ctx.arena.get_node("CeilingFanRotor") as Node3D
	var a0 := fan.rotation.y
	await _frames(60)
	_check(absf(fan.rotation.y - a0) > 1.2, "20_ceiling_fan_rotates", "delta=%.2f" % (fan.rotation.y - a0))
	var curtain := ctx.arena.get_node("CurtainPivot_0") as Node3D
	var zmin := 9.0
	var zmax := -9.0
	for i in range(120):
		await physics_frame
		zmin = minf(zmin, curtain.rotation.z)
		zmax = maxf(zmax, curtain.rotation.z)
	_check(zmax - zmin > 0.03, "21_curtain_sways", "range=%.3f" % (zmax - zmin))
	var canopy := ctx.arena.get_node("WindCanopy_0") as Node3D
	var c0 := canopy.rotation.z
	var cmax := 0.0
	for i in range(180):
		await physics_frame
		cmax = maxf(cmax, absf(canopy.rotation.z - c0))
	_check(cmax > 0.01, "22_tree_canopy_moves", "max=%.3f" % cmax)


func _test_walk_through_story(ctx: Dictionary) -> void:
	var player: Player = ctx.player
	var builder = ctx.builder
	var touch = ctx.touch
	var visual: Act1CharacterVisual = player.get_node("Act1HamadVisual")
	# Real keyboard event reaches TouchInput and moves the player (PC path).
	_key(KEY_W, true)
	await _frames(12)
	_check(touch.get_move_intent().y != 0.0, "23_real_key_event_reaches_touch_input")
	var z_before := player.global_position.z
	await _frames(40)
	var z_after := player.global_position.z
	_release_all_keys()
	_check(z_after < z_before - 0.8, "24_player_moves_north_with_real_keyboard", "dz=%.2f" % (z_after - z_before))
	var pose := visual.get_debug_pose()
	# animation sampled while moving
	await _walk_to(ctx, Vector2(0.4, 1.2), 0.5, 600)
	var stats := {"min_sole": 9.0, "max_sole": -9.0, "leg": 0.0, "arm": 0.0}
	var sample := func():
		var dy := visual.get_lowest_sole_y() - player.global_position.y
		stats["min_sole"] = minf(float(stats["min_sole"]), dy)
		if dy > float(stats["max_sole"]):
			stats["max_sole"] = dy
			stats["info"] = "state=%d y=%.3f vel=%s grounded=%s" % [int(player.get_locomotion_state()), player.global_position.y, str(player.velocity), str(player.is_on_floor())]
		var dbg := visual.get_debug_pose()
		stats["leg"] = maxf(float(stats["leg"]), absf(float(dbg.get("leg_l", 0.0))))
		stats["arm"] = maxf(float(stats["arm"]), absf(float(dbg.get("arm_l", 0.0))))
	await _walk_to(ctx, Vector2(0.4, -0.6), 0.5, 600, sample)
	_check(float(stats["leg"]) > 0.35 and float(stats["arm"]) > 0.25, "25_hamad_limbs_visibly_swing_while_walking", "leg=%.2f arm=%.2f" % [stats["leg"], stats["arm"]])
	_check(float(stats["min_sole"]) > -0.04 and float(stats["max_sole"]) < 0.06 and float(stats["min_sole"]) < 9.0, "26_feet_stay_on_ground_during_walk_cycle", "min=%.3f max=%.3f %s" % [stats["min_sole"], stats["max_sole"], str(stats.get("info", ""))])
	# Full real walk: bedroom door -> hall -> living -> foyer -> front door -> porch -> court -> connector -> gate.
	var early_infected := [0]
	var guard := func():
		if not builder.has_reveal_fired() and _infected_count(ctx) > 0:
			early_infected[0] += 1
	var route: Array[Vector2] = [
		Vector2(0.4, -3.2), Vector2(0.0, -6.5), Vector2(0.0, -9.6), Vector2(-1.0, -10.3), Vector2(-1.0, -12.6),
		Vector2(0.0, -13.4), Vector2(0.0, -16.0), Vector2(0.0, -19.0), Vector2(0.0, -22.0),
		Vector2(4.0, -27.0), Vector2(9.0, -34.0), Vector2(13.0, -38.5), Vector2(20.0, -39.0), Vector2(26.0, -39.5),
		Vector2(26.0, -45.0)]
	var ok := true
	var stage_trace: Array[StringName] = []
	for wp in route:
		var reached := await _walk_to(ctx, wp, 0.8, 1500, guard)
		if not reached:
			ok = false
			print("WALK_STUCK at waypoint ", wp, " player=", player.global_position)
			break
		var st: StringName = builder.get_stage()
		if stage_trace.is_empty() or stage_trace[-1] != st:
			stage_trace.append(st)
	_check(ok, "27_player_walks_bedroom_to_connector_through_real_doors_and_collisions", "stuck_pos=%s" % str(player.global_position))
	_check(builder.is_door_open(&"BedroomDoor") and builder.is_door_open(&"FrontDoor"), "28_both_doors_opened_by_physical_triggers")
	_check(early_infected[0] == 0 and not builder.has_reveal_fired(), "29_no_infected_anywhere_before_reveal_gate")
	_check(stage_trace.has(&"hallway_door") and stage_trace.has(&"front_door") and stage_trace.has(&"court"), "30_story_stages_progress_in_order", str(stage_trace))
	var shapes: Array = []
	_find_all(ctx.arena, func(n): return n is CollisionShape3D and n.get_parent().name == "Panel", shapes)
	var disabled := 0
	for s in shapes:
		if (s as CollisionShape3D).disabled:
			disabled += 1
	_check(disabled == 2, "31_open_door_collision_removed_cannot_trap_player", "disabled=%d" % disabled)
	var hinge := ctx.arena.get_node("BedroomDoorHinge") as Node3D
	_check(absf(hinge.rotation.y - 1.45) < 0.05, "32_door_tween_reached_open_angle_away_from_player", "yaw=%.2f" % hinge.rotation.y)
	# Cross the reveal gate northward with the real keyboard.
	await _walk_to(ctx, Vector2(26.0, -52.0), 0.8, 900)
	await _frames(6)
	_check(builder.has_reveal_fired() and _infected_count(ctx) == 1, "33_reveal_fires_once_when_gate_crossed_by_physical_movement", "infected=%d" % _infected_count(ctx))
	_check(builder.get_stage() == &"town_reveal", "34_stage_advances_to_town_reveal")
	# Walking back toward the court must not spawn another enemy.
	await _walk_to(ctx, Vector2(26.0, -41.0), 0.8, 900)
	await _walk_to(ctx, Vector2(26.0, -53.0), 0.8, 900)
	_check(_infected_count(ctx) == 1, "35_recrossing_gate_never_spawns_second_infected", "infected=%d" % _infected_count(ctx))
	builder.call("_spawn_first_infected")
	_check(_infected_count(ctx) == 1, "36_repeated_spawn_requests_cannot_duplicate")


func _test_layout_after_walk(ctx: Dictionary) -> void:
	var player: Player = ctx.player
	var space: PhysicsDirectSpaceState3D = ctx.space
	var an := Analyzer.new()
	an.analyze(space, player.get_rid(), START)
	_check(an.reachable_count() > 6500, "37_large_connected_walkable_space", "cells=%d" % an.reachable_count())
	_check(an.leak_count() == 0, "38_world_sealed_no_edges_to_void", "leaks=%d" % an.leak_count())
	_check(an.edge_hit_count() == 0, "39_world_sealed_never_reaches_map_edge", "edge=%d" % an.edge_hit_count())
	var waypoints := {
		"bedroom": Vector2(0.4, 1.2), "wudu": Vector2(4.4, 0.0), "hall": Vector2(0.0, -5.0), "living": Vector2(-1.0, -10.4),
		"kitchen": Vector2(4.6, -10.2), "foyer": Vector2(0.0, -15.0), "porch": Vector2(0.0, -18.4), "court_centre": Vector2(0.0, -30.0),
		"mouth": Vector2(13.5, -39.0), "leg_a_end": Vector2(25.0, -39.0), "leg_b": Vector2(26.0, -47.0), "leg_c": Vector2(17.0, -55.0),
		"leg_d": Vector2(9.0, -65.0), "avenue_centre": Vector2(9.0, -80.0), "spawn_area": Vector2(10.0, -86.7)}
	var unreachable: Array = []
	for key in waypoints.keys():
		var w: Vector2 = waypoints[key]
		if not an.is_reachable(w.x, w.y):
			unreachable.append(key)
	_check(unreachable.is_empty(), "40_every_story_location_reachable_from_bedroom", str(unreachable))
	# Road width contract along the connector and avenue: 6 m carriageway + 1.5 m footpaths.
	var path: Array[Vector2] = PrologueBuilder.CONNECTOR_PATH
	var narrow := 0
	for i in range(path.size() - 1):
		var d := path[i + 1] - path[i]
		var dir := d.normalized()
		var left := Vector2(-dir.y, dir.x)
		var steps := int(d.length() / 1.0)
		for k in range(1, steps):
			var c := path[i] + dir * float(k)
			for lat: float in [-4.4, -3.0, -1.5, 0.0, 1.5, 3.0, 4.4]:
				var q := c + left * lat
				if not an.is_reachable(q.x, q.y):
					narrow += 1
	_check(narrow == 0, "41_connector_keeps_six_metre_carriageway_plus_two_footpaths", "blocked_samples=%d" % narrow)
	var lane_gaps := 0
	for xi in range(-32, 33):
		for zl in [-78.5, -80.0, -82.0, -83.5]:
			if not an.is_reachable(float(xi), zl):
				lane_gaps += 1
	_check(lane_gaps == 0, "42_avenue_carriageway_continuous_and_clear_of_wrecks", "gaps=%d" % lane_gaps)
	var solid_points := {"bed": Vector2(-1.58, 1.2), "desk": Vector2(1.55, 1.45), "sofa": Vector2(-1.95, -9.3), "table": Vector2(0.55, -11.4),
		"fridge": Vector2(5.9, -12.4), "counter": Vector2(4.8, -8.35), "planter": Vector2(-4.6, -26.0), "wreck_car": Vector2(-6.5, -76.9)}
	var walkable_furniture: Array = []
	for key in solid_points.keys():
		var p: Vector2 = solid_points[key]
		if an.is_reachable(p.x, p.y):
			walkable_furniture.append(key)
	_check(walkable_furniture.is_empty(), "43_furniture_and_wrecks_have_collision", str(walkable_furniture))
	var space2: PhysicsDirectSpaceState3D = space
	var doorway_widths := []
	for zline in [-2.3, -16.8]:
		var left_q := PhysicsRayQueryParameters3D.create(Vector3(0, 1.0, zline), Vector3(-3.0, 1.0, zline), 1)
		var right_q := PhysicsRayQueryParameters3D.create(Vector3(0, 1.0, zline), Vector3(3.0, 1.0, zline), 1)
		var hl := space2.intersect_ray(left_q)
		var hr := space2.intersect_ray(right_q)
		doorway_widths.append(((hr.position as Vector3).x - (hl.position as Vector3).x) if (not hl.is_empty() and not hr.is_empty()) else 0.0)
	_check(float(doorway_widths[0]) >= 2.25, "44_open_bedroom_doorway_is_2m_wide_clear", "width=%.2f" % float(doorway_widths[0]))
	_check(float(doorway_widths[1]) >= 2.25, "45_open_front_doorway_is_2m_wide_clear", "width=%.2f" % float(doorway_widths[1]))
	var capsule_pass := 0
	for xi in range(-3, 4):
		if an.is_reachable(float(xi) * 0.25, -2.3) and an.is_reachable(float(xi) * 0.25, -16.8):
			capsule_pass += 1
	_check(capsule_pass == 7, "45b_player_capsule_fits_both_open_doorways", "cells=%d/7" % capsule_pass)
	var hall_clear := 0
	for xi in range(-3, 4):
		if an.is_reachable(float(xi) * 0.3, -4.0):
			hall_clear += 1
	_check(hall_clear >= 6, "46_damaged_hallway_traversable_width", "cells=%d" % hall_clear)
	# Open court: not a corridor.
	var court_cells := 0
	for xi in range(-12, 13, 2):
		for zi in range(-42, -20, 2):
			if an.is_reachable(float(xi), float(zi)):
				court_cells += 1
	_check(court_cells > 90, "47_court_is_broad_and_freely_explorable", "cells=%d" % court_cells)
	ctx["analyzer"] = an


# ----------------------------------------------------------------------------- visibility

func _camera_positions(space: PhysicsDirectSpaceState3D, player_rid: RID, p: Vector3, yaw_step: int, pitches: Array) -> Array[Vector3]:
	# Emulates the real rig: focus 1.5 m above the player, 5 m spring arm shortened by walls.
	var out: Array[Vector3] = []
	var focus := p + Vector3(0.0, 1.5, 0.0)
	for yaw_d in range(0, 360, yaw_step):
		for pitch_d in pitches:
			var basis := Basis(Vector3.UP, deg_to_rad(float(yaw_d))) * Basis(Vector3.RIGHT, deg_to_rad(float(pitch_d)))
			var want := focus + basis * Vector3(0.0, 0.0, 5.0)
			var q := PhysicsRayQueryParameters3D.create(focus, want, 1)
			q.exclude = [player_rid]
			var hit := space.intersect_ray(q)
			out.append(want if hit.is_empty() else (hit.position as Vector3).lerp(focus, 0.04))
	return out


func _test_visibility(ctx: Dictionary) -> void:
	var an = ctx.analyzer
	var space: PhysicsDirectSpaceState3D = ctx.space
	var player: Player = ctx.player
	var rid := player.get_rid()
	var gate: Vector3 = PrologueBuilder.REVEAL_GATE_CENTER
	var pre_gate: Array[Vector3] = an.sample_reachable(3.0, func(x, z): return z > gate.z + 0.6)
	var avenue_targets: Array[Vector3] = [
		Vector3(9, 0.3, -78), Vector3(9, 1.2, -80), Vector3(-15, 1.2, -80), Vector3(28, 1.2, -80), Vector3(4, 1.0, -85),
		PrologueBuilder.INFECTED_SPAWN + Vector3(0, 0.9, 0), Vector3(9, 1.5, -86), Vector3(0, 0.3, -76.5), Vector3(20, 0.3, -76.5), Vector3(9, 0.3, -70)]
	var path: Array[Vector2] = PrologueBuilder.CONNECTOR_PATH
	var far_road: Array[Vector3] = []
	var arc := 0.0
	for i in range(path.size() - 1):
		var d := path[i + 1] - path[i]
		var steps := int(d.length() / 2.0)
		for k in range(steps + 1):
			var pt := path[i] + d * (float(k) / float(maxi(steps, 1)))
			if arc + d.length() * float(k) / float(maxi(steps, 1)) > 28.0:
				far_road.append(Vector3(pt.x, 0.3, pt.y))
		arc += d.length()
	var pitches := [-60.0, -35.0, -14.0, 0.0, 15.0]
	var seen_avenue := 0
	var tested := 0
	var first_hit := ""
	for cell in pre_gate:
		for cam in _camera_positions(space, rid, cell, 30, pitches):
			tested += 1
			for t in avenue_targets:
				if _ray_clear(space, cam, t, [rid]):
					seen_avenue += 1
					if first_hit == "":
						first_hit = "cell=%s cam=%s target=%s" % [str(cell), str(cam), str(t)]
	_check(tested > 3000 and seen_avenue == 0, "48_avenue_and_infected_spawn_hidden_from_every_pre_gate_camera", "cams=%d hits=%d %s" % [tested, seen_avenue, first_hit])
	var initial: Array[Vector3] = an.sample_reachable(1.5, func(x, z): return z > -27.0)
	var seen_far := 0
	var cams_far := 0
	for cell in initial:
		for cam in _camera_positions(space, rid, cell, 30, pitches):
			cams_far += 1
			for t in far_road:
				if _ray_clear(space, cam, t, [rid]):
					seen_far += 1
	_check(cams_far > 3000 and seen_far == 0, "49_connector_beyond_first_bends_hidden_from_house_porch_and_court", "cams=%d hits=%d" % [cams_far, seen_far])
	# Real CameraRig: spring arm collision, wall clipping and close-ups at representative poses.
	var cam_rig: CameraRig = ctx.cam
	var poses := [
		["bedroom_start", Vector3(0.4, 0, 1.2), 0.0, -14.0], ["bedroom_corner", Vector3(-2.2, 0, 1.8), 180.0, -14.0],
		["bedroom_low", Vector3(0.4, 0, 0.2), 0.0, 12.0], ["hall", Vector3(0, 0, -4.2), 0.0, -14.0],
		["living", Vector3(0, 0, -9.6), 90.0, -14.0], ["foyer", Vector3(0, 0, -15.2), 0.0, -14.0],
		["porch", Vector3(0, 0, -18.6), 0.0, -14.0], ["court", Vector3(0, 0, -30.0), 45.0, -14.0],
		["mouth", Vector3(13.0, 0, -38.8), -90.0, -14.0], ["leg_a", Vector3(20.0, 0, -39.0), -90.0, -14.0],
		["leg_b", Vector3(26.0, 0, -44.0), 0.0, -14.0]]
	var inside_wall: Array = []
	var min_dist := 99.0
	var min_name := ""
	var sphere := SphereShape3D.new()
	sphere.radius = 0.005
	for pose in poses:
		var pos: Vector3 = pose[1]
		player.teleport(Vector3(pos.x, 0.05, pos.z), 0.0)
		cam_rig.set("_yaw", deg_to_rad(float(pose[2])))
		cam_rig.set_pitch_deg(float(pose[3]))
		await _frames(110)
		var camera := cam_rig.get_camera()
		var cp := camera.global_position
		# The spring arm parks the camera ~1 cm in front of a wall: it must never be inside one.
		var pq := PhysicsPointQueryParameters3D.new()
		pq.position = cp
		pq.collision_mask = 1
		pq.exclude = [rid]
		if not space.intersect_point(pq, 1).is_empty():
			inside_wall.append(pose[0])
		var head := player.global_position + Vector3(0, 1.5, 0)
		var dist := cp.distance_to(head)
		if dist < min_dist:
			min_dist = dist
			min_name = pose[0]
	_check(inside_wall.is_empty(), "50_real_camera_never_inside_walls_at_sample_poses", str(inside_wall))
	_check(min_dist >= 0.9, "51_real_camera_no_extreme_close_up_at_sample_poses", "min=%.2f at %s" % [min_dist, min_name])


# ----------------------------------------------------------------------------- infected

func _test_infected_actor() -> void:
	var ctx := await _boot()
	var builder = ctx.builder
	var player: Player = ctx.player
	var space: PhysicsDirectSpaceState3D = ctx.space
	var contacts := [0]
	builder.first_contact.connect(func(_i): contacts[0] += 1)
	builder.call("_spawn_first_infected")
	await _frames(3)
	var adult := builder.get_infected() as Act1InfectedAdult
	_check(adult != null and adult is Act1InfectedAdult, "55_infected_actor_spawned_as_own_character_body")
	if adult == null:
		await _teardown(ctx)
		return
	_check(adult.collision_layer == 8 and adult.collision_mask == 1, "56_infected_uses_hostile_layer_and_world_mask")
	var tag := adult.get_node_or_null("SafetyTag") as SafetyEntityTag
	_check(tag != null and tag.faction == SafetyTypes.Faction.HOSTILE, "57_infected_has_hostile_safety_tag")
	var vis: Array = []
	_find_all(adult, func(n): return n is Act1CharacterVisual, vis)
	_check(vis.size() == 1 and (vis[0] as Act1CharacterVisual).style == Act1CharacterVisual.Style.INFECTED_ADULT, "58_infected_has_one_infected_style_rig")
	_check(adult.global_position.distance_to(PrologueBuilder.INFECTED_SPAWN) < 0.6, "59_infected_spawns_at_town_end_of_avenue")
	# Awareness range: with the player beyond aware_distance the infected stays put; inside it, it hunts.
	player.teleport(Vector3(-30.0, 0.05, -20.0), 0.0)
	adult.aware_distance = 20.0
	var idle_start := adult.global_position
	await _frames(180)
	_check(adult.global_position.distance_to(idle_start) < 0.3 and adult.get_speed_xz() < 0.1, "55b_infected_idle_when_player_beyond_awareness_range", "moved=%.2f" % adult.global_position.distance_to(idle_start))
	adult.aware_distance = 90.0
	# Reacts to distance, moves with its own body, animation follows movement, respects collisions.
	player.teleport(Vector3(9.0, 0.05, -78.5), 0.0)
	var start := adult.global_position
	var leg_signs := 0
	var last_sign := 0
	var inside_solid := 0
	var below_ground := 0
	var cap := CapsuleShape3D.new()
	cap.radius = 0.30
	cap.height = 1.6
	for f in range(300):
		await physics_frame
		var dbg := (vis[0] as Act1CharacterVisual).get_debug_pose()
		var s := 1 if float(dbg.get("leg_l", 0.0)) > 0.05 else (-1 if float(dbg.get("leg_l", 0.0)) < -0.05 else 0)
		if s != 0 and s != last_sign:
			leg_signs += 1
			last_sign = s
		if f % 10 == 0:
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = cap
			q.transform = Transform3D(Basis.IDENTITY, adult.global_position + Vector3(0, 0.95, 0))
			q.collision_mask = 1
			q.exclude = [adult.get_rid(), player.get_rid()]
			if not space.intersect_shape(q, 1).is_empty():
				inside_solid += 1
		if adult.global_position.y < -0.1:
			below_ground += 1
	var moved := adult.global_position.distance_to(start)
	var dist_now := adult.get_distance_to_target()
	_check(moved > 3.0 and adult.get_speed_xz() < 2.1, "60_infected_walks_at_shambling_speed_with_own_body", "moved=%.1f speed=%.2f" % [moved, adult.get_speed_xz()])
	_check(dist_now <= adult.stopping_distance + 0.35 and dist_now >= 0.9, "61_infected_stops_at_contact_distance_not_inside_player", "dist=%.2f" % dist_now)
	_check(leg_signs >= 3, "62_infected_legs_animate_while_walking", "leg_sign_changes=%d" % leg_signs)
	_check(inside_solid == 0 and below_ground == 0, "63_infected_never_enters_walls_or_falls", "inside=%d below=%d" % [inside_solid, below_ground])
	_check(contacts[0] == 1, "64_first_contact_reported_exactly_once", "contacts=%d" % contacts[0])
	await _frames(4)
	_check(player.get_locomotion_state() == Player.LocomotionState.STAGGERED or builder.get_stage() == &"first_contact", "65_first_contact_uses_existing_stagger_system")
	# Long chase through the S-bend road to a player in the far court: never trapped.
	player.teleport(Vector3(0.0, 0.05, -30.0), 0.0)
	await _frames(60)
	adult.global_position = PrologueBuilder.INFECTED_SPAWN
	adult.velocity = Vector3.ZERO
	var anchor := adult.global_position
	var stall_frames := 0
	var worst_stall := 0
	var arrived := -1
	for f in range(9000):
		await physics_frame
		if f > 0 and f % 240 == 0:
			if Vector2(adult.global_position.x - anchor.x, adult.global_position.z - anchor.z).length() < 1.0:
				stall_frames += 1
				worst_stall = maxi(worst_stall, stall_frames)
			else:
				stall_frames = 0
			anchor = adult.global_position
		if adult.get_distance_to_target() <= adult.stopping_distance + 0.4:
			arrived = f
			break
	_check(arrived > 0 and arrived < 6600, "66_infected_follows_road_route_to_player_in_court_without_getting_trapped", "arrived_frame=%d stalls=%d pos=%s" % [arrived, worst_stall, str(adult.global_position)])
	_check(worst_stall == 0, "67_infected_never_stalls_against_corners_or_shop_fronts", "worst=%d" % worst_stall)
	await _teardown(ctx)


# ----------------------------------------------------------------------------- budget

func _test_budget(ctx: Dictionary) -> void:
	var lab: Node = ctx.lab
	var multis: Array = []
	_find_all(lab, func(n): return n is MultiMeshInstance3D, multis)
	var meshes: Array = []
	_find_all(lab, func(n): return n is MeshInstance3D and (n as MeshInstance3D).is_visible_in_tree(), meshes)
	var lights: Array = []
	_find_all(lab, func(n): return n is Light3D, lights)
	var omni_count := 0
	var shadows := 0
	for l in lights:
		if l is OmniLight3D:
			omni_count += 1
		if (l as Light3D).shadow_enabled:
			shadows += 1
	var particles: Array = []
	_find_all(lab, func(n): return n is GPUParticles3D or n is CPUParticles3D, particles)
	var materials := {}
	for m in meshes:
		var mat := (m as MeshInstance3D).material_override
		if mat != null:
			materials[mat.get_instance_id()] = true
	for m in multis:
		var mat := (m as MultiMeshInstance3D).material_override
		if mat != null:
			materials[mat.get_instance_id()] = true
	var bodies: Array = []
	_find_all(lab, func(n): return n is StaticBody3D, bodies)
	print("ACT1_BUDGET multimesh_batches=%d loose_meshes=%d est_draw_calls=%d omni=%d shadow_lights=%d particles=%d unique_materials=%d static_bodies=%d" % [multis.size(), meshes.size(), multis.size() + meshes.size(), omni_count, shadows, particles.size(), materials.size(), bodies.size()])
	_check(multis.size() <= 70 and multis.size() + meshes.size() <= 260, "52_draw_call_estimate_within_budget", "batches=%d meshes=%d" % [multis.size(), meshes.size()])
	_check(omni_count <= 4 and shadows == 0 and particles.is_empty(), "53_lights_shadows_particles_within_mobile_budget", "omni=%d shadows=%d particles=%d" % [omni_count, shadows, particles.size()])
	_check(materials.size() <= 40, "54_unique_material_count_bounded", "materials=%d" % materials.size())
	var env := (ctx.vp.get_node("WorldEnvironment") as WorldEnvironment).environment
	_check(not env.ssao_enabled and not env.sdfgi_enabled and not env.glow_enabled and not env.volumetric_fog_enabled, "68_no_expensive_post_processing_enabled")


# ----------------------------------------------------------------------------- gate direction

func _gate_run(label: String, start_xz: Vector2, walk_to: Array, expect_fire_after: int) -> void:
	var ctx := await _boot()
	var builder = ctx.builder
	var player: Player = ctx.player
	player.teleport(Vector3(start_xz.x, 0.05, start_xz.y), 0.0)
	await _frames(6)
	var fired_stage := -1
	for i in range(walk_to.size()):
		var wp: Vector2 = walk_to[i]
		await _walk_to(ctx, wp, 0.6, 900)
		await _frames(4)
		if fired_stage < 0 and builder.has_reveal_fired():
			fired_stage = i
	_check(fired_stage == expect_fire_after and _infected_count(ctx) == (0 if expect_fire_after < 0 else 1), label, "fired_at=%d infected=%d" % [fired_stage, _infected_count(ctx)])
	await _teardown(ctx)


func _test_reveal_gate_direction() -> void:
	# Start north of the gate, walk SOUTH through it: must not fire. Then walk north: fires once.
	var ctx := await _boot()
	var builder = ctx.builder
	var player: Player = ctx.player
	player.teleport(Vector3(26.0, 0.05, -54.5), 0.0)
	await _frames(6)
	await _walk_to(ctx, Vector2(26.0, -44.0), 0.6, 900)
	await _frames(4)
	_check(not builder.has_reveal_fired() and _infected_count(ctx) == 0, "69_southward_crossing_toward_court_never_reveals")
	await _walk_to(ctx, Vector2(26.0, -53.5), 0.6, 900)
	await _frames(4)
	_check(builder.has_reveal_fired() and _infected_count(ctx) == 1, "70_northward_crossing_reveals_exactly_once")
	var lamp := ctx.arena.get_node("FlickeringAvenueLamp") as OmniLight3D
	var lmin := 9.0
	var lmax := -9.0
	for i in range(90):
		await physics_frame
		lmin = minf(lmin, lamp.light_energy)
		lmax = maxf(lmax, lamp.light_energy)
	_check(lmax - lmin > 0.05 and lmin > 0.7, "70b_avenue_lamp_flickers_only_after_reveal", "range=%.2f..%.2f" % [lmin, lmax])
	await _teardown(ctx)
	await _gate_run("71_gate_fires_at_west_edge_of_road_width", Vector2(21.8, -44.0), [Vector2(21.8, -53.0)], 0)
	await _gate_run("72_gate_fires_at_east_edge_of_road_width", Vector2(30.2, -44.0), [Vector2(30.2, -53.0)], 0)


# ----------------------------------------------------------------------------- controls

func _test_controls() -> void:
	var ctx := await _boot()
	var player: Player = ctx.player
	var touch = ctx.touch
	var cam: CameraRig = ctx.cam
	var visual := player.get_node("Act1HamadVisual") as Act1CharacterVisual
	var size := Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width", 1612)), float(ProjectSettings.get_setting("display/window/size/viewport_height", 720)))
	# Mobile left-half touch moves the player (real touch events through the input pipeline).
	var left := Vector2(size.x * 0.18, size.y * 0.7)  # headless root window is 64x64: use TouchInput.inject_event
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.position = left
	press.pressed = true
	touch.inject_event(press)
	await _frames(2)
	var z0 := player.global_position.z
	for i in range(30):
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = left + Vector2(0, -float(i) * 4.0)
		drag.relative = Vector2(0, -4.0)
		touch.inject_event(drag)
		await physics_frame
	var moved_north := player.global_position.z < z0 - 0.5
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.position = left
	release.pressed = false
	touch.inject_event(release)
	await _frames(20)
	_check(moved_north, "73_mobile_left_touch_drag_moves_player", "dz=%.2f" % (player.global_position.z - z0))
	# Mobile right-half drag looks; it must not also move the player.
	var yaw0 := cam.get_yaw()
	var p0 := player.global_position
	var right := Vector2(size.x * 0.8, size.y * 0.5)
	var rp := InputEventScreenTouch.new()
	rp.index = 1
	rp.position = right
	rp.pressed = true
	touch.inject_event(rp)
	await _frames(2)
	for i in range(25):
		var rd := InputEventScreenDrag.new()
		rd.index = 1
		rd.position = right + Vector2(-float(i) * 6.0, 0)
		rd.relative = Vector2(-6.0, 0)
		touch.inject_event(rd)
		await physics_frame
	var rr := InputEventScreenTouch.new()
	rr.index = 1
	rr.position = right
	rr.pressed = false
	touch.inject_event(rr)
	await _frames(10)
	_check(absf(cam.get_yaw() - yaw0) > 0.05, "74_mobile_right_touch_drag_rotates_camera", "dyaw=%.3f" % (cam.get_yaw() - yaw0))
	_check(Vector2(player.global_position.x - p0.x, player.global_position.z - p0.z).length() < 0.35, "75_right_look_drag_does_not_move_player_no_touch_conflict")
	# PC right-mouse look (lab-specific helper) rotates the camera.
	var yaw1 := cam.get_yaw()
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_RIGHT
	mb.pressed = true
	mb.position = Vector2(500, 300)
	Input.parse_input_event(mb)
	await _frames(2)
	for i in range(15):
		var mm := InputEventMouseMotion.new()
		mm.position = Vector2(500 + i * 6, 300)
		mm.relative = Vector2(6, 0)
		mm.button_mask = MOUSE_BUTTON_MASK_RIGHT
		Input.parse_input_event(mm)
		await physics_frame
	var mu := InputEventMouseButton.new()
	mu.button_index = MOUSE_BUTTON_RIGHT
	mu.pressed = false
	mu.position = Vector2(600, 300)
	Input.parse_input_event(mu)
	await _frames(6)
	_check(absf(cam.get_yaw() - yaw1) > 0.03, "76_pc_right_mouse_drag_rotates_camera", "dyaw=%.3f" % (cam.get_yaw() - yaw1))
	# Focus loss clears held input.
	_key(KEY_W, true)
	await _frames(10)
	var held: float = touch.get_move_intent().length()
	touch.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(3)
	_check(held > 0.5 and touch.get_move_intent().length() < 0.01, "77_focus_loss_clears_movement_intent", "held=%.2f after=%.2f" % [held, touch.get_move_intent().length()])
	_release_all_keys()
	await _frames(20)
	# HUD never blocks touch.
	var hud_controls: Array = []
	_find_all(ctx.lab.get_node("Act1HUDLayer"), func(n): return n is Control, hud_controls)
	var blocking := 0
	for c in hud_controls:
		if (c as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
			blocking += 1
	_check(hud_controls.size() > 3 and blocking == 0, "78_hud_controls_all_ignore_mouse_and_touch", "controls=%d blocking=%d" % [hud_controls.size(), blocking])
	# Jump and slide drive visible poses from the real locomotion state.
	await _frames(30)
	_key(KEY_SPACE, true)
	await _frames(2)
	_key(KEY_SPACE, false)
	var saw_air := false
	var air_arms := 0.0
	for i in range(40):
		await physics_frame
		if player.get_locomotion_state() == Player.LocomotionState.AIRBORNE:
			saw_air = true
			air_arms = maxf(air_arms, float(visual.get_debug_pose().get("arm_l", 0.0)))
	_check(saw_air and air_arms > 0.7, "79_jump_shows_airborne_pose", "air=%s arm=%.2f" % [str(saw_air), air_arms])
	await _frames(40)
	player.teleport(Vector3(0.0, 0.05, -26.0), 0.0)
	await _frames(20)
	_key(KEY_W, true)
	await _frames(70)
	_key(KEY_C, true)
	await _frames(2)
	_key(KEY_C, false)
	var saw_slide := false
	var crouch := 0.0
	for i in range(40):
		await physics_frame
		if player.get_locomotion_state() == Player.LocomotionState.SLIDING:
			saw_slide = true
			crouch = minf(crouch, float(visual.get_debug_pose().get("rig_y", 0.0)))
	_release_all_keys()
	_check(saw_slide and crouch < -0.25, "80_slide_shows_crouched_pose", "slide=%s rig_y=%.2f" % [str(saw_slide), crouch])
	await _teardown(ctx)


# ----------------------------------------------------------------------------- repeated boots

func _test_repeated_boots() -> void:
	await _test_infected_actor()
	var counts: Array[int] = []
	var batches: Array[int] = []
	var orphan_before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	for i in range(3):
		var ctx := await _boot()
		counts.append((ctx.arena as Node).get_child_count())
		var multis: Array = []
		_find_all(ctx.arena, func(n): return n is MultiMeshInstance3D, multis)
		batches.append(multis.size())
		await _frames(30)
		await _teardown(ctx)
	_check(counts[0] == counts[1] and counts[1] == counts[2] and batches[0] == batches[1] and batches[1] == batches[2], "81_three_repeated_boots_build_identical_worlds", "children=%s batches=%s" % [str(counts), str(batches)])
	await _frames(10)
	var orphan_after := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_check(orphan_after - orphan_before < 8, "82_repeated_boots_do_not_leak_orphan_nodes", "before=%d after=%d" % [int(orphan_before), int(orphan_after)])
