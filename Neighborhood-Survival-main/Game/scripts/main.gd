class_name Main
extends Node

const PLAYER_SCENE_PATH := "res://scenes/player.tscn"
const REFERENCE_ASPECT := 1612.0 / 720.0
const VALID_RES_HEIGHTS := [720, 576, 432, 324]

var _vp_container: SubViewportContainer = null
var _subviewport: SubViewport = null
var _world_env: WorldEnvironment = null
var _sun_light: DirectionalLight3D = null
var _arena: Node3D = null
var _player: Player = null
var _camera_rig: CameraRig = null
var _vault_sensor: VaultSensor = null

var _touch_input: TouchInput = null
var _router: GameplayRouter = null
var _safe_layout: SafeAreaLayout = null
var _debug_overlay: DebugOverlay = null
var _swipe_test: SwipeTest = null

var _current_res_height: int = 576


func _ready() -> void:
	_ensure_hybrid_hierarchy()
	_ensure_greybox_arena()
	_wire_systems()

	var default_h := _get_tuning_int("system.default_res_height", 576)
	apply_res_preset(default_h)
	call_deferred("_reapply_res_preset")

	_sync_perf_context()
	var perf := _get_perf()
	if perf != null and perf.has_method("is_reload_pending") and bool(perf.call("is_reload_pending")):
		if perf.has_method("finish_reload_check"):
			perf.call("finish_reload_check")


func apply_res_preset(height: int) -> Vector2i:
	var h := height if VALID_RES_HEIGHTS.has(height) else 576
	_current_res_height = h
	var w := int(round(float(h) * REFERENCE_ASPECT))
	var target_size := Vector2i(w, h)
	if _subviewport != null:
		_subviewport.size = target_size
		_subviewport.scaling_3d_scale = 1.0
	if _vp_container != null:
		_vp_container.stretch = false
		_vp_container.position = Vector2.ZERO
		_vp_container.size = Vector2(w, h)
		var root_vp := get_viewport()
		var win_size := root_vp.get_visible_rect().size if root_vp != null else Vector2(1612.0, 720.0)
		if win_size.x <= 0.0 or win_size.y <= 0.0:
			win_size = Vector2(1612.0, 720.0)
		_vp_container.scale = Vector2(win_size.x / maxf(1.0, float(w)), win_size.y / maxf(1.0, float(h)))
	if _debug_overlay != null:
		_debug_overlay.notify_res_updated()
	return target_size


func get_subviewport_container() -> SubViewportContainer:
	return _vp_container


func get_subviewport() -> SubViewport:
	return _subviewport


func get_player() -> Player:
	return _player


func get_camera_rig() -> CameraRig:
	return _camera_rig


func get_vault_sensor() -> VaultSensor:
	return _vault_sensor


func get_touch_input() -> TouchInput:
	return _touch_input


func get_router() -> GameplayRouter:
	return _router


func get_safe_layout() -> SafeAreaLayout:
	return _safe_layout


func get_debug_overlay() -> DebugOverlay:
	return _debug_overlay


func get_swipe_test() -> SwipeTest:
	return _swipe_test


