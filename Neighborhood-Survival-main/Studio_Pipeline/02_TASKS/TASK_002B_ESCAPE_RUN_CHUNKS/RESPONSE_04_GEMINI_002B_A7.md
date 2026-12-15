# Gemini Response (RESPONSE_04_GEMINI_002B_A7)
- URL: https://gemini.google.com/app/eeea81c99cb6834d?pli=1
- Blocks: 2

## Game/scripts/chunk_lab.gd
Heading: `File: Game/scripts/chunk_lab.gd`
```gdscript
class_name ChunkLab
extends Node

const TuningScript := preload("res://scripts/tuning.gd")
const ValidatorScript := preload("res://scripts/chunks/chunk_pair_validator.gd")
const DirectorScript := preload("res://scripts/chunks/run_director.gd")
const ManagerScript := preload("res://scripts/chunks/chunk_manager.gd")

const LIBRARY_PATH := "res://chunks/chunk_library.tres"
const PAIRS_JSON_PATH := "res://configuration/chunk_pairs.json"
const REFERENCE_ASPECT := 1612.0 / 720.0
const FALLBACK_CANVAS_SIZE := Vector2(1612.0, 720.0)
const DEFAULT_FORWARD_SPEED := 5.5
const CAMERA_OFFSET := Vector3(0.0, 3.2, 6.0)
const CAMERA_LOOK_TARGET_OFFSET := Vector3(0.0, 1.2, -14.0)

var _tuning: Node = null
var _owns_tuning: bool = false

var _vp_container: SubViewportContainer = null
var _subviewport: SubViewport = null
var _chunk_container: Node3D = null
var _mover: Node3D = null
var _lab_camera: Camera3D = null

var _hud_panel: PanelContainer = null
var _lbl_title: Label = null
var _lbl_chunk: Label = null
var _lbl_distance: Label = null
var _lbl_stats: Label = null

var _lib: ChunkLibrary = null
var _pairs: ChunkPairValidator.PairMatrix = null
var _director: RunDirector = null
var _chunk_mgr: ChunkManager = null

var _running: bool = false
var _forward_speed: float = DEFAULT_FORWARD_SPEED
var _distance_m: float = 0.0
var _camera_basis: Basis = Basis.IDENTITY


func _ready() -> void:
	_resolve_tuning()
	_cache_scene_nodes()
	_configure_viewport()
	_position_hud_in_safe_rect()
	_connect_window_signals()

	_forward_speed = _get_tuning_float("escape.forward_speed", DEFAULT_FORWARD_SPEED)
	_camera_basis = Basis.looking_at(CAMERA_LOOK_TARGET_OFFSET - CAMERA_OFFSET, Vector3.UP)
	_sync_mover_and_camera()

	_bootstrap_run()


func _exit_tree() -> void:
	_running = false
	var win := get_window()
	if win != null and win.size_changed.is_connected(Callable(self, "_on_window_resized")):
		win.size_changed.disconnect(Callable(self, "_on_window_resized"))
	if _owns_tuning and _tuning != null and is_instance_valid(_tuning):
		_tuning.free()
		_tuning = null
		_owns_tuning = false


func _physics_process(delta: float) -> void:
	if not _running or delta <= 0.0:
		return
	_distance_m += _forward_speed * delta
	_sync_mover_and_camera()
	if _chunk_mgr != null:
		_chunk_mgr.update_progress(_distance_m)
	_update_hud()


func get_chunk_manager() -> ChunkManager:
	return _chunk_mgr


func get_run_director() -> RunDirector:
	return _director


func get_distance_m() -> float:
	return _distance_m


func is_run_active() -> bool:
	return _running


func _resolve_tuning() -> void:
	_tuning = get_node_or_null("/root/Tuning")
	if _tuning == null:
		_tuning = TuningScript.new()
		_tuning.call("reload")
		_owns_tuning = true


func _cache_scene_nodes() -> void:
	_vp_container = get_node_or_null("SubViewportContainer") as SubViewportContainer
	if _vp_container != null:
		_subviewport = _vp_container.get_node_or_null("SubViewport") as SubViewport
	if _subviewport != null:
		_chunk_container = _subviewport.get_node_or_null("ChunkManagerContainer") as Node3D
		_mover = _subviewport.get_node_or_null("Mover") as Node3D
		_lab_camera = _subviewport.get_node_or_null("LabCamera") as Camera3D
		if _lab_camera != null:
			_lab_camera.current = true

	var hud_layer := get_node_or_null("HudLayer") as CanvasLayer
	if hud_layer != null:
		_hud_panel = hud_layer.get_node_or_null("SafePanel") as PanelContainer
		if _hud_panel != null:
			var box := _hud_panel.get_node_or_null("HudBox")
			if box != null:
				_lbl_title = box.get_node_or_null("TitleLabel") as Label
				_lbl_chunk = box.get_node_or_null("ChunkLabel") as Label
				_lbl_distance = box.get_node_or_null("DistanceLabel") as Label
				_lbl_stats = box.get_node_or_null("StatsLabel") as Label


func _configure_viewport() -> void:
	if _vp_container == null or _subviewport == null:
		return
	var res_h := _get_tuning_int("system.default_res_height", 576)
	if res_h <= 0:
		res_h = 576
	var res_w := int(round(float(res_h) * REFERENCE_ASPECT))
	_vp_container.stretch = false
	_subviewport.size = Vector2i(res_w, res_h)
	_subviewport.msaa_3d = Viewport.MSAA_DISABLED
	_vp_container.size = Vector2(float(res_w), float(res_h))
	_fit_viewport_container()


func _fit_viewport_container() -> void:
	if _vp_container == null or _subviewport == null:
		return
	var canvas_size := _get_canvas_size()
	var vp_size := Vector2(_subviewport.size)
	if vp_size.x > 0.0 and vp_size.y > 0.0:
		_vp_container.position = Vector2.ZERO
		_vp_container.size = vp_size
		_vp_container.scale = Vector2(canvas_size.x / vp_size.x, canvas_size.y / vp_size.y)


func _connect_window_signals() -> void:
	var win := get_window()
	if win != null and not win.size_changed.is_connected(Callable(self, "_on_window_resized")):
		win.size_changed.connect(Callable(self, "_on_window_resized"))


func _on_window_resized() -> void:
	_fit_viewport_container()
	_position_hud_in_safe_rect()


func _bootstrap_run() -> void:
	if not ResourceLoader.exists(LIBRARY_PATH):
		push_error("ChunkLab: missing chunk library at %s" % LIBRARY_PATH)
		return

	var lib_res: Resource = ResourceLoader.load(LIBRARY_PATH)
	_lib = lib_res as ChunkLibrary
	if _lib == null:
		push_error("ChunkLab: failed to load ChunkLibrary from %s" % LIBRARY_PATH)
		return

	var expected_hash: String = ChunkPairValidator.compute_library_hash(_lib, _tuning)
	_pairs = ChunkPairValidator.PairMatrix.load_json(PAIRS_JSON_PATH, _lib, expected_hash)
	if _pairs != null:
		_start_chunk_manager()
	else:
		call_deferred("_build_pairs_async")


func _build_pairs_async() -> void:
	if not is_inside_tree() or _lib == null or _subviewport == null:
		return
	var temp_host := Node3D.new()
	temp_host.name = "_LabValidatorHost"
	_subviewport.add_child(temp_host)

	var validator: ChunkPairValidator = ValidatorScript.new()
	var built: ChunkPairValidator.PairMatrix = await validator.validate_library(_lib, temp_host)

	if is_instance_valid(temp_host):
		if temp_host.get_parent() != null:
			temp_host.get_parent().remove_child(temp_host)
		temp_host.queue_free()

	if not is_inside_tree():
		return
	_pairs = built
	if _pairs != null:
		_start_chunk_manager()


func _start_chunk_manager() -> void:
	if _lib == null or _pairs == null or _subviewport == null:
		return

	_director = DirectorScript.new()
	_director.setup(_lib, _pairs, _tuning)
	_director.reset(-1)

	_chunk_mgr = ManagerScript.new()
	_chunk_mgr.name = "ChunkManager"
	var parent_3d: Node = _chunk_container if _chunk_container != null else _subviewport
	parent_3d.add_child(_chunk_mgr)

	var ok: bool = _chunk_mgr.setup(_director, _pairs, _lib)
	if not ok:
		push_error("ChunkLab: ChunkManager.setup() rejected pair matrix")
		return

	_distance_m = 0.0
	_chunk_mgr.start_run(Transform3D.IDENTITY)
	_running = true
	_sync_mover_and_camera()
	_update_hud()


func _sync_mover_and_camera() -> void:
	var mover_pos := Vector3(0.0, 0.0, -_distance_m)
	if _mover != null:
		_mover.position = mover_pos
	if _lab_camera != null:
		_lab_camera.transform = Transform3D(_camera_basis, mover_pos + CAMERA_OFFSET)


func _position_hud_in_safe_rect() -> void:
	if _hud_panel == null:
		return
	var safe_rect := _compute_safe_rect()
	_hud_panel.position = safe_rect.position
	_hud_panel.size = Vector2(minf(440.0, safe_rect.size.x), 112.0)


func _update_hud() -> void:
	if _lbl_chunk == null or _lbl_distance == null or _lbl_stats == null:
		return
	var cur_idx: int = _chunk_mgr.get_current_index() if _chunk_mgr != null else -1
	var cur_id: String = String(_chunk_mgr.get_chunk_id(cur_idx)) if (_chunk_mgr != null and cur_idx >= 0) else "NONE"
	var cm_stats: Dictionary = _chunk_mgr.get_stats() if _chunk_mgr != null else {}
	var dir_stats: Dictionary = _director.get_stats() if _director != null else {}
	var active_roots: int = int(cm_stats.get("active_roots", 0))
	var fallback_count: int = int(dir_stats.get("fallbacks", 0))

	if _lbl_title != null:
		_lbl_title.text = "CHUNK LAB (STANDALONE)"
	_lbl_chunk.text = "chunk_id: %s | chunk_index: %d" % [cur_id, cur_idx]
	_lbl_distance.text = "distance_m: %.1f m (%.1f m/s)" % [_distance_m, _forward_speed]
	_lbl_stats.text = "active_roots: %d | fallback_count: %d" % [active_roots, fallback_count]


func _compute_safe_rect() -> Rect2:
	var fallback_dpi := _get_tuning_float("ui.fallback_dpi", 320.0)
	if fallback_dpi <= 0.0:
		fallback_dpi = 320.0
	var dpi := maxf(float(DisplayServer.screen_get_dpi()), fallback_dpi)
	var scale_px_per_dp := maxf(2.0, dpi / 160.0)
	var margin_dp := maxf(0.0, _get_tuning_float("ui.cutout_margin_dp", 8.0))
	var margin_px := margin_dp * scale_px_per_dp

	var canvas_size := _get_canvas_size()
	var full_rect := Rect2(Vector2.ZERO, canvas_size)
	var base_safe := full_rect

	var raw_safe: Rect2i = DisplayServer.get_display_safe_area()
	if raw_safe.size.x > 0 and raw_safe.size.y > 0:
		var candidate := Rect2(Vector2(raw_safe.position), Vector2(raw_safe.size))
		var clipped := full_rect.intersection(candidate)
		if clipped.size.x > 0.0 and clipped.size.y > 0.0:
			base_safe = clipped

	var inset := base_safe.grow(-margin_px)
	if inset.size.x < 0.0:
		inset.size.x = 0.0
	if inset.size.y < 0.0:
		inset.size.y = 0.0
	return full_rect.intersection(inset)


func _get_canvas_size() -> Vector2:
	if is_inside_tree():
		var vp := get_viewport()
		if vp != null:
			var sz := vp.get_visible_rect().size
			if sz.x > 0.0 and sz.y > 0.0:
				return sz
	var win_sz := DisplayServer.window_get_size()
	if win_sz.x > 0 and win_sz.y > 0:
		return Vector2(win_sz)
	return FALLBACK_CANVAS_SIZE


func _get_tuning_float(key: String, fallback: float) -> float:
	if _tuning != null and _tuning.has_method("get_float"):
		return float(_tuning.call("get_float", key, fallback))
	return fallback


func _get_tuning_int(key: String, fallback: int) -> int:
	if _tuning != null and _tuning.has_method("get_int"):
		return int(_tuning.call("get_int", key, fallback))
	return fallback
```

