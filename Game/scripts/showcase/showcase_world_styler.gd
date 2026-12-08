class_name ShowcaseWorldStyler
extends Node

const BARRIER_01_PATH: String = "res://assets/showcase/props/concrete_road_barrier/concrete_road_barrier_1k.gltf"
const BARRIER_02_PATH: String = "res://assets/showcase/props/concrete_road_barrier_02/concrete_road_barrier_02_1k.gltf"
const BARREL_01_PATH: String = "res://assets/showcase/props/barrel_01/Barrel_01_1k.gltf"
const ASPHALT_ALBEDO_PATH: String = "res://assets/showcase/textures/asphalt_02_albedo.png"
const ASPHALT_NORMAL_PATH: String = "res://assets/showcase/textures/asphalt_02_normal.png"
const ASPHALT_ROUGH_PATH: String = "res://assets/showcase/textures/asphalt_02_roughness.png"

const BARRIER_01_SIZE: Vector3 = Vector3(1.545357, 0.831049, 0.638741)
const BARRIER_02_SIZE: Vector3 = Vector3(1.565409, 1.111953, 0.442142)
const BARREL_01_SIZE: Vector3 = Vector3(0.563035, 0.880000, 0.563035)

const DRESSED_META: StringName = &"showcase_dressed"

var _barrier_01_scene: PackedScene = null
var _barrier_02_scene: PackedScene = null
var _barrel_01_scene: PackedScene = null
var _road_mat: StandardMaterial3D = null
var _dressed_prop_count: int = 0
var _dressed_floor_count: int = 0


func _ready() -> void:
	_load_cached_assets()
	call_deferred("_bind_world_hooks")


func _exit_tree() -> void:
	_road_mat = null
	_barrier_01_scene = null
	_barrier_02_scene = null
	_barrel_01_scene = null


func _load_cached_assets() -> void:
	if ResourceLoader.exists(BARRIER_01_PATH):
		_barrier_01_scene = ResourceLoader.load(BARRIER_01_PATH) as PackedScene
	if ResourceLoader.exists(BARRIER_02_PATH):
		_barrier_02_scene = ResourceLoader.load(BARRIER_02_PATH) as PackedScene
	if ResourceLoader.exists(BARREL_01_PATH):
		_barrel_01_scene = ResourceLoader.load(BARREL_01_PATH) as PackedScene

	var mat := StandardMaterial3D.new()
	mat.roughness = 0.92
	if ResourceLoader.exists(ASPHALT_ALBEDO_PATH):
		mat.albedo_texture = ResourceLoader.load(ASPHALT_ALBEDO_PATH) as Texture2D
	if ResourceLoader.exists(ASPHALT_NORMAL_PATH):
		mat.normal_enabled = true
		mat.normal_texture = ResourceLoader.load(ASPHALT_NORMAL_PATH) as Texture2D
	if ResourceLoader.exists(ASPHALT_ROUGH_PATH):
		mat.roughness_texture = ResourceLoader.load(ASPHALT_ROUGH_PATH) as Texture2D
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.25, 0.25, 0.25)
	_road_mat = mat


func _bind_world_hooks() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var sub_vp: Node = parent_node.get_node_or_null("SubViewportContainer/SubViewport")
	var scan_root: Node = sub_vp if sub_vp != null else parent_node
	_hook_recursive(scan_root)
	dress_subtree(scan_root)


func _hook_recursive(node: Node) -> void:
	if not node.child_entered_tree.is_connected(_on_tree_child_added):
		node.child_entered_tree.connect(_on_tree_child_added)
	for child in node.get_children():
		if _should_watch_container(child):
			_hook_recursive(child)


func _should_watch_container(node: Node) -> bool:
	var n: String = node.name
	return (
		n == "GreyboxArena"
		or n == "ChunkManager"
		or n.begins_with("Chunk")
		or n == "FightTestArena"
		or n == "Hazards"
		or n == "Geometry"
	)


func _on_tree_child_added(child: Node) -> void:
	if _should_watch_container(child):
		_hook_recursive(child)
	call_deferred("dress_subtree", child)


