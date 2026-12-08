# Gemini Response (RESPONSE_04_GEMINI_BATCH_E)
- URL: https://gemini.google.com/app/eeea81c99cb6834d?pli=1
- Blocks: 4

## Game/scripts/swipe_test.gd
Heading: `Game/scripts/swipe_test.gd`
```GDScript
class_name SwipeTest
extends Node

const CSV_PATH := "user://swipe_test.csv"
const DEFAULT_TRIALS := 50
const TARGET_RATIO := 0.94

const CARDINALS: Array[Vector2i] = [
	Vector2i(0, -1),
	Vector2i(0, 1),
	Vector2i(-1, 0),
	Vector2i(1, 0),
]

signal test_started(total_trials: int)
signal trial_recorded(trial: int, expected: String, actual: String, correct: bool, latency_ms: int)
signal test_finished(summary: Dictionary)

var _touch_input: TouchInput = null
var _safe_layout: SafeAreaLayout = null

var _running: bool = false
var _total_trials: int = DEFAULT_TRIALS
var _trials: Array[Vector2i] = []
var _trial_index: int = 0
var _passed_count: int = 0
var _trial_start_ms: int = 0
var _csv_file: FileAccess = null
var _last_summary: Dictionary = {}

var _canvas: CanvasLayer = null
var _panel: PanelContainer = null
var _prompt_label: Label = null
var _status_label: Label = null


func _ready() -> void:
	_ensure_ui()
	_update_layout()
	_set_ui_visible(false)


func _exit_tree() -> void:
	_disconnect_refs()
	_close_csv()


func bind(p_input: TouchInput, p_safe_layout: SafeAreaLayout) -> void:
	_disconnect_refs()
	_touch_input = p_input
	_safe_layout = p_safe_layout

	if _touch_input != null and not _touch_input.swipe.is_connected(Callable(self, "_on_swipe")):
		_touch_input.swipe.connect(Callable(self, "_on_swipe"))
	if _safe_layout != null and not _safe_layout.layout_changed.is_connected(Callable(self, "_update_layout")):
		_safe_layout.layout_changed.connect(Callable(self, "_update_layout"))

	_update_layout()


func start_or_stop() -> void:
	if _running:
		stop_test()
	else:
		start_test(DEFAULT_TRIALS)


func start_test(total_trials: int = DEFAULT_TRIALS) -> void:
	if _running:
		stop_test()

	_total_trials = maxi(1, total_trials)
	_trials = _build_balanced_trials(_total_trials)
	_trial_index = 0
	_passed_count = 0
	_running = true
	_trial_start_ms = Time.get_ticks_msec()
	_last_summary = {}

	_close_csv()
	_csv_file = FileAccess.open(CSV_PATH, FileAccess.WRITE)
	if _csv_file != null:
		_csv_file.store_line("trial,expected,actual,correct,latency_ms")
		_csv_file.flush()
	else:
		push_warning("SwipeTest: failed to open %s for writing" % CSV_PATH)

	_ensure_ui()
	_update_layout()
	_set_ui_visible(true)
	_refresh_prompt_ui()

	print("SWIPE_TEST_START trials=%d csv=%s" % [_total_trials, CSV_PATH])
	test_started.emit(_total_trials)


func stop_test() -> void:
	if not _running:
		return
	_finish_test(true)


func is_running() -> bool:
	return _running


func get_last_summary() -> Dictionary:
	return _last_summary.duplicate(true)


func get_current_expected_direction() -> Vector2i:
	if not _running or _trial_index < 0 or _trial_index >= _trials.size():
		return Vector2i.ZERO
	return _trials[_trial_index]


func _on_swipe(direction: Vector2i) -> void:
	if not _running or _trial_index >= _trials.size():
		return

	var now_ms := Time.get_ticks_msec()
	var latency_ms := maxi(0, now_ms - _trial_start_ms)
	var expected_vec := _trials[_trial_index]
	var expected_name := _dir_name(expected_vec)
	var actual_name := _dir_name(direction)
	var correct := (direction == expected_vec)
	if correct:
		_passed_count += 1

	var trial_num := _trial_index + 1
	if _csv_file != null:
		_csv_file.store_line("%d,%s,%s,%d,%d" % [
			trial_num,
			expected_name,
			actual_name,
			1 if correct else 0,
			latency_ms,
		])
		_csv_file.flush()

	trial_recorded.emit(trial_num, expected_name, actual_name, correct, latency_ms)

	_trial_index += 1
	_trial_start_ms = now_ms

	if _trial_index >= _trials.size():
		_finish_test(false)
	else:
		_refresh_prompt_ui()


func _finish_test(aborted: bool) -> void:
	_running = false
	_close_csv()

	var completed := _trial_index
	var target_pass := int(ceil(float(_total_trials) * TARGET_RATIO))
	var pass_rate := float(_passed_count) / float(_total_trials) if _total_trials > 0 else 0.0
	var verdict := "ABORTED" if aborted else ("PASS" if _passed_count >= target_pass else "FAIL")

	_last_summary = {
		"total": _total_trials,
		"completed": completed,
		"passed": _passed_count,
		"failed": completed - _passed_count,
		"target_pass": target_pass,
		"pass_rate": pass_rate,
		"verdict": verdict,
		"aborted": aborted,
		"csv_path": CSV_PATH,
		"summary_label": "%d / %d" % [_passed_count, _total_trials],
	}

	if _prompt_label != null and _status_label != null:
		_prompt_label.text = "SWIPE TEST %s" % verdict
		_status_label.text = "PASSED %d / %d (target >= %d)" % [_passed_count, _total_trials, target_pass]

	print(
		"SWIPE_TEST_SUMMARY passed=%d/%d completed=%d target=%d/%d verdict=%s"
		% [_passed_count, _total_trials, completed, target_pass, _total_trials, verdict]
	)
	test_finished.emit(_last_summary.duplicate(true))


func _build_balanced_trials(count: int) -> Array[Vector2i]:
	var seq: Array[Vector2i] = []
	for i in range(count):
		seq.append(CARDINALS[i % CARDINALS.size()])

	var rng := RandomNumberGenerator.new()
	rng.seed = 2026002
	for i in range(seq.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := seq[i]
		seq[i] = seq[j]
		seq[j] = tmp
	return seq


func _dir_name(dir: Vector2i) -> String:
	if dir == Vector2i(0, -1):
		return "UP"
	if dir == Vector2i(0, 1):
		return "DOWN"
	if dir == Vector2i(-1, 0):
		return "LEFT"
	if dir == Vector2i(1, 0):
		return "RIGHT"
	return "UNKNOWN"


func _dir_arrow(dir: Vector2i) -> String:
	if dir == Vector2i(0, -1):
		return "^ UP ^"
	if dir == Vector2i(0, 1):
		return "v DOWN v"
	if dir == Vector2i(-1, 0):
		return "< LEFT <"
	if dir == Vector2i(1, 0):
		return "> RIGHT >"
	return "?"


func _ensure_ui() -> void:
	if _canvas != null:
		return

	_canvas = CanvasLayer.new()
	_canvas.name = "SwipeTestCanvas"
	_canvas.layer = 12
	add_child(_canvas)

	_panel = PanelContainer.new()
	_panel.name = "SwipePromptPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.name = "SwipePromptBox"
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(vbox)

	_prompt_label = Label.new()
	_prompt_label.name = "PromptLabel"
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_label.add_theme_font_size_override("font_size", 28)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.45, 1.0))
	vbox.add_child(_prompt_label)

	_status_label = Label.new()
	_status_label.name = "StatusLabel"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_label.add_theme_font_size_override("font_size", 18)
	_status_label.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0, 1.0))
	vbox.add_child(_status_label)


func _update_layout() -> void:
	if _panel == null:
		return

	var safe_rect := Rect2(Vector2(16.0, 16.0), Vector2(1580.0, 688.0))
	var cutouts: Array[Rect2] = []
	var btn_clear_y := 228.0
	if _safe_layout != null:
		safe_rect = _safe_layout.get_safe_rect()
		cutouts = _safe_layout.get_cutout_rects()
		var btn_px := maxf(96.0, _safe_layout.dp_to_px(48.0))
		var gap_px := maxf(16.0, _safe_layout.dp_to_px(8.0))
		btn_clear_y = 2.0 * btn_px + 2.0 * gap_px

	var panel_size := Vector2(minf(460.0, safe_rect.size.x * 0.5), 96.0)
	var candidate_pos := Vector2(
		safe_rect.position.x + (safe_rect.size.x - panel_size.x) * 0.5,
		safe_rect.position.y + minf(btn_clear_y, maxf(0.0, safe_rect.size.y - panel_size.y - 48.0))
	)
	var candidate_rect := Rect2(candidate_pos, panel_size)

	for c_rect in cutouts:
		if candidate_rect.intersects(c_rect):
			candidate_pos.y = maxf(candidate_pos.y, c_rect.end.y + 16.0)
			candidate_rect = Rect2(candidate_pos, panel_size)

	var max_y := safe_rect.end.y - panel_size.y - 40.0
	candidate_pos.y = clampf(candidate_pos.y, safe_rect.position.y, maxf(safe_rect.position.y, max_y))
	_panel.position = candidate_pos
	_panel.size = panel_size


func _refresh_prompt_ui() -> void:
	if _prompt_label == null or _status_label == null:
		return
	if _trial_index < _trials.size():
		var dir := _trials[_trial_index]
		_prompt_label.text = "SWIPE %s" % _dir_arrow(dir)
		_status_label.text = "Trial %d / %d | Passed %d" % [_trial_index + 1, _total_trials, _passed_count]


func _set_ui_visible(vis: bool) -> void:
	if _panel != null:
		_panel.visible = vis


func _close_csv() -> void:
	if _csv_file != null:
		_csv_file.flush()
		_csv_file.close()
		_csv_file = null


func _disconnect_refs() -> void:
	if _touch_input != null and is_instance_valid(_touch_input):
		if _touch_input.swipe.is_connected(Callable(self, "_on_swipe")):
			_touch_input.swipe.disconnect(Callable(self, "_on_swipe"))
	if _safe_layout != null and is_instance_valid(_safe_layout):
		if _safe_layout.layout_changed.is_connected(Callable(self, "_update_layout")):
			_safe_layout.layout_changed.disconnect(Callable(self, "_update_layout"))
```

