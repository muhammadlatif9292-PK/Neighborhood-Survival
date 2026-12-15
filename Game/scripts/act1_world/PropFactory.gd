class_name PropFactory
extends Node3D

var _material_cache: Dictionary = {}


func create_primitive_box(
	id: String,
	pos: Vector3,
	size: Vector3,
	yaw_deg: float,
	material_color: Color
) -> StaticBody3D:
	var safe_size: Vector3 = Vector3(
		maxf(size.x, 0.5),
		maxf(size.y, 0.5),
		maxf(size.z, 0.5)
	)

	var body: StaticBody3D = StaticBody3D.new()
	body.name = id
	body.position = pos
	body.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	body.collision_layer = 1
	body.collision_mask = 0

	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = safe_size

	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	mesh_instance.name = "Mesh"
	mesh_instance.mesh = box_mesh
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_instance.material_override = _get_or_create_material(material_color)
	body.add_child(mesh_instance)

	var box_shape: BoxShape3D = BoxShape3D.new()
	box_shape.size = safe_size

	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.name = "Collider"
	collider.shape = box_shape
	body.add_child(collider)

	return body


func _get_or_create_material(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html(true)
	if _material_cache.has(key):
		return _material_cache[key] as StandardMaterial3D

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.88
	mat.metallic = 0.0
	_material_cache[key] = mat
	return mat
