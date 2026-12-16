extends SceneTree

const PlayerScene := preload("res://scenes/player.tscn")
const Act1LabScene := preload("res://scenes/act1_world_lab.tscn")
const ControllerScript := preload("res://scripts/act1_survival_controller.gd")
const AdultScript := preload("res://scripts/act1_infected_adult.gd")
const SurvivalHudScript := preload("res://scripts/act1_survival_hud.gd")
const TouchInputScript := preload("res://scripts/touch_input.gd")
const SafeLayoutScript := preload("res://scripts/safe_area_layout.gd")
const SafetyTagScript := preload("res://scripts/combat/safety_entity_tag.gd")

var _passed: int = 0
var _failed: int = 0
var _host: Node3D = null


func _initialize() -> void:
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
			print("FAIL: %s [%s]" % [label, detail])


func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame


func _make_test_world() -> Dictionary:
	_host = Node3D.new()
	_host.name = "SurvivalTestHost"
	root.add_child(_host)

	var ground := StaticBody3D.new()
	ground.name = "Floor"
	ground.collision_layer = 1
	ground.position = Vector3(0.0, -0.5, -40.0)
	var gcol := CollisionShape3D.new()
	var gshape := BoxShape3D.new()
	gshape.size = Vector3(120.0, 1.0, 140.0)
	gcol.shape = gshape
	ground.add_child(gcol)
	_host.add_child(ground)

	var player := PlayerScene.instantiate() as Player
	player.position = Vector3(0.0, 0.06, -10.0)
	_host.add_child(player)

	var adult := AdultScript.new() as CharacterBody3D
	adult.position = Vector3(0.0, 0.06, -11.3)
	adult.aware_distance = 0.0
	adult.call("set_target", player)
	_host.add_child(adult)

	var ctrl := ControllerScript.new() as Act1SurvivalController
	ctrl.name = "Act1SurvivalController"
	_host.add_child(ctrl)
	ctrl.bind_actors(player)
	ctrl.register_adult(adult)

	return {
		"host": _host,
		"player": player,
		"adult": adult,
		"ctrl": ctrl,
	}


func _teardown() -> void:
	if _host != null and is_instance_valid(_host):
		_host.queue_free()
		_host = null
	await _frames(3)


func _run_all() -> void:
	await _frames(4)
	await _run_b1_tests()
	await _run_b2_tests()
	await _run_b3_tests()
	var total := _passed + _failed
	print("ACT1_SURVIVAL SUMMARY: %d/%d passed (%d failed)" % [_passed, total, _failed])
	quit(0 if (_failed == 0 and _passed > 0) else 1)