## Game/scenes/chunk_lab.tscn
Heading: `File: Game/scenes/chunk_lab.tscn`
```code snippet
[gd_scene load_steps=5 format=3]

[ext_resource type="Script" path="res://scripts/chunk_lab.gd" id="1_chunk_lab"]

[sub_resource type="ProceduralSkyMaterial" id="ProceduralSkyMaterial_lab"]

[sub_resource type="Sky" id="Sky_lab"]
sky_material = SubResource("ProceduralSkyMaterial_lab")

[sub_resource type="Environment" id="Environment_lab"]
background_mode = 2
sky = SubResource("Sky_lab")
ambient_light_source = 3
ambient_light_sky_contribution = 0.6
tonemap_mode = 2
ssao_enabled = false
sdfgi_enabled = false
glow_enabled = false

[node name="ChunkLab" type="Node"]
script = ExtResource("1_chunk_lab")

[node name="SubViewportContainer" type="SubViewportContainer" parent="."]
offset_right = 1290.0
offset_bottom = 576.0
mouse_filter = 2
stretch = false

[node name="SubViewport" type="SubViewport" parent="SubViewportContainer"]
handle_input_locally = false
msaa_3d = 0
size = Vector2i(1290, 576)
render_target_update_mode = 4

[node name="WorldEnvironment" type="WorldEnvironment" parent="SubViewportContainer/SubViewport"]
environment = SubResource("Environment_lab")

[node name="DirectionalLight3D" type="DirectionalLight3D" parent="SubViewportContainer/SubViewport"]
transform = Transform3D(0.866025, 0.353553, -0.353553, 0, 0.707107, 0.707107, 0.5, -0.612372, 0.612372, 0, 12, 0)
shadow_enabled = false

[node name="ChunkManagerContainer" type="Node3D" parent="SubViewportContainer/SubViewport"]

[node name="Mover" type="Node3D" parent="SubViewportContainer/SubViewport"]

[node name="LabCamera" type="Camera3D" parent="SubViewportContainer/SubViewport"]
transform = Transform3D(1, 0, 0, 0, 0.995037, 0.0995037, 0, -0.0995037, 0.995037, 0, 3.2, 6)
current = true
fov = 75.0

[node name="HudLayer" type="CanvasLayer" parent="."]
layer = 10

[node name="SafePanel" type="PanelContainer" parent="HudLayer"]
offset_left = 16.0
offset_top = 16.0
offset_right = 456.0
offset_bottom = 128.0
mouse_filter = 2

[node name="HudBox" type="VBoxContainer" parent="HudLayer/SafePanel"]
layout_mode = 2
mouse_filter = 2

[node name="TitleLabel" type="Label" parent="HudLayer/SafePanel/HudBox"]
layout_mode = 2
mouse_filter = 2
text = "CHUNK LAB (STANDALONE)"

[node name="ChunkLabel" type="Label" parent="HudLayer/SafePanel/HudBox"]
layout_mode = 2
mouse_filter = 2
text = "chunk_id: NONE | chunk_index: -1"

[node name="DistanceLabel" type="Label" parent="HudLayer/SafePanel/HudBox"]
layout_mode = 2
mouse_filter = 2
text = "distance_m: 0.0 m"

[node name="StatsLabel" type="Label" parent="HudLayer/SafePanel/HudBox"]
layout_mode = 2
mouse_filter = 2
text = "active_roots: 0 | fallback_count: 0"
```