func _ensure_hybrid_hierarchy() -> void:
	_vp_container = get_node_or_null("SubViewportContainer") as SubViewportContainer
	if _vp_container == null:
		_vp_container = SubViewportContainer.new()
		_vp_container.name = "SubViewportContainer"
		add_child(_vp_container)
	_vp_container.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_vp_container.stretch = false
	_vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var root_vp := get_viewport()
	if root_vp != null and not root_vp.size_changed.is_connected(Callable(self, "_on_vp_container_resized")):
		root_vp.size_changed.connect(Callable(self, "_on_vp_container_resized"))

	_subviewport = _vp_container.get_node_or_null("SubViewport") as SubViewport
	if _subviewport == null:
		_subviewport = SubViewport.new()
		_subviewport.name = "SubViewport"
		_vp_container.add_child(_subviewport)
	_subviewport.handle_input_locally = false
	_subviewport.msaa_3d = Viewport.MSAA_DISABLED
	_subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	_world_env = _subviewport.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if _world_env == null:
		_world_env = WorldEnvironment.new()
		_world_env.name = "WorldEnvironment"
		var env := Environment.new()
		var sky := Sky.new()
		var sky_mat := ProceduralSkyMaterial.new()
		sky.sky_material = sky_mat
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 0.6
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.ssao_enabled = false
		env.sdfgi_enabled = false
		env.glow_enabled = false
		_world_env.environment = env
		_subviewport.add_child(_world_env)

	_sun_light = _subviewport.get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if _sun_light == null:
		_sun_light = DirectionalLight3D.new()
		_sun_light.name = "DirectionalLight3D"
		_sun_light.position = Vector3(0.0, 12.0, 0.0)
		_sun_light.rotation_degrees = Vector3(-45.0, -30.0, 0.0)
		_subviewport.add_child(_sun_light)
	_sun_light.shadow_enabled = false

	_arena = _subviewport.get_node_or_null("GreyboxArena") as Node3D
	if _arena == null:
		_arena = Node3D.new()
		_arena.name = "GreyboxArena"
		_subviewport.add_child(_arena)

	_player = _subviewport.get_node_or_null("Player") as Player
	if _player == null:
		if ResourceLoader.exists(PLAYER_SCENE_PATH):
			var packed := load(PLAYER_SCENE_PATH) as PackedScene
			if packed != null:
				_player = packed.instantiate() as Player
		if _player == null:
			_player = Player.new()
			_player.name = "Player"
		_player.position = Vector3(0.0, 0.1, 0.0)
		_subviewport.add_child(_player)

	_camera_rig = _subviewport.get_node_or_null("CameraRig") as CameraRig
	if _camera_rig == null:
		_camera_rig = CameraRig.new()
		_camera_rig.name = "CameraRig"
		_subviewport.add_child(_camera_rig)
	var cam := _camera_rig.get_camera()
	if cam != null:
		cam.current = true

	_vault_sensor = _subviewport.get_node_or_null("VaultSensor") as VaultSensor
	if _vault_sensor == null:
		_vault_sensor = VaultSensor.new()
		_vault_sensor.name = "VaultSensor"
		_subviewport.add_child(_vault_sensor)

	_touch_input = get_node_or_null("TouchInput") as TouchInput
	if _touch_input == null:
		_touch_input = TouchInput.new()
		_touch_input.name = "TouchInput"
		add_child(_touch_input)

	_router = get_node_or_null("GameplayRouter") as GameplayRouter
	if _router == null:
		_router = GameplayRouter.new()
		_router.name = "GameplayRouter"
		add_child(_router)

	_safe_layout = get_node_or_null("SafeAreaLayout") as SafeAreaLayout
	if _safe_layout == null:
		_safe_layout = SafeAreaLayout.new()
		_safe_layout.name = "SafeAreaLayout"
		add_child(_safe_layout)

	_debug_overlay = get_node_or_null("DebugOverlay") as DebugOverlay
	if _debug_overlay == null:
		_debug_overlay = DebugOverlay.new()
		_debug_overlay.name = "DebugOverlay"
		add_child(_debug_overlay)

	_swipe_test = get_node_or_null("SwipeTest") as SwipeTest
	if _swipe_test == null:
		_swipe_test = SwipeTest.new()
		_swipe_test.name = "SwipeTest"
		add_child(_swipe_test)