func dress_subtree(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return

	if node is MeshInstance3D and (node.name == "GroundMesh" or node.name == "FloorMesh"):
		_dress_floor_mesh(node as MeshInstance3D)
	elif node is StaticBody3D:
		_try_dress_static_prop(node as StaticBody3D)

	for child in node.get_children():
		dress_subtree(child)


func _dress_floor_mesh(mi: MeshInstance3D) -> void:
	if _road_mat == null or mi.has_meta(DRESSED_META):
		return
	mi.set_meta(DRESSED_META, true)
	mi.material_override = _road_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dressed_floor_count += 1


func _try_dress_static_prop(body: StaticBody3D) -> void:
	if body.has_meta(DRESSED_META):
		return

	var prop_vis: Node3D = body.get_node_or_null("PropVisual") as Node3D
	if prop_vis == null:
		return

	var grey_mesh: MeshInstance3D = prop_vis.get_node_or_null("MeshInstance3D") as MeshInstance3D
	if grey_mesh == null:
		return

	var col: CollisionShape3D = body.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col == null or not (col.shape is BoxShape3D):
		return

	var box_size: Vector3 = (col.shape as BoxShape3D).size
	var bname: String = body.name

	if bname == "Floor":
		_dress_floor_mesh(grey_mesh)
		body.set_meta(DRESSED_META, true)
		return

	if bname.begins_with("DodgePillar"):
		_mount_barrel_stack(prop_vis, grey_mesh, box_size)
		body.set_meta(DRESSED_META, true)
		_dressed_prop_count += 1
		return

	if bname == "LowVaultBox" or bname.begins_with("Hazard_h") or bname.begins_with("CoverBox_"):
		_mount_concrete_barrier(prop_vis, grey_mesh, box_size)
		body.set_meta(DRESSED_META, true)
		_dressed_prop_count += 1


func _mount_concrete_barrier(prop_vis: Node3D, grey_mesh: MeshInstance3D, box_size: Vector3) -> void:
	var use_tall: bool = box_size.y >= 1.15
	var packed: PackedScene = _barrier_02_scene if (use_tall and _barrier_02_scene != null) else _barrier_01_scene
	var ref_size: Vector3 = BARRIER_02_SIZE if (use_tall and _barrier_02_scene != null) else BARRIER_01_SIZE
	if packed == null:
		return

	grey_mesh.visible = false

	var count: int = 2 if box_size.x >= 2.8 else 1
	var slot_w: float = box_size.x / float(count)
	var base_y: float = -box_size.y * 0.5

	for i in range(count):
		var inst: Node3D = packed.instantiate() as Node3D
		if inst == null:
			continue
		inst.name = "ShowcaseBarrier_%d" % i
		inst.scale = Vector3(
			slot_w / ref_size.x,
			box_size.y / ref_size.y,
			box_size.z / ref_size.z
		)
		var offset_x: float = 0.0 if count == 1 else (-slot_w * 0.5 + float(i) * slot_w)
		inst.position = Vector3(offset_x, base_y, 0.0)
		_disable_shadows_recursive(inst)
		prop_vis.add_child(inst)


func _mount_barrel_stack(prop_vis: Node3D, grey_mesh: MeshInstance3D, box_size: Vector3) -> void:
	if _barrel_01_scene == null:
		return

	grey_mesh.visible = false
	var tiers: int = maxi(1, int(round(box_size.y / BARREL_01_SIZE.y)))
	var tier_h: float = box_size.y / float(tiers)
	var base_y: float = -box_size.y * 0.5

	for i in range(tiers):
		var inst: Node3D = _barrel_01_scene.instantiate() as Node3D
		if inst == null:
			continue
		inst.name = "ShowcaseBarrel_%d" % i
		inst.scale = Vector3(
			box_size.x / BARREL_01_SIZE.x,
			tier_h / BARREL_01_SIZE.y,
			box_size.z / BARREL_01_SIZE.z
		)
		inst.position = Vector3(0.0, base_y + float(i) * tier_h, 0.0)
		_disable_shadows_recursive(inst)
		prop_vis.add_child(inst)


func _disable_shadows_recursive(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_disable_shadows_recursive(child)


func get_stats() -> Dictionary:
	return {
		"dressed_props": _dressed_prop_count,
		"dressed_floors": _dressed_floor_count,
	}