## Game/scripts/main.gd
Heading: `Game/scripts/main.gd`
```GDScript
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
	_vp_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vp_container.stretch = true
	_vp_container.stretch_shrink = 1
	_vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not _vp_container.resized.is_connected(Callable(self, "_on_vp_container_resized")):
		_vp_container.resized.connect(Callable(self, "_on_vp_container_resized"))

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

	_add_static_box("LowVaultBox", Vector3(-6.0, 0.45, -4.0), Vector3(2.4, 0.9, 1.0), mat_vault)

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
	_router.bind(_touch_input, _player, _camera_rig)
	_debug_overlay.bind(_safe_layout, _touch_input, _player, _camera_rig)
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
```

## Game/scenes/player.tscn
Heading: `Game/scenes/player.tscn`
```Code snippet
[gd_scene load_steps=5 format=3]

[ext_resource type="Script" path="res://scripts/player.gd" id="1_player"]

[sub_resource type="CapsuleShape3D" id="CapsuleShape3D_body"]
radius = 0.35
height = 1.75

[sub_resource type="CapsuleMesh" id="CapsuleMesh_body"]
radius = 0.35
height = 1.75

[sub_resource type="BoxMesh" id="BoxMesh_nose"]
size = Vector3(0.16, 0.16, 0.35)

[node name="Player" type="CharacterBody3D"]
script = ExtResource("1_player")

[node name="CollisionShape3D" type="CollisionShape3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.875, 0)
shape = SubResource("CapsuleShape3D_body")

[node name="PlayerVisual" type="Node3D" parent="."]

[node name="BodyMesh" type="MeshInstance3D" parent="PlayerVisual"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.875, 0)
mesh = SubResource("CapsuleMesh_body")

[node name="ForwardMarker" type="MeshInstance3D" parent="PlayerVisual"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 1.45, -0.35)
mesh = SubResource("BoxMesh_nose")
```