func _ensure_greybox_arena() -> void:
	if _arena == null or _arena.get_child_count() > 0:
		return

	var half_w := maxf(2.0, _get_tuning_float("escape.half_width", 7.0))
	var wall_t := 1.0
	var wall_h := 4.0

	var mat_floor := _make_mat(Color(0.32, 0.34, 0.37, 1.0))
	var mat_wall := _make_mat(Color(0.46, 0.48, 0.52, 1.0))
	var mat_corridor := _make_mat(Color(0.38, 0.45, 0.55, 1.0))
	var mat_vault := _make_mat(Color(0.75, 0.55, 0.25, 1.0))
	var mat_arch := _make_mat(Color(0.28, 0.65, 0.48, 1.0))
	var mat_pillar := _make_mat(Color(0.72, 0.34, 0.30, 1.0))

	_add_static_box("Floor", Vector3(0.0, -0.5, -45.0), Vector3(80.0, 1.0, 140.0), mat_floor)

	_add_static_box("WallSouth", Vector3(0.0, wall_h * 0.5, 20.5), Vector3(42.0, wall_h, wall_t), mat_wall)
	_add_static_box("WallWest", Vector3(-20.5, wall_h * 0.5, 2.5), Vector3(wall_t, wall_h, 36.0), mat_wall)
	_add_static_box("WallEast", Vector3(20.5, wall_h * 0.5, 2.5), Vector3(wall_t, wall_h, 36.0), mat_wall)

	var wing_w := maxf(1.0, 20.0 - half_w)
	var wing_center_x := half_w + wing_w * 0.5
	_add_static_box("WallNorthWest", Vector3(-wing_center_x, wall_h * 0.5, -15.5), Vector3(wing_w, wall_h, wall_t), mat_wall)
	_add_static_box("WallNorthEast", Vector3(wing_center_x, wall_h * 0.5, -15.5), Vector3(wing_w, wall_h, wall_t), mat_wall)

	var corridor_x := half_w + wall_t * 0.5
	_add_static_box("CorridorWallWest", Vector3(-corridor_x, wall_h * 0.5, -63.0), Vector3(wall_t, wall_h, 96.0), mat_corridor)
	_add_static_box("CorridorWallEast", Vector3(corridor_x, wall_h * 0.5, -63.0), Vector3(wall_t, wall_h, 96.0), mat_corridor)
	_add_static_box("CorridorWallEnd", Vector3(0.0, wall_h * 0.5, -111.5), Vector3(half_w * 2.0 + wall_t * 2.0, wall_h, wall_t), mat_corridor)

	var low_vault_box: StaticBody3D = _add_static_box("LowVaultBox", Vector3(-6.0, 0.45, -4.0), Vector3(2.4, 0.9, 1.0), mat_vault)
	low_vault_box.collision_layer = VaultLayers.WORLD | VaultLayers.VAULTABLE
	var low_vault_profile := VaultObstacleProfile.new()
	low_vault_profile.profile_id = &"low_vault_box"
	low_vault_profile.vaultable = true
	low_vault_profile.top_height_m = 0.9
	low_vault_profile.thickness_m = 1.0
	low_vault_profile.max_approach_angle_deg = 25.0
	var low_vault_obs := VaultObstacle.new()
	low_vault_obs.name = "VaultObstacle"
	low_vault_obs.profile = low_vault_profile
	low_vault_box.add_child(low_vault_obs)

	_add_static_box("SlideArchPostLeft", Vector3(4.0, 1.2, -5.0), Vector3(0.8, 2.4, 1.0), mat_arch)
	_add_static_box("SlideArchPostRight", Vector3(8.4, 1.2, -5.0), Vector3(0.8, 2.4, 1.0), mat_arch)
	_add_static_box("SlideArchLintel", Vector3(6.2, 1.6, -5.0), Vector3(5.2, 0.8, 1.0), mat_arch)

	_add_static_box("DodgePillar1", Vector3(-4.0, 1.5, 5.0), Vector3(0.8, 3.0, 0.8), mat_pillar)
	_add_static_box("DodgePillar2", Vector3(4.0, 1.5, 5.0), Vector3(0.8, 3.0, 0.8), mat_pillar)
	_add_static_box("DodgePillar3", Vector3(0.0, 1.5, 9.0), Vector3(0.8, 3.0, 0.8), mat_pillar)