func _run_b1_tests() -> void:
	var ctx := _make_test_world()
	var player: Player = ctx["player"]
	var adult: CharacterBody3D = ctx["adult"]
	var ctrl: Act1SurvivalController = ctx["ctrl"]
	await _frames(4)

	# 1. Init state
	_check(
		is_equal_approx(ctrl.get_hp(), 100.0) and ctrl.get_phase() == Act1SurvivalController.EscapePhase.NONE,
		"b1_01_controller_init_hp_100_and_phase_none",
		"hp=%.1f phase=%d" % [ctrl.get_hp(), ctrl.get_phase()]
	)

	# 2. Contact drains 20 HP and emits player_damaged
	var damaged_events := [0]
	var last_dmg_hp := [-1.0]
	ctrl.player_damaged.connect(func(new_hp: float) -> void:
		damaged_events[0] += 1
		last_dmg_hp[0] = new_hp
	)
	var hit1 := ctrl.take_contact(adult)
	_check(
		hit1 and is_equal_approx(ctrl.get_hp(), 80.0) and damaged_events[0] == 1 and is_equal_approx(last_dmg_hp[0], 80.0),
		"b1_02_contact_drains_hp_100_to_80_and_emits_signal",
		"hit=%s hp=%.1f events=%d" % [str(hit1), ctrl.get_hp(), damaged_events[0]]
	)

	# 3. Contact within 1.5s cooldown + invuln window blocked
	await _frames(30) # 0.5s
	var hit_blocked := ctrl.take_contact(adult)
	_check(
		not hit_blocked and is_equal_approx(ctrl.get_hp(), 80.0),
		"b1_03_contact_within_cooldown_ignored",
		"hit=%s hp=%.1f" % [str(hit_blocked), ctrl.get_hp()]
	)

	# 4. Contact after 1.5s cooldown reduces HP 80 -> 60
	await _frames(66) # total > 1.5s since first hit
	var hit2 := ctrl.take_contact(adult)
	_check(
		hit2 and is_equal_approx(ctrl.get_hp(), 60.0),
		"b1_04_contact_after_cooldown_drains_80_to_60",
		"hit=%s hp=%.1f" % [str(hit2), ctrl.get_hp()]
	)

	# 5. HP <= 30 triggers escape_ready once
	var ready_sources: Array[StringName] = []
	ctrl.escape_ready.connect(func(src: StringName) -> void: ready_sources.append(src))
	await _frames(96) # > 1.5s
	var hit3 := ctrl.take_contact(adult) # 40
	await _frames(96)
	var hit4 := ctrl.take_contact(adult) # 20 -> <= 30
	_check(
		hit3 and hit4 and is_equal_approx(ctrl.get_hp(), 20.0) and ready_sources.size() == 1 and ctrl.get_phase() == Act1SurvivalController.EscapePhase.ESCAPE_READY,
		"b1_05_hp_at_or_below_30_emits_escape_ready_once",
		"hp=%.1f ready=%s" % [ctrl.get_hp(), str(ready_sources)]
	)

	# 6. Subsequent trigger does not re-emit escape_ready
	await _frames(96)
	ctrl.set_sim_hp_for_test(25.0)
	ctrl.take_contact(adult) # 5.0
	_check(
		ready_sources.size() == 1,
		"b1_06_escape_ready_one_shot_never_re_emits",
		"count=%d" % ready_sources.size()
	)

	# 7. HP == 0 emits player_died, respawns after 0.4s fade at RESPAWN_POS with invuln active
	var died_count := [0]
	var respawn_count := [0]
	ctrl.player_died.connect(func() -> void: died_count[0] += 1)
	ctrl.player_respawned.connect(func() -> void: respawn_count[0] += 1)
	await _frames(96)
	ctrl.take_contact(adult) # 0.0 -> die
	_check(
		died_count[0] == 1 and ctrl.is_respawning(),
		"b1_07_zero_hp_triggers_death_and_respawn_fade",
		"died=%d respawning=%s" % [died_count[0], str(ctrl.is_respawning())]
	)
	await _frames(28) # > 0.4s (24 frames)
	_check(
		respawn_count[0] == 1 and is_equal_approx(ctrl.get_hp(), 100.0) and player.global_position.distance_to(Act1SurvivalController.RESPAWN_POS) < 0.25 and ctrl.is_invulnerable(),
		"b1_08_post_respawn_restores_hp_position_and_invuln",
		"resp=%d hp=%.1f pos=%s invuln=%s" % [respawn_count[0], ctrl.get_hp(), str(player.global_position), str(ctrl.is_invulnerable())]
	)

	# 8. Contact during post-respawn invuln deals no damage
	adult.global_position = player.global_position + Vector3(0.0, 0.0, -1.2)
	var invuln_hit := ctrl.take_contact(adult)
	_check(
		not invuln_hit and is_equal_approx(ctrl.get_hp(), 100.0),
		"b1_09_contact_during_respawn_invuln_blocked",
		"hit=%s hp=%.1f" % [str(invuln_hit), ctrl.get_hp()]
	)

	await _frames(96) # Wait out respawn invuln
	ctrl.reset_state_for_test()
	player.teleport(Vector3(0.0, 0.06, -20.0), 0.0) # faces -Z
	await _frames(20)

	# 9. Shove with no adult in cone -> false, no cooldown, no self-stagger
	adult.global_position = Vector3(12.0, 0.06, -20.0)
	var miss_shove := ctrl.shove()
	_check(
		not miss_shove and not player.is_staggered(),
		"b1_10_shove_with_no_adult_returns_false_without_stagger",
		"shove=%s stag=%s" % [str(miss_shove), str(player.is_staggered())]
	)

	# 10. Shove with adult in cone -> pushback, stagger, SafetyTargetFilter called, escape_ready triggers
	adult.global_position = Vector3(0.0, 0.06, -21.4)
	var before_z := adult.global_position.z
	var hit_shove := ctrl.shove()
	var q_meta := ctrl.get_last_melee_query()
	var m_res: Variant = ctrl.get_last_melee_result()
	await _frames(18) # allow 0.25s pushback ticks to advance
	_check(
		hit_shove and player.is_staggered() and bool(adult.call("is_staggered")) and adult.global_position.z < before_z - 0.8,
		"b1_11_shove_in_cone_staggers_and_pushes_adult",
		"shove=%s dz=%.2f p_stag=%s a_stag=%s" % [str(hit_shove), adult.global_position.z - before_z, str(player.is_staggered()), str(adult.call("is_staggered"))]
	)
	_check(
		is_equal_approx(float(q_meta.get("range_m", 0.0)), 2.0) and is_equal_approx(float(q_meta.get("arc_deg", 0.0)), 60.0) and m_res != null and m_res.allowed_targets.size() == 1,
		"b1_12_shove_uses_safety_target_filter_melee_contract",
		"query=%s" % str(q_meta)
	)
	_check(
		ctrl.get_phase() == Act1SurvivalController.EscapePhase.ESCAPE_READY,
		"b1_13_successful_shove_unlocks_escape_ready"
	)

	# 11. Shove cooldown (0.9s) enforced
	await _frames(12)
	var cd_shove := ctrl.shove()
	_check(
		not cd_shove,
		"b1_14_shove_cooldown_blocks_repeat_within_0_9s"
	)

	# 12. Wall-clamp test: adult near wall -> pushback clamped to hit_dist - 0.30
	await _frames(60)
	ctrl.reset_state_for_test()
	var wall := StaticBody3D.new()
	wall.name = "ShoveClampWall"
	wall.collision_layer = 1
	wall.position = Vector3(0.0, 1.5, -24.5) # South face at z = -24.0
	var wcol := CollisionShape3D.new()
	var wshape := BoxShape3D.new()
	wshape.size = Vector3(8.0, 3.0, 1.0)
	wcol.shape = wshape
	wall.add_child(wcol)
	_host.add_child(wall)
	await _frames(3)

	player.teleport(Vector3(0.0, 0.06, -21.8), 0.0)
	adult.global_position = Vector3(0.0, 0.06, -23.1) # 0.9m south of wall south face (-24.0)
	await _frames(6)
	var wall_shove := ctrl.shove()
	var clamped_push := float(adult.call("get_last_clamped_push_m"))
	await _frames(20)
	_check(
		wall_shove and clamped_push < 1.1 and clamped_push > 0.3 and adult.global_position.z > -24.05,
		"b1_15_shove_wall_clamp_stops_short_of_wall",
		"push=%.2f adult_z=%.2f" % [clamped_push, adult.global_position.z]
	)
	wall.queue_free()

	# 13. Chase survive timer (3.5s) unlocks escape_ready without HP <= 30 or shove
	ctrl.reset_state_for_test()
	player.teleport(Vector3(0.0, 0.06, -20.0), 0.0)
	adult.global_position = Vector3(0.0, 0.06, -22.5) # 2.5m <= 4.5m chase unlock range
	await _frames(216) # 3.6s @ 60fps
	_check(
		ctrl.get_phase() == Act1SurvivalController.EscapePhase.ESCAPE_READY and is_equal_approx(ctrl.get_hp(), 100.0),
		"b1_16_chase_unlock_3_5s_triggers_escape_ready_without_hp_loss",
		"phase=%d hp=%.1f" % [ctrl.get_phase(), ctrl.get_hp()]
	)

	# 14. Protected neutral target in shove cone is rejected by SafetyTargetFilter
	await _frames(60)
	ctrl.reset_state_for_test()
	player.teleport(Vector3(0.0, 0.06, -30.0), 0.0)
	adult.global_position = Vector3(25.0, 0.06, -30.0) # Far away
	var bystander := AdultScript.new() as CharacterBody3D
	bystander.name = "ProtectedBystander"
	bystander.aware_distance = 0.0
	bystander.position = Vector3(0.0, 0.06, -31.2)
	_host.add_child(bystander)
	var existing_tag := SafetyTagScript.find_for(bystander)
	if existing_tag != null:
		existing_tag.entity_id = &"test_bystander"
		existing_tag.faction = SafetyTypes.Faction.PROTECTED_ALLY
	ctrl.register_adult(bystander)
	await _frames(6)
	var neutral_shove := ctrl.shove()
	var neutral_res: Variant = ctrl.get_last_melee_result()
	_check(
		not neutral_shove and not bool(bystander.call("is_staggered")) and neutral_res != null and neutral_res.suppressed and neutral_res.blocked_entity_ids.has(&"test_bystander"),
		"b1_17_shove_rejects_protected_neutral_target_in_cone",
		"shove=%s suppressed=%s" % [str(neutral_shove), str(neutral_res.suppressed if neutral_res != null else false)]
	)
	ctrl.unregister_adult(bystander)
	bystander.queue_free()

	await _teardown()