## Game/scenes/main.tscn
Heading: `Game/scenes/main.tscn`
```Code snippet
[gd_scene load_steps=12 format=3]

[ext_resource type="Script" path="res://scripts/main.gd" id="1_main"]
[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="2_player"]
[ext_resource type="Script" path="res://scripts/camera_rig.gd" id="3_camera_rig"]
[ext_resource type="Script" path="res://scripts/touch_input.gd" id="4_touch_input"]
[ext_resource type="Script" path="res://scripts/gameplay_router.gd" id="5_router"]
[ext_resource type="Script" path="res://scripts/safe_area_layout.gd" id="6_safe_layout"]
[ext_resource type="Script" path="res://scripts/debug_overlay.gd" id="7_debug_overlay"]
[ext_resource type="Script" path="res://scripts/swipe_test.gd" id="8_swipe_test"]

[sub_resource type="ProceduralSkyMaterial" id="ProceduralSkyMaterial_main"]

[sub_resource type="Sky" id="Sky_main"]
sky_material = SubResource("ProceduralSkyMaterial_main")

[sub_resource type="Environment" id="Environment_main"]
background_mode = 2
sky = SubResource("Sky_main")
ambient_light_source = 3
ambient_light_sky_contribution = 0.6
tonemap_mode = 2
ssao_enabled = false
sdfgi_enabled = false
glow_enabled = false

[node name="Main" type="Node"]
script = ExtResource("1_main")

[node name="SubViewportContainer" type="SubViewportContainer" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
stretch = true

[node name="SubViewport" type="SubViewport" parent="SubViewportContainer"]
handle_input_locally = false
msaa_3d = 0
size = Vector2i(1290, 576)
render_target_update_mode = 4

[node name="WorldEnvironment" type="WorldEnvironment" parent="SubViewportContainer/SubViewport"]
environment = SubResource("Environment_main")

[node name="DirectionalLight3D" type="DirectionalLight3D" parent="SubViewportContainer/SubViewport"]
transform = Transform3D(0.866025, 0.353553, -0.353553, 0, 0.707107, 0.707107, 0.5, -0.612372, 0.612372, 0, 12, 0)
shadow_enabled = false

[node name="GreyboxArena" type="Node3D" parent="SubViewportContainer/SubViewport"]

[node name="Player" parent="SubViewportContainer/SubViewport" instance=ExtResource("2_player")]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.1, 0)

[node name="CameraRig" type="Node3D" parent="SubViewportContainer/SubViewport"]
script = ExtResource("3_camera_rig")

[node name="SpringArm3D" type="SpringArm3D" parent="SubViewportContainer/SubViewport/CameraRig"]
spring_length = 5.0

[node name="Camera3D" type="Camera3D" parent="SubViewportContainer/SubViewport/CameraRig/SpringArm3D"]
current = true
fov = 70.0

[node name="TouchInput" type="Node" parent="."]
script = ExtResource("4_touch_input")

[node name="GameplayRouter" type="Node" parent="."]
script = ExtResource("5_router")

[node name="SafeAreaLayout" type="Node" parent="."]
script = ExtResource("6_safe_layout")

[node name="DebugOverlay" type="CanvasLayer" parent="."]
layer = 10
script = ExtResource("7_debug_overlay")

[node name="SwipeTest" type="Node" parent="."]
script = ExtResource("8_swipe_test")
```