func _add_static_box(box_name: String, pos: Vector3, box_size: Vector3, mat: StandardMaterial3D) -> StaticBody3D:
	var clamped_size := Vector3(maxf(0.5, box_size.x), maxf(0.5, box_size.y), maxf(0.5, box_size.z))
	var body := StaticBody3D.new()
	body.name = box_name
	body.position = pos

	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var shape := BoxShape3D.new()
	shape.size = clamped_size
	col.shape = shape
	body.add_child(col)

	var visual_slot := Node3D.new()
	visual_slot.name = "PropVisual"
	body.add_child(visual_slot)

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "MeshInstance3D"
	var box_mesh := BoxMesh.new()
	box_mesh.size = clamped_size
	mesh_inst.mesh = box_mesh
	mesh_inst.material_override = mat
	visual_slot.add_child(mesh_inst)

	_arena.add_child(body)
	return body


func _make_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	return mat


func _wire_systems() -> void:
	_router.bind(_touch_input, _player, _camera_rig, _vault_sensor)
	_router.set_arena_context(_subviewport)
	_debug_overlay.bind(_safe_layout, _touch_input, _player, _camera_rig)
	_debug_overlay.set_router(_router)
	_swipe_test.bind(_touch_input, _safe_layout)

	if not _debug_overlay.res_preset_changed.is_connected(Callable(self, "_on_res_preset_changed")):
		_debug_overlay.res_preset_changed.connect(Callable(self, "_on_res_preset_changed"))
	if not _debug_overlay.action_requested.is_connected(Callable(self, "_on_overlay_action")):
		_debug_overlay.action_requested.connect(Callable(self, "_on_overlay_action"))
	if not _player.gameplay_mode_changed.is_connected(Callable(self, "_on_context_changed")):
		_player.gameplay_mode_changed.connect(Callable(self, "_on_context_changed"))
	if not _camera_rig.profile_changed.is_connected(Callable(self, "_on_context_changed")):
		_camera_rig.profile_changed.connect(Callable(self, "_on_context_changed"))


func _on_vp_container_resized() -> void:
	call_deferred("_reapply_res_preset")


func _reapply_res_preset() -> void:
	apply_res_preset(_current_res_height)


func _on_res_preset_changed(height: int) -> void:
	apply_res_preset(height)


func _on_overlay_action(action: StringName) -> void:
	match action:
		&"cam":
			_router.handle_overlay_action(&"toggle_yaw")
		&"mode":
			_router.handle_overlay_action(&"cycle_mode")
		&"hit":
			if _player != null:
				_player.apply_stagger()
		&"swipe":
			if _swipe_test != null:
				_swipe_test.start_or_stop()
		&"log":
			var perf := _get_perf()
			if perf != null and perf.has_method("is_logging"):
				if bool(perf.call("is_logging")):
					perf.call("stop_session")
				else:
					perf.call("start_session")
		&"reload":
			var perf := _get_perf()
			if perf != null and perf.has_method("begin_reload_check"):
				perf.call("begin_reload_check")
			var tree := get_tree()
			if tree != null:
				tree.reload_current_scene()
		_:
			_router.handle_overlay_action(action)
	_sync_perf_context()


func _on_context_changed(_old_val: int, _new_val: int) -> void:
	_sync_perf_context()


func _sync_perf_context() -> void:
	var perf := _get_perf()
	if perf == null or not perf.has_method("set_context"):
		return
	var mode_name := "EXPLORATION"
	if _player != null:
		var m_keys := Player.GameplayMode.keys()
		var m_idx := _player.get_gameplay_mode()
		if m_idx >= 0 and m_idx < m_keys.size():
			mode_name = str(m_keys[m_idx])
	var profile_name := "exploration"
	if _camera_rig != null:
		var p_keys := CameraRig.ProfileId.keys()
		var p_idx := _camera_rig.get_profile_id()
		if p_idx >= 0 and p_idx < p_keys.size():
			profile_name = str(p_keys[p_idx]).to_lower()
	perf.call("set_context", mode_name, profile_name)


func _get_perf() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/Perf")


func _get_tuning() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/Tuning")


func _get_tuning_float(key: String, fallback: float) -> float:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", key, fallback))
	return fallback


func _get_tuning_int(key: String, fallback: int) -> int:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_int"):
		return int(tuning.call("get_int", key, fallback))
	return fallback