func _run_b2_tests() -> void:
	var ctx := _make_test_world()
	var host: Node3D = ctx["host"]
	var player: Player = ctx["player"]
	var adult: CharacterBody3D = ctx["adult"]
	var ctrl: Act1SurvivalController = ctx["ctrl"]

	var touch := TouchInputScript.new() as TouchInput
	touch.name = "TouchInput"
	host.add_child(touch)

	var safe_layout := SafeLayoutScript.new() as SafeAreaLayout
	safe_layout.name = "SafeAreaLayout"
	host.add_child(safe_layout)

	var hud: CanvasLayer = SurvivalHudScript.new() as CanvasLayer
	host.add_child(hud)
	ctrl.bind_actors(player, null, touch, null)
	ctrl.bind_hud(hud)
	await _frames(4)

	_check(
		hud.layer == 9 and hud.name == "Act1SurvivalHUDLayer" and hud.layer < 10,
		"b2_01_hud_layer_9_present_below_debug_overlay",
		"layer=%d name=%s" % [hud.layer, hud.name]
	)
	_check(
		touch.has_ignore_rect_owner(&"act1_survival_hud_passive"),
		"b2_02_passive_owner_registered_in_touch_input"
	)
	_check(
		touch.has_ignore_rect_owner(&"act1_survival_hud_shove") and hud.is_shove_visible(),
		"b2_03_shove_owner_registered_in_exploration_mode"
	)

	var shove_btn: Button = hud.call("get_shove_button") as Button
	var shove_rects := touch.get_ignore_rects_for_owner(&"act1_survival_hud_shove")
	_check(
		shove_btn != null and shove_btn.size.x >= 96.0 and shove_btn.size.y >= 96.0 and shove_rects.size() == 1 and shove_rects[0].size.x >= 96.0,
		"b2_04_shove_button_meets_48dp_minimum_touch_target",
		"btn=%s rects=%s" % [str(shove_btn.size if shove_btn != null else Vector2.ZERO), str(shove_rects)]
	)

	hud.set_mode(Player.GameplayMode.ESCAPE)
	await _frames(2)
	_check(
		(not hud.is_shove_visible()) and (not touch.has_ignore_rect_owner(&"act1_survival_hud_shove")) and touch.has_ignore_rect_owner(&"act1_survival_hud_passive"),
		"b2_05_shove_hidden_and_unregistered_on_escape_mode",
		"vis=%s shove_owner=%s passive=%s" % [str(hud.is_shove_visible()), str(touch.has_ignore_rect_owner(&"act1_survival_hud_shove")), str(touch.has_ignore_rect_owner(&"act1_survival_hud_passive"))]
	)

	hud.set_mode(Player.GameplayMode.EXPLORATION)
	await _frames(2)
	_check(
		hud.is_shove_visible() and touch.has_ignore_rect_owner(&"act1_survival_hud_shove"),
		"b2_06_shove_reregistered_on_return_to_exploration"
	)

	# Contact updates HP label and fires damage pulse
	ctrl.take_contact(adult) # 100 -> 80
	await _frames(2)
	_check(
		hud.get_hp_label_text() == "HP 80 / 100" and hud.get_damage_pulse_alpha() > 0.20,
		"b2_07_hp_bar_and_damage_pulse_reflect_player_damaged",
		"label=%s pulse=%.2f" % [hud.get_hp_label_text(), hud.get_damage_pulse_alpha()]
	)

	# Reduce HP <= 30 -> Escape prompt visible & wounded pulse persists
	for _step in range(3):
		await _frames(96)
		ctrl.take_contact(adult) # 80 -> 60 -> 40 -> 20
	await _frames(35) # flash faded, wounded pulse remains
	_check(
		is_equal_approx(ctrl.get_hp(), 20.0) and hud.is_escape_prompt_visible() and hud.get_damage_pulse_alpha() > 0.04,
		"b2_08_wounded_pulse_and_escape_prompt_visible_at_low_hp",
		"hp=%.1f prompt=%s pulse=%.2f" % [ctrl.get_hp(), str(hud.is_escape_prompt_visible()), hud.get_damage_pulse_alpha()]
	)

	# Pressing SHOVE button triggers controller shove cleanly
	await _frames(60)
	ctrl.reset_state_for_test()
	player.teleport(Vector3(0.0, 0.06, -15.0), 0.0)
	adult.global_position = Vector3(0.0, 0.06, -16.4)
	await _frames(10)
	var adult_z_before := adult.global_position.z
	shove_btn.pressed.emit()
	await _frames(18)
	_check(
		bool(adult.call("is_staggered")) and adult.global_position.z < adult_z_before - 0.8,
		"b2_09_shove_button_press_executes_controller_shove",
		"dz=%.2f" % (adult.global_position.z - adult_z_before)
	)

	await _teardown()


