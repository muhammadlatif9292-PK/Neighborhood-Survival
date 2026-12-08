extends SceneTree

const MAIN_SCENE_PATH: String = "res://scenes/main.tscn"
const PLAYER_SCENE_PATH: String = "res://scenes/player.tscn"
const CHUNK_02_PATH: String = "res://chunks/chunk_02.tscn"
const ARENA_SCENE_PATH: String = "res://scenes/fight_test_arena.tscn"

var _passed: int = 0
var _failed: int = 0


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


func _all_shadows_off(node: Node) -> bool:
	if node is GeometryInstance3D:
		if (node as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			return false
	for c in node.get_children():
		if not _all_shadows_off(c):
			return false
	return true


func _run_all() -> void:
	await _pump_process(2)
	var baseline_children: int = root.get_child_count()

	# 1. Standalone Player scene mannequin verification
	var player_ps: PackedScene = ResourceLoader.load(PLAYER_SCENE_PATH) as PackedScene
	_check(player_ps != null, "SHOWCASE_player_scene_loaded")
	if player_ps == null:
		_finish()
		return

	var player: Node3D = player_ps.instantiate() as Node3D
	root.add_child(player)
	await _pump_process(2)

	var p_vis: Node = player.get_node_or_null("PlayerVisual")
	var body_mesh: MeshInstance3D = p_vis.get_node_or_null("BodyMesh") as MeshInstance3D if p_vis != null else null
	var m_root: Node3D = p_vis.call("get_mannequin_root") as Node3D if p_vis != null and p_vis.has_method("get_mannequin_root") else null
	var ap: AnimationPlayer = p_vis.call("get_animation_player") as AnimationPlayer if p_vis != null and p_vis.has_method("get_animation_player") else null

	_check(p_vis is ShowcasePlayerVisual, "SHOWCASE_player_visual_script_attached")
	_check(body_mesh != null and not body_mesh.visible, "SHOWCASE_placeholder_bodymesh_hidden_preserved")
	_check(m_root != null and is_equal_approx(m_root.rotation.y, PI), "SHOWCASE_mannequin_mounted_facing_neg_z")
	_check(m_root != null and _all_shadows_off(m_root), "SHOWCASE_mannequin_shadows_disabled")

	var req_clips: Array[String] = ["Idle", "Walk", "Jog_Fwd", "Sprint", "Crouch_Idle", "Jump_Start", "Jump", "Roll", "Hit_Chest"]
	var missing_clips := PackedStringArray()
	if ap == null:
		missing_clips.append("NO_ANIM_PLAYER")
	else:
		for c in req_clips:
			if not ap.has_animation(c):
				missing_clips.append(c)
	_check(missing_clips.is_empty(), "SHOWCASE_all_required_clips_present", str(missing_clips))

	# Verify state -> animation transitions via Player signals
	var state_ok: bool = true
	if p_vis != null and p_vis.has_method("get_current_clip"):
		player.locomotion_state_changed.emit(0, 2)
		await process_frame
		if p_vis.call("get_current_clip") != &"Sprint":
			state_ok = false
		player.locomotion_state_changed.emit(2, 5)
		await process_frame
		if p_vis.call("get_current_clip") != &"Crouch_Idle":
			state_ok = false
		player.locomotion_state_changed.emit(5, 6)
		await process_frame
		if p_vis.call("get_current_clip") != &"Roll":
			state_ok = false
		player.locomotion_state_changed.emit(6, 4)
		await process_frame
		if p_vis.call("get_current_clip") != &"Jump_Start":
			state_ok = false
		player.locomotion_state_changed.emit(4, 7)
		await process_frame
		if p_vis.call("get_current_clip") != &"Hit_Chest":
			state_ok = false
	else:
		state_ok = false
	_check(state_ok, "SHOWCASE_state_transitions_drive_matching_clips")

	root.remove_child(player)
	player.queue_free()
	await _pump_process(2)

	# 2. Main scene + runtime PropVisual dressing verification
	var main_ps: PackedScene = ResourceLoader.load(MAIN_SCENE_PATH) as PackedScene
	var main_node: Node = main_ps.instantiate() if main_ps != null else null
	_check(main_node != null, "SHOWCASE_main_scene_loaded")
	if main_node != null:
		root.add_child(main_node)
		await _pump_process(3)

		var low_vault: Node = main_node.find_child("LowVaultBox", true, false)
		var low_col: CollisionShape3D = low_vault.get_node_or_null("CollisionShape3D") as CollisionShape3D if low_vault != null else null
		var low_vis: Node = low_vault.get_node_or_null("PropVisual") if low_vault != null else null
		var low_grey: MeshInstance3D = low_vis.get_node_or_null("MeshInstance3D") as MeshInstance3D if low_vis != null else null
		var low_barrier: Node = low_vis.get_node_or_null("ShowcaseBarrier_0") if low_vis != null else null

		_check(
			low_col != null
			and low_col.shape is BoxShape3D
			and (low_col.shape as BoxShape3D).size.is_equal_approx(Vector3(2.4, 0.9, 1.0)),
			"SHOWCASE_low_vault_collider_untouched"
		)
		_check(
			low_grey != null and not low_grey.visible and low_barrier != null and _all_shadows_off(low_barrier),
			"SHOWCASE_low_vault_dressed_with_cc0_concrete_barrier"
		)

		var styler: Node = main_node.get_node_or_null("ShowcaseStyler")
		var sub_vp: Node = main_node.get_node_or_null("SubViewportContainer/SubViewport")
		var chunk02_ps: PackedScene = ResourceLoader.load(CHUNK_02_PATH) as PackedScene
		var arena_ps: PackedScene = ResourceLoader.load(ARENA_SCENE_PATH) as PackedScene
		if sub_vp != null and chunk02_ps != null and arena_ps != null:
			var c2: Node = chunk02_ps.instantiate()
			sub_vp.add_child(c2)
			var ar: Node = arena_ps.instantiate()
			sub_vp.add_child(ar)
			await _pump_process(3)

			var c2_bar: Node = c2.find_child("ShowcaseBarrier_1", true, false)
			var ar_cov: Node = ar.find_child("ShowcaseBarrier_0", true, false)
			_check(c2_bar != null, "SHOWCASE_chunk02_wide_hazard_dressed_with_2_barriers")
			_check(ar_cov != null, "SHOWCASE_fight_arena_cover_dressed_with_cc0_barrier")

			sub_vp.remove_child(c2)
			c2.queue_free()
			sub_vp.remove_child(ar)
			ar.queue_free()
			await _pump_process(2)

		var floor_body: Node = main_node.find_child("Floor", true, false)
		var ground_mesh: MeshInstance3D = floor_body.get_node_or_null("PropVisual/MeshInstance3D") as MeshInstance3D if floor_body != null else null
		_check(
			ground_mesh != null and ground_mesh.material_override is StandardMaterial3D and (ground_mesh.material_override as StandardMaterial3D).albedo_texture != null,
			"SHOWCASE_ground_dressed_with_asphalt_texture"
		)
		_check(styler != null, "SHOWCASE_styler_node_present")

		root.remove_child(main_node)
		main_node.queue_free()
		await _pump_process(3)

	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(
		root.get_child_count() == baseline_children and orphans_after == 0,
		"SHOWCASE_cleanup_zero_orphans",
		"children=%d/%d orphans=%d" % [root.get_child_count(), baseline_children, orphans_after]
	)
	_finish()


func _finish() -> void:
	var total: int = _passed + _failed
	print("TEST_SHOWCASE_VISUALS SUMMARY: %d/%d passed (%d failed)" % [_passed, total, _failed])
	quit(0 if _failed == 0 else 1)
