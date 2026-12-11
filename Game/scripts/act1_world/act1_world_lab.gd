extends Node3D

@onready var _player: Player = $Player as Player
@onready var _camera_rig: CameraRig = $CameraRig as CameraRig
@onready var _touch_input: TouchInput = $TouchInput as TouchInput
@onready var _router: GameplayRouter = $GameplayRouter as GameplayRouter
@onready var _safe_layout: SafeAreaLayout = $SafeAreaLayout as SafeAreaLayout
@onready var _debug_overlay: DebugOverlay = $DebugOverlay as DebugOverlay
@onready var _player_visual: Node3D = $Player/PlayerVisual as Node3D
@onready var _hamad_model: Node3D = $Player/PlayerVisual/HamadModel as Node3D


func _ready() -> void:
	if (
		_player == null
		or _camera_rig == null
		or _touch_input == null
		or _router == null
		or _safe_layout == null
		or _debug_overlay == null
		or _player_visual == null
		or _hamad_model == null
	):
		push_error("Act1WorldLab: Required player, camera, input, router, HUD, or Hamad visual node is missing.")
		return

	_install_hamad_visual()
	_router.bind(_touch_input, _player, _camera_rig)
	_debug_overlay.bind(_safe_layout, _touch_input, _player, _camera_rig)
	_debug_overlay.set_router(_router)
	_debug_overlay.action_requested.connect(_on_overlay_action)

	for key in ["fps", "res", "hit", "swipe", "log", "reload", "fight"]:
		var button := _debug_overlay.get_button(key)
		if button != null:
			button.hide()

	_add_touch_hint()
	print("Act1WorldLab controls ready: drag left to move; drag right to look. Hamad visual loaded.")


func _process(_delta: float) -> void:
	var animation_player := _hamad_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animation_player == null:
		return

	var is_moving := _player.get_speed_xz() > 0.35
	if is_moving:
		if animation_player.current_animation != "Hero/Run":
			animation_player.play("Hero/Run")
		animation_player.speed_scale = clampf(_player.get_speed_xz() / 1.2, 0.75, 5.0)
	elif animation_player.is_playing():
		animation_player.stop()


func _install_hamad_visual() -> void:
	_hamad_model.scale = Vector3.ONE * 0.94
	var placeholder_body := _player_visual.get_node_or_null("BodyMesh") as MeshInstance3D
	if placeholder_body != null:
		placeholder_body.hide()
	var forward_marker := _player_visual.get_node_or_null("ForwardMarker") as MeshInstance3D
	if forward_marker != null:
		forward_marker.hide()

	for mesh_node in _find_mesh_instances(_hamad_model):
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var animation_player := _hamad_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animation_player == null or not _prepare_run_animation(animation_player):
		push_warning("Act1WorldLab: Hamad model loaded without a usable run animation.")


func _prepare_run_animation(animation_player: AnimationPlayer) -> bool:
	var source_library := animation_player.get_animation_library(&"")
	if source_library == null:
		return false
	var source_names := source_library.get_animation_list()
	if source_names.is_empty():
		return false

	var run_animation := source_library.get_animation(source_names[0]).duplicate() as Animation
	if run_animation == null:
		return false

	var last_key_time := 0.0
	for track_index in range(run_animation.get_track_count()):
		var key_count := run_animation.track_get_key_count(track_index)
		if key_count > 0:
			last_key_time = maxf(last_key_time, run_animation.track_get_key_time(track_index, key_count - 1))

	if last_key_time <= 0.0:
		return false

	for track_index in range(run_animation.get_track_count()):
		if run_animation.track_get_type(track_index) != Animation.TYPE_POSITION_3D:
			continue
		if not str(run_animation.track_get_path(track_index)).ends_with(":Hips"):
			continue
		if run_animation.track_get_key_count(track_index) == 0:
			continue
		var first_position: Vector3 = run_animation.track_get_key_value(track_index, 0)
		for key_index in range(run_animation.track_get_key_count(track_index)):
			var position: Vector3 = run_animation.track_get_key_value(track_index, key_index)
			run_animation.track_set_key_value(
				track_index,
				key_index,
				Vector3(first_position.x, position.y, first_position.z)
			)

	run_animation.length = last_key_time
	run_animation.loop_mode = Animation.LOOP_LINEAR
	var hero_library := AnimationLibrary.new()
	if hero_library.add_animation(&"Run", run_animation) != OK:
		return false
	if animation_player.has_animation_library(&"Hero"):
		animation_player.remove_animation_library(&"Hero")
	if animation_player.add_animation_library(&"Hero", hero_library) != OK:
		return false
	return true


func _find_mesh_instances(node: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		result.append(node as MeshInstance3D)
	for child in node.get_children():
		result.append_array(_find_mesh_instances(child))
	return result


func _on_overlay_action(action: StringName) -> void:
	match action:
		&"cam":
			_router.handle_overlay_action(&"toggle_yaw")
		&"mode":
			_router.cycle_mode()


func _add_touch_hint() -> void:
	var hint_layer := CanvasLayer.new()
	hint_layer.name = "TouchControlsHint"
	hint_layer.layer = 11
	add_child(hint_layer)

	var hint := Label.new()
	hint.name = "Instructions"
	hint.text = "DRAG LEFT TO MOVE     |     DRAG RIGHT TO LOOK"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.anchor_left = 0.0
	hint.anchor_right = 1.0
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_top = -62.0
	hint.offset_bottom = -34.0
	hint.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.95))
	hint.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.07, 1.0))
	hint.add_theme_constant_override("outline_size", 4)
	hint.add_theme_font_size_override("font_size", 18)
	hint_layer.add_child(hint)