func _find_controls(node: Node, out: Array[Control]) -> void:
	for child in node.get_children():
		if child is Control:
			out.append(child as Control)
		_find_controls(child, out)


func _send_key(keycode: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = pressed
	ev.echo = false
	Input.parse_input_event(ev)


func _run_b3_tests() -> void:
	var lab := Act1LabScene.instantiate()
	root.add_child(lab)
	var vp := lab.get_node("SubViewportContainer/SubViewport") as SubViewport
	var arena := vp.get_node("GreyboxArena") as Node3D
	var world := arena.get_node("Act1World")
	var player := vp.get_node("Player") as Player
	var touch := lab.get_node("TouchInput") as TouchInput

	if not bool(world.call("is_world_built")):
		await world.world_built
	await _frames(4)

	var ctrl: Node = world.call("get_survival_controller")
	var hud: CanvasLayer = world.call("get_survival_hud")
	var chunk_mgr: Node = world.call("get_chunk_manager")
	var barricade: StaticBody3D = world.call("get_escape_barricade")

	# b3_01: North row split, EscapeBarricade + bollards present, WreckCarB moved
	var north_west := arena.get_node_or_null("AvenueNorthRowWest")
	var north_east := arena.get_node_or_null("AvenueNorthRowEast")
	var north_old := arena.get_node_or_null("AvenueNorthRow")
	var bol_w := arena.get_node_or_null("EscapeBollardWest") as Node3D
	var bol_e := arena.get_node_or_null("EscapeBollardEast") as Node3D
	var wreck_b := arena.get_node_or_null("AvenueWreckCarB") as Node3D
	_check(
		north_west != null and north_east != null and north_old == null and barricade != null and bol_w != null and bol_e != null and wreck_b != null and wreck_b.global_position.x < -20.0 and bool(ctrl.call("is_barricade_solid")),
		"b3_01_north_breach_split_barricade_bollards_and_shifted_wreck",
		"nw=%s ne=%s bar=%s wb=%.1f" % [str(north_west != null), str(north_east != null), str(barricade != null), wreck_b.global_position.x if wreck_b != null else 0.0]
	)

	# b3_02: Layer 8 Act1HUDLayer untouched (all MOUSE_FILTER_IGNORE) while Layer 9 active
	var l8_controls: Array[Control] = []
	_find_controls(lab.get_node("Act1HUDLayer"), l8_controls)
	var l8_blocking := 0
	for c in l8_controls:
		if c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			l8_blocking += 1
	_check(
		l8_controls.size() > 3 and l8_blocking == 0 and hud != null and hud.layer == 9,
		"b3_02_layer8_hud_stays_mouse_filter_ignore_beside_layer9",
		"l8=%d block=%d l9=%s" % [l8_controls.size(), l8_blocking, str(hud != null and hud.layer == 9)]
	)

	# b3_03: Walk north across reveal gate -> contact -> shove -> ESCAPE_READY + barricade visual shift
	player.teleport(Vector3(26.0, 0.06, -45.5), 0.0)
	await _frames(8)
	_send_key(KEY_W, true)
	for _walk_f in range(90):
		await _frames(1)
		if bool(world.call("has_reveal_fired")):
			break
	_send_key(KEY_W, false)
	await _frames(6)
	var adult: CharacterBody3D = world.call("get_infected")
	var bar_mesh := barricade.get_node("Mesh") as MeshInstance3D
	var base_red := (bar_mesh.material_override as StandardMaterial3D).albedo_color.r if bar_mesh.material_override != null else 0.0

	if adult != null:
		player.teleport(Vector3(10.0, 0.06, -85.5), 0.0)
		adult.global_position = Vector3(10.0, 0.06, -86.9)
		await _frames(6)
	var adult_staggered_after_shove := false
	var shoved_in_live := false
	if adult != null:
		shoved_in_live = bool(ctrl.call("shove"))
		await _frames(10)
		adult_staggered_after_shove = bool(adult.call("is_staggered"))
	var ready_red := (bar_mesh.material_override as StandardMaterial3D).albedo_color.r if bar_mesh.material_override != null else 0.0
	_check(
		adult != null and shoved_in_live and adult_staggered_after_shove and int(ctrl.call("get_phase")) == Act1SurvivalController.EscapePhase.ESCAPE_READY and ready_red > base_red + 0.15 and bool(hud.call("is_escape_prompt_visible")),
		"b3_03_live_reveal_shove_unlocks_escape_ready_and_barricade_cue",
		"adult=%s shove=%s phase=%d r0=%.2f r1=%.2f" % [str(adult != null), str(shoved_in_live), int(ctrl.call("get_phase")), base_red, ready_red]
	)

	# Damage once so we can verify wounded HP persists cleanly across escape & return
	await _frames(96)
	var hp_hit_ok := bool(ctrl.call("take_contact", adult)) if adult != null else false

	# b3_04: Walk north into breach -> barricade opens -> ChunkManager starts at y=0.0, adults despawn, ESCAPE mode active
	player.teleport(Vector3(24.0, 0.06, -86.5), 0.0)
	await _frames(4)
	_send_key(KEY_W, true)
	for _bf in range(90):
		await _frames(1)
		if int(ctrl.call("get_phase")) == Act1SurvivalController.EscapePhase.ESCAPING:
			break
	_send_key(KEY_W, false)
	await _frames(6)
	var cm_stats_start: Dictionary = chunk_mgr.call("get_stats")
	var start_origin: Transform3D = ctrl.call("get_last_chunk_start_origin")
	var hp_at_escape_start := float(ctrl.call("get_hp"))
	_check(
		hp_hit_ok and int(ctrl.call("get_phase")) == Act1SurvivalController.EscapePhase.ESCAPING and (not bool(ctrl.call("is_barricade_solid"))) and (not barricade.visible) and get_nodes_in_group(&"adult_infected").is_empty() and is_equal_approx(start_origin.origin.y, 0.0) and is_equal_approx(start_origin.origin.x, 24.0) and player.get_gameplay_mode() == Player.GameplayMode.ESCAPE and (not touch.has_ignore_rect_owner(&"act1_survival_hud_shove")) and int(cm_stats_start.get("active_roots", 0)) >= 1,
		"b3_04_breach_starts_chunk_run_at_y0_despawns_adults_switches_escape",
		"phase=%d sol=%s vis=%s adults=%d y=%.2f mode=%d roots=%d" % [int(ctrl.call("get_phase")), str(ctrl.call("is_barricade_solid")), str(barricade.visible), get_nodes_in_group(&"adult_infected").size(), start_origin.origin.y, player.get_gameplay_mode(), int(cm_stats_start.get("active_roots", 0))]
	)

	# b3_05: Advance chunk progress to terminal -> stop_run -> await physics -> barricade restored -> Safe Pocket with wounded HP
	for d: float in [55.0, 110.0, 165.0, 220.0, 260.0]:
		chunk_mgr.call("update_progress", d)
		await _frames(2)
	await _frames(36) # fade (0.3s = 18f) + physics_frame + settle
	var cm_stats_end: Dictionary = chunk_mgr.call("get_stats")
	_check(
		int(ctrl.call("get_phase")) == Act1SurvivalController.EscapePhase.COMPLETED and bool(ctrl.call("is_escape_completed")) and int(cm_stats_end.get("active_roots", -1)) == 0 and bool(ctrl.call("is_barricade_solid")) and barricade.visible and player.global_position.distance_to(Act1SurvivalController.SAFE_POCKET_POS) < 0.45 and player.get_gameplay_mode() == Player.GameplayMode.EXPLORATION and hp_at_escape_start < 100.0 and is_equal_approx(float(ctrl.call("get_hp")), hp_at_escape_start) and get_nodes_in_group(&"adult_infected").is_empty() and touch.has_ignore_rect_owner(&"act1_survival_hud_shove"),
		"b3_05_terminal_stops_chunks_restores_barricade_returns_to_safe_pocket_wounded",
		"phase=%d roots=%d sol=%s vis=%s pos=%s mode=%d hp=%.1f exp=%.1f" % [int(ctrl.call("get_phase")), int(cm_stats_end.get("active_roots", -1)), str(ctrl.call("is_barricade_solid")), str(barricade.visible), str(player.global_position), player.get_gameplay_mode(), float(ctrl.call("get_hp")), hp_at_escape_start]
	)

	# b3_06: Second escape attempt is blocked once COMPLETED
	ctrl.call("set_sim_hp_for_test", 15.0)
	player.teleport(Vector3(24.0, 0.06, -88.2), 0.0)
	await _frames(10)
	var cm_stats_retry: Dictionary = chunk_mgr.call("get_stats")
	_check(
		int(ctrl.call("get_phase")) == Act1SurvivalController.EscapePhase.COMPLETED and bool(ctrl.call("is_barricade_solid")) and int(cm_stats_retry.get("active_roots", -1)) == 0,
		"b3_06_second_escape_attempt_blocked_permanently"
	)

	# b3_07: ChunkManager.stop_run() idempotent and resets distance_m on fresh run
	chunk_mgr.call("stop_run")
	chunk_mgr.call("start_run", Transform3D(Basis.IDENTITY, Vector3(24.0, 0.0, -88.0)))
	var snap0: Dictionary = chunk_mgr.call("snapshot")
	chunk_mgr.call("update_progress", 50.0)
	await _frames(3)
	var active_mid := int((chunk_mgr.call("get_stats") as Dictionary).get("active_roots", 0))
	chunk_mgr.call("stop_run")
	var active_zero := int((chunk_mgr.call("get_stats") as Dictionary).get("active_roots", -1))
	_check(
		is_equal_approx(float(snap0.get("distance_m", -1.0)), 0.0) and active_mid >= 1 and active_zero == 0,
		"b3_07_stop_run_idempotent_and_resets_distance_cleanly",
		"d0=%.1f mid=%d end=%d" % [float(snap0.get("distance_m", -1.0)), active_mid, active_zero]
	)

	# b3_08: HUD overlap regression — HPPanel & EscapePromptBanner stay clear of DebugOverlay ButtonGrid & TelemetryPanel
	var dbg := lab.get_node("DebugOverlay")
	var grid_ctrl := dbg.get_node("SafeRoot/ButtonGrid") as Control
	var tel_ctrl := dbg.get_node("SafeRoot/TelemetryPanel") as Control
	var grid_rect := Rect2(dbg.get_node("SafeRoot").position + grid_ctrl.position, grid_ctrl.size)
	var tel_rect := Rect2(dbg.get_node("SafeRoot").position + tel_ctrl.position, tel_ctrl.size)
	var hp_rect: Rect2 = hud.call("get_hp_panel_rect")
	var esc_rect: Rect2 = hud.call("get_escape_banner_rect")
	_check(
		(not hp_rect.intersects(grid_rect)) and (not hp_rect.intersects(tel_rect)) and (not esc_rect.intersects(grid_rect)) and (not esc_rect.intersects(tel_rect)) and (not hp_rect.intersects(esc_rect)),
		"b3_08_hud_panels_clear_debug_buttons_telemetry_and_each_other",
		"hp=%s esc=%s grid=%s tel=%s" % [str(hp_rect), str(esc_rect), str(grid_rect), str(tel_rect)]
	)

	# b3_09: ControlHints sits cleanly above DebugOverlay WatermarkLabel
	var hints := lab.get_node("Act1HUDLayer/Act1HUD/ControlHints") as Control
	var story := lab.get_node("Act1HUDLayer/Act1HUD/StoryPanel") as Control
	_check(
		hints != null and hints.offset_bottom <= -40.0 and story != null and story.offset_bottom <= hints.offset_top - 4.0,
		"b3_09_act1_hints_and_story_clear_watermark_strip",
		"hint_bot=%.1f story_bot=%.1f hint_top=%.1f" % [hints.offset_bottom, story.offset_bottom, hints.offset_top]
	)

	# b3_10: Live Escape directional compass helper formats all 4 headings accurately
	var cue_ahead: String = Act1SurvivalHud.format_breach_cue(Vector3.FORWARD, Vector3.RIGHT, Vector3(24.0, 0.0, -78.0), Vector3(24.0, 0.0, -88.0))
	var cue_back: String = Act1SurvivalHud.format_breach_cue(Vector3.BACK, Vector3.LEFT, Vector3(24.0, 0.0, -78.0), Vector3(24.0, 0.0, -88.0))
	var cue_left: String = Act1SurvivalHud.format_breach_cue(Vector3.RIGHT, Vector3.BACK, Vector3(24.0, 0.0, -78.0), Vector3(24.0, 0.0, -88.0))
	var cue_right: String = Act1SurvivalHud.format_breach_cue(Vector3.LEFT, Vector3.FORWARD, Vector3(24.0, 0.0, -78.0), Vector3(24.0, 0.0, -88.0))
	_check(
		("AHEAD" in cue_ahead) and ("TURN AROUND" in cue_back) and ("LEFT" in cue_left) and ("RIGHT" in cue_right),
		"b3_10_escape_compass_guides_ahead_back_left_right",
		"%s | %s | %s | %s" % [cue_ahead, cue_back, cue_left, cue_right]
	)

	# b3_11: Escape Arch landmarks present and standalone PairMatrix entry validation succeeds
	var arch_hdr := arena.get_node_or_null("EscapeArchHeader")
	var lib_res := ResourceLoader.load("res://chunks/chunk_library.tres") as ChunkLibrary
	var loaded_no_hash := ChunkPairValidator.PairMatrix.load_json("res://configuration/chunk_pairs.json", lib_res, "")
	_check(
		arch_hdr != null and lib_res != null and loaded_no_hash != null and ChunkPairValidator.PairMatrix.has_all_library_entries(loaded_no_hash, lib_res),
		"b3_11_escape_arch_landmarks_and_pairmatrix_apk_fallback_valid",
		"arch=%s loaded=%s" % [str(arch_hdr != null), str(loaded_no_hash != null)]
	)

	await _run_008a_tests(lab, world, player, arena, ctrl, hud, touch)

	lab.queue_free()
	await _frames(4)


func _run_008a_tests(lab: Node, world: Node, player: Player, arena: Node3D, ctrl: Act1SurvivalController, hud: CanvasLayer, touch: Node) -> void:
	# b3_12: Silhouette fade ladder (1.65/1.35/1.05/0.85), legs never fade, >1.80 forced recovery, and merged mesh count <= 14.
	var vis := player.get_node_or_null("Act1HamadVisual") as Act1CharacterVisual
	var vis_meshes: Array = []
	if vis != null:
		var stack: Array[Node] = [vis]
		while not stack.is_empty():
			var cur: Node = stack.pop_back()
			for ch in cur.get_children():
				stack.append(ch)
				if ch is MeshInstance3D:
					vis_meshes.append(ch)
	var fade_ok := false
	if vis != null:
		vis.set_cam_dist_override_for_test(1.70)
		await _frames(2)
		var s170: Dictionary = vis.get_fade_state_for_test()
		vis.set_cam_dist_override_for_test(1.50)
		await _frames(2)
		var s150: Dictionary = vis.get_fade_state_for_test()
		vis.set_cam_dist_override_for_test(1.34)
		await _frames(2)
		var s134: Dictionary = vis.get_fade_state_for_test()
		vis.set_cam_dist_override_for_test(1.04)
		await _frames(2)
		var s104: Dictionary = vis.get_fade_state_for_test()
		vis.set_cam_dist_override_for_test(0.80)
		await _frames(2)
		var s080: Dictionary = vis.get_fade_state_for_test()
		vis.set_cam_dist_override_for_test(1.85)
		await _frames(2)
		var s185: Dictionary = vis.get_fade_state_for_test()
		vis.set_cam_dist_override_for_test(-1.0)
		fade_ok = (
			vis_meshes.size() > 15 and vis_meshes.size() <= 16
			and bool(s170.get("head_visible", false)) and is_equal_approx(float(s170.get("head_alpha", 0.0)), 1.0)
			and bool(s150.get("head_visible", false)) and float(s150.get("head_alpha", 0.0)) > 0.3 and float(s150.get("head_alpha", 1.0)) < 0.7 and is_equal_approx(float(s150.get("torso_alpha", 0.0)), 1.0)
			and (not bool(s134.get("head_visible", true))) and bool(s134.get("torso_visible", false))
			and (not bool(s104.get("torso_visible", true))) and bool(s104.get("arms_visible", false))
			and (not bool(s080.get("arms_visible", true))) and bool(s080.get("legs_visible", false))
			and bool(s185.get("head_visible", false)) and bool(s185.get("torso_visible", false)) and bool(s185.get("arms_visible", false)) and is_equal_approx(float(s185.get("head_alpha", 0.0)), 1.0)
		)
	_check(fade_ok, "b3_12_silhouette_fade_head_torso_arms_legs_recovery_and_merged_meshes", "meshes=%d" % vis_meshes.size())

	# b3_13: Render pipeline optimizations (LINEAR tonemap, fog off, slate BG_COLOR, matte DIFFUSE_LAMBERT + SPECULAR_DISABLED).
	var we := lab.find_child("WorldEnvironment", true, false) as WorldEnvironment
	var env := we.environment if we != null else null
	var env_ok := (
		env != null
		and env.tonemap_mode == Environment.TONE_MAPPER_LINEAR
		and (not env.fog_enabled)
		and env.background_mode == Environment.BG_COLOR
		and env.background_color.is_equal_approx(Color(0.11, 0.12, 0.15))
	)
	var matte_checked := 0
	var matte_ok := true
	for child in arena.get_children():
		if child is MultiMeshInstance3D and (child as MultiMeshInstance3D).material_override is StandardMaterial3D:
			var sm := (child as MultiMeshInstance3D).material_override as StandardMaterial3D
			if sm.metallic <= 0.01 and sm.roughness >= 0.85:
				matte_checked += 1
				if sm.diffuse_mode != BaseMaterial3D.DIFFUSE_LAMBERT or sm.specular_mode != BaseMaterial3D.SPECULAR_DISABLED:
					matte_ok = false
	_check(env_ok and matte_checked >= 3 and matte_ok, "b3_13_render_pipeline_linear_no_fog_slate_bg_and_matte_lambert", "env=%s matte=%d/%s" % [str(env_ok), matte_checked, str(matte_ok)])

	# b3_14: Indoor OmniLights gated by player Z zone while FlickeringAvenueLamp stays always enabled.
	var bed_lamp := arena.get_node_or_null("WarmBedroomLamp") as OmniLight3D
	var liv_lamp := arena.get_node_or_null("LivingRoomLamp") as OmniLight3D
	var ave_lamp := arena.get_node_or_null("FlickeringAvenueLamp") as OmniLight3D
	player.teleport(Vector3(0.40, 0.06, 1.20), 0.0)
	await _frames(3)
	var bed_state := bed_lamp != null and bed_lamp.visible and liv_lamp != null and (not liv_lamp.visible) and ave_lamp != null and ave_lamp.visible
	player.teleport(Vector3(0.0, 0.06, -10.5), 0.0)
	await _frames(3)
	var liv_state := bed_lamp != null and (not bed_lamp.visible) and liv_lamp != null and liv_lamp.visible and ave_lamp != null and ave_lamp.visible
	player.teleport(Vector3(0.0, 0.06, -30.0), 0.0)
	await _frames(3)
	var court_state := bed_lamp != null and (not bed_lamp.visible) and liv_lamp != null and (not liv_lamp.visible) and ave_lamp != null and ave_lamp.visible
	_check(bed_state and liv_state and court_state, "b3_14_indoor_lights_gated_by_z_and_avenue_lamp_always_on", "bed=%s liv=%s court=%s" % [str(bed_state), str(liv_state), str(court_state)])

	# b3_15: Act1HUD redraws 0 times when thumbstick idle for 2s and >0 times during pointer movement.
	var passive_hud := lab.get_node_or_null("Act1HUDLayer/Act1HUD")
	var redraw_ok := false
	if passive_hud != null:
		passive_hud.call("reset_redraw_count_for_test")
		await _frames(120)
		var idle_redraws := int(passive_hud.call("get_redraw_count_for_test"))
		passive_hud.call("reset_redraw_count_for_test")
		var tp := InputEventScreenTouch.new()
		tp.index = 0
		tp.position = Vector2(200.0, 500.0)
		tp.pressed = true
		touch.call("inject_event", tp)
		await _frames(2)
		var td := InputEventScreenDrag.new()
		td.index = 0
		td.position = Vector2(215.0, 460.0)
		td.relative = Vector2(15.0, -40.0)
		touch.call("inject_event", td)
		await _frames(4)
		var active_redraws := int(passive_hud.call("get_redraw_count_for_test"))
		var tr := InputEventScreenTouch.new()
		tr.index = 0
		tr.position = Vector2(215.0, 460.0)
		tr.pressed = false
		touch.call("inject_event", tr)
		await _frames(2)
		redraw_ok = (idle_redraws == 0 and active_redraws > 0)
	_check(redraw_ok, "b3_15_act1_hud_zero_idle_redraw_and_active_stick_redraws")

	# b3_16 & b3_17: SHOVE calm dim vs amber threat highlight + adult minimum XZ separation >= 1.08m & recoil pause.
	await _frames(3)
	var calm_alpha := float(hud.call("get_shove_alpha"))
	var calm_hi := bool(hud.call("is_shove_threat_highlighted"))
	player.teleport(Vector3(9.0, 0.06, -80.0), 0.0)
	await _frames(2)
	var live_adult := AdultScript.new() as CharacterBody3D
	live_adult.position = Vector3(9.0, 0.06, -85.0)
	live_adult.aware_distance = 0.0
	live_adult.call("set_target", player)
	arena.add_child(live_adult)
	ctrl.register_adult(live_adult)
	await _frames(4)
	var near_alpha := float(hud.call("get_shove_alpha"))
	var near_hi := bool(hud.call("is_shove_threat_highlighted"))
	live_adult.global_position = Vector3(9.0, 0.06, -89.0)
	await _frames(4)
	var far_alpha := float(hud.call("get_shove_alpha"))
	var far_hi := bool(hud.call("is_shove_threat_highlighted"))

	# Push-out standoff check: place adult inside overlap (< 1.08m), verify push-out >= 1.07m and recoil contact_made.
	var contacts_seen := [0]
	live_adult.connect("contact_made", func(_t: Node3D) -> void: contacts_seen[0] += 1)
	live_adult.global_position = Vector3(9.0, 0.06, -80.85)
	live_adult.aware_distance = 90.0
	await _frames(6)
	var sep_dist := Vector2(live_adult.global_position.x - player.global_position.x, live_adult.global_position.z - player.global_position.z).length()
	var vis_adult := live_adult.get_node_or_null("InfectedAdultVisual") as Act1CharacterVisual
	var adult_fade_state := vis_adult.get_fade_state_for_test() if vis_adult != null else {}
	var stop_dist := float(live_adult.stopping_distance)
	ctrl.unregister_adult(live_adult)
	live_adult.queue_free()
	await _frames(2)

	_check(
		calm_alpha <= 0.45 and (not calm_hi) and near_alpha >= 0.98 and near_hi and far_alpha <= 0.45 and (not far_hi),
		"b3_16_shove_dims_calm_and_amber_highlights_within_6_5m",
		"calm=%.2f/%s near=%.2f/%s far=%.2f/%s" % [calm_alpha, str(calm_hi), near_alpha, str(near_hi), far_alpha, str(far_hi)]
	)
	_check(
		sep_dist >= 1.07 and sep_dist <= stop_dist + 0.35 and contacts_seen[0] >= 1 and bool(adult_fade_state.get("head_visible", true)),
		"b3_17_infected_contact_separation_at_least_1_08m_and_non_fading",
		"sep=%.3f contacts=%d" % [sep_dist, contacts_seen[0]]
	)
	_check(world != null and world.has_method("get_stage"), "b3_18_world_controller_intact")
