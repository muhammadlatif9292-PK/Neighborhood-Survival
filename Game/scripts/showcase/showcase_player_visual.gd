class_name ShowcasePlayerVisual
extends Node3D

const MANNEQUIN_SCENE_PATH: String = "res://assets/showcase/mannequin/AnimationLibrary_Godot_Standard.gltf"

# LocomotionState mirrors Player.LocomotionState without coupling player.gd
const STATE_IDLE: int = 0
const STATE_MOVING: int = 1
const STATE_SPRINTING: int = 2
const STATE_AIRBORNE: int = 3
const STATE_VAULTING: int = 4
const STATE_SLIDING: int = 5
const STATE_DODGING: int = 6
const STATE_STAGGERED: int = 7

var _mannequin_root: Node3D = null
var _anim_player: AnimationPlayer = null
var _current_clip: StringName = &""
var _current_state: int = STATE_IDLE


func _ready() -> void:
	_mount_mannequin()
	var p: Node = get_parent()
	if p != null:
		if p.has_signal("locomotion_state_changed"):
			p.connect("locomotion_state_changed", Callable(self, "_on_locomotion_state_changed"))
		if p.has_method("get_locomotion_state"):
			_current_state = int(p.call("get_locomotion_state"))
	_apply_state_animation(_current_state, true)
	call_deferred("_ensure_world_styler")


func _ensure_world_styler() -> void:
	var p: Node = get_parent()
	if p == null or not is_instance_valid(p):
		return
	var sub_vp: Node = p.get_parent()
	if sub_vp == null or sub_vp.get_node_or_null("GreyboxArena") == null:
		return
	var vp_container: Node = sub_vp.get_parent()
	var main_root: Node = vp_container.get_parent() if vp_container != null else null
	if main_root == null or main_root.get_node_or_null("ShowcaseStyler") != null:
		return
	var styler := ShowcaseWorldStyler.new()
	styler.name = "ShowcaseStyler"
	main_root.add_child(styler)


func _mount_mannequin() -> void:
	var body_mesh: MeshInstance3D = get_node_or_null("BodyMesh") as MeshInstance3D
	if body_mesh != null:
		body_mesh.visible = false
	var fwd_marker: MeshInstance3D = get_node_or_null("ForwardMarker") as MeshInstance3D
	if fwd_marker != null:
		fwd_marker.visible = false

	if not ResourceLoader.exists(MANNEQUIN_SCENE_PATH):
		return
	var packed: PackedScene = ResourceLoader.load(MANNEQUIN_SCENE_PATH) as PackedScene
	if packed == null:
		return
	var inst: Node = packed.instantiate()
	if not (inst is Node3D):
		if inst != null:
			inst.free()
		return

	_mannequin_root = inst as Node3D
	_mannequin_root.name = "MannequinRoot"
	# Quaternius GLTF mannequin faces +Z; PlayerController forward is -Z
	_mannequin_root.rotation = Vector3(0.0, PI, 0.0)
	_mannequin_root.position = Vector3.ZERO
	_disable_shadows_recursive(_mannequin_root)
	add_child(_mannequin_root)

	_anim_player = _mannequin_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _anim_player != null:
		_anim_player.playback_default_blend_time = 0.12


func _disable_shadows_recursive(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_disable_shadows_recursive(child)


func _process(_delta: float) -> void:
	if _anim_player == null:
		return
	if _current_state == STATE_IDLE or _current_state == STATE_MOVING:
		_apply_state_animation(_current_state, false)


func _on_locomotion_state_changed(_old_state: int, new_state: int) -> void:
	_current_state = new_state
	_apply_state_animation(new_state, true)


func _apply_state_animation(state: int, force_restart: bool) -> void:
	if _anim_player == null:
		return

	var target_clip: StringName = &"Idle"
	var blend_s: float = 0.12
	var speed: float = 1.0

	match state:
		STATE_IDLE:
			target_clip = &"Idle"
			blend_s = 0.15
		STATE_MOVING:
			var planar_speed: float = _get_parent_planar_speed()
			target_clip = &"Jog_Fwd" if planar_speed >= 3.2 else &"Walk"
			blend_s = 0.12
			speed = clampf(planar_speed / 4.2, 0.75, 1.35) if target_clip == &"Jog_Fwd" else clampf(planar_speed / 2.2, 0.65, 1.3)
		STATE_SPRINTING:
			target_clip = &"Sprint"
			blend_s = 0.10
			speed = 1.1
		STATE_AIRBORNE:
			target_clip = &"Jump"
			blend_s = 0.08
		STATE_VAULTING:
			target_clip = &"Jump_Start"
			blend_s = 0.06
			speed = 1.8
		STATE_SLIDING:
			target_clip = &"Crouch_Idle"
			blend_s = 0.08
		STATE_DODGING:
			target_clip = &"Roll"
			blend_s = 0.05
			speed = 1.9
		STATE_STAGGERED:
			target_clip = &"Hit_Chest"
			blend_s = 0.04
			speed = 1.2

	if not _anim_player.has_animation(String(target_clip)):
		return

	if _current_clip != target_clip or (force_restart and state in [STATE_VAULTING, STATE_DODGING, STATE_STAGGERED]):
		_current_clip = target_clip
		_anim_player.play(String(target_clip), blend_s, speed)
	elif _anim_player.current_animation == String(target_clip):
		_anim_player.speed_scale = speed


func _get_parent_planar_speed() -> float:
	var p: Node = get_parent()
	if p is CharacterBody3D:
		var vel: Vector3 = (p as CharacterBody3D).velocity
		return Vector2(vel.x, vel.z).length()
	return 4.5


func get_mannequin_root() -> Node3D:
	return _mannequin_root


func get_animation_player() -> AnimationPlayer:
	return _anim_player


func get_current_clip() -> StringName:
	return _current_clip
