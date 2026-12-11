class_name WorldBuilder
extends Node3D

const LAYOUT_PATH: String = "res://configuration/act1_world_layout.json"
const FLOOR_SIZE: Vector3 = Vector3(100.0, 1.0, 100.0)
const FLOOR_CENTER: Vector3 = Vector3(20.0, -0.5, -28.0)

const STRUCTURE_GREY_PALETTE: Dictionary = {
	"warm_plaster_brick": Color(0.56, 0.55, 0.53, 1.0),
	"timber_warm": Color(0.46, 0.45, 0.43, 1.0),
	"brick_weathered": Color(0.48, 0.49, 0.51, 1.0),
	"stone_aged": Color(0.52, 0.53, 0.55, 1.0),
	"plaster_warm_faded": Color(0.60, 0.60, 0.59, 1.0),
	"cordon_concrete": Color(0.40, 0.41, 0.43, 1.0),
}

const VEHICLE_DARK_PALETTE: Dictionary = {
	"vehicle_rusted_blue": Color(0.14, 0.17, 0.22, 1.0),
	"vehicle_matte_grey": Color(0.18, 0.19, 0.21, 1.0),
	"vehicle_ochre_faded": Color(0.22, 0.19, 0.14, 1.0),
	"vehicle_white_weathered": Color(0.26, 0.27, 0.29, 1.0),
	"vehicle_fixit_utility": Color(0.16, 0.21, 0.25, 1.0),
}

var _prop_factory: PropFactory = null
var _world_root: Node3D = null


func _ready() -> void:
	print("WorldBuilder started")
	build_world()
	_wire_lab_camera()


func build_world() -> void:
	free_world()

	var layout: Dictionary = _load_layout_json(LAYOUT_PATH)
	print("Layout loaded: ", layout)
	if layout.is_empty():
		push_error("WorldBuilder: Failed to load layout from %s" % LAYOUT_PATH)
		return

	_world_root = Node3D.new()
	_world_root.name = "GeneratedAct1World"
	add_child(_world_root)

	_prop_factory = PropFactory.new()
	_prop_factory.name = "PropFactory"
	_world_root.add_child(_prop_factory)

	_build_environment(_world_root)
	_build_floor(_world_root)
	_build_structures(_world_root, layout.get("structures", []))
	_build_props(_world_root, layout.get("props", []))
	var route_segments: int = _build_route_surfaces(_world_root, layout.get("route_polylines", []))
	_build_anchors(_world_root, layout.get("anchors", []))
	_build_triggers(_world_root, layout.get("triggers", []))
	print(
		"WorldBuilder generated: environment and lights; structures=%d props=%d route_segments=%d"
		% [layout.get("structures", []).size(), layout.get("props", []).size(), route_segments]
	)


func free_world() -> void:
	if _world_root != null and is_instance_valid(_world_root):
		if _world_root.get_parent() == self:
			remove_child(_world_root)
		_world_root.queue_free()
	_world_root = null
	_prop_factory = null


func _load_layout_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("WorldBuilder: Layout file not found: %s" % path)
		return {}

	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("WorldBuilder: Could not open layout file: %s" % path)
		return {}

	var raw_text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		push_error("WorldBuilder: Invalid JSON root in %s" % path)
		return {}

	return parsed as Dictionary


func _build_environment(parent: Node3D) -> void:
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.05, 0.07, 0.12, 1.0)
	sky_mat.sky_horizon_color = Color(0.28, 0.21, 0.18, 1.0)
	sky_mat.ground_bottom_color = Color(0.04, 0.04, 0.05, 1.0)
	sky_mat.ground_horizon_color = Color(0.16, 0.14, 0.14, 1.0)

	var sky: Sky = Sky.new()
	sky.sky_material = sky_mat

	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.30, 0.34, 1.0)
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.11, 0.12, 0.15, 1.0)
	env.fog_light_energy = 0.85
	env.fog_depth_begin = 14.0
	env.fog_depth_end = 72.0
	env.fog_sky_affect = 0.75
	env.volumetric_fog_enabled = false
	env.ssao_enabled = false
	env.ssr_enabled = false
	env.sdfgi_enabled = false
	env.glow_enabled = false

	var world_env: WorldEnvironment = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	parent.add_child(world_env)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "PreDawnDirectionalLight"
	sun.light_color = Color(1.0, 0.80, 0.60, 1.0)
	sun.light_energy = 0.85
	sun.shadow_enabled = false
	sun.rotation_degrees = Vector3(-24.0, -38.0, 0.0)
	parent.add_child(sun)


func _build_floor(parent: Node3D) -> void:
	var floor_body: StaticBody3D = _prop_factory.create_primitive_box(
		"GroundFloor",
		FLOOR_CENTER,
		FLOOR_SIZE,
		0.0,
		Color(0.28, 0.29, 0.31, 1.0)
	)
	parent.add_child(floor_body)


func _build_structures(parent: Node3D, raw_structures: Variant) -> void:
	if not (raw_structures is Array):
		return

	var container: Node3D = Node3D.new()
	container.name = "Structures"
	parent.add_child(container)

	var items: Array = raw_structures as Array
	for item_v: Variant in items:
		if not (item_v is Dictionary):
			continue
		var entry: Dictionary = item_v as Dictionary
		var id: String = str(entry.get("id", "Structure"))
		var pos: Vector3 = _parse_vec3(entry.get("pos", [0.0, 0.0, 0.0]))
		var size: Vector3 = _parse_vec3(entry.get("size", [1.0, 1.0, 1.0]))
		var yaw_deg: float = float(entry.get("yaw_deg", 0.0))
		var slot: String = str(entry.get("material_slot", ""))
		var color: Color = STRUCTURE_GREY_PALETTE.get(slot, Color(0.50, 0.51, 0.53, 1.0)) as Color

		var box: StaticBody3D = _prop_factory.create_primitive_box(id, pos, size, yaw_deg, color)
		container.add_child(box)


func _build_props(parent: Node3D, raw_props: Variant) -> void:
	if not (raw_props is Array):
		return

	var container: Node3D = Node3D.new()
	container.name = "Props"
	parent.add_child(container)

	var items: Array = raw_props as Array
	for item_v: Variant in items:
		if not (item_v is Dictionary):
			continue
		var entry: Dictionary = item_v as Dictionary
		var id: String = str(entry.get("id", "Prop"))
		var pos: Vector3 = _parse_vec3(entry.get("pos", [0.0, 0.0, 0.0]))
		var size: Vector3 = _parse_vec3(entry.get("size", [1.0, 1.0, 1.0]))
		var yaw_deg: float = float(entry.get("yaw_deg", 0.0))
		var slot: String = str(entry.get("material_slot", ""))
		var color: Color = VEHICLE_DARK_PALETTE.get(slot, Color(0.16, 0.17, 0.19, 1.0)) as Color

		var box: StaticBody3D = _prop_factory.create_primitive_box(id, pos, size, yaw_deg, color)
		container.add_child(box)


func _build_route_surfaces(parent: Node3D, raw_routes: Variant) -> int:
	if not (raw_routes is Array):
		return 0

	var container: Node3D = Node3D.new()
	container.name = "RouteSurfaces"
	parent.add_child(container)

	var route_materials: Dictionary = {}
	var route_transforms: Dictionary = {}
	for route_v: Variant in raw_routes as Array:
		if not (route_v is Dictionary):
			continue
		var route: Dictionary = route_v as Dictionary
		var points_v: Variant = route.get("points", [])
		if not (points_v is Array) or (points_v as Array).size() < 2:
			continue

		var points: Array = points_v as Array
		var is_closed: bool = bool(route.get("closed", false))
		var segment_total: int = points.size() if is_closed else points.size() - 1
		var route_kind: String = str(route.get("kind", "footpath"))
		var route_width: float = maxf(float(route.get("min_clear_width_m", 1.5)), 0.5)
		if not route_materials.has(route_kind):
			var material: StandardMaterial3D = StandardMaterial3D.new()
			material.albedo_color = (
				Color(0.22, 0.23, 0.24, 1.0)
				if route_kind == "carriageway"
				else Color(0.40, 0.39, 0.37, 1.0)
			)
			material.roughness = 0.95
			route_materials[route_kind] = material
			route_transforms[route_kind] = []

		for i: int in range(segment_total):
			var start: Vector3 = _parse_vec3(points[i])
			var end: Vector3 = _parse_vec3(points[(i + 1) % points.size()])
			var direction: Vector3 = end - start
			var length: float = Vector2(direction.x, direction.z).length()
			if length <= 0.001:
				continue

			var yaw: float = atan2(direction.x, direction.z)
			var basis: Basis = Basis(Vector3.UP, yaw).scaled(Vector3(route_width, 1.0, length))
			var midpoint: Vector3 = Vector3((start.x + end.x) * 0.5, 0.025, (start.z + end.z) * 0.5)
			var transforms: Array = route_transforms[route_kind] as Array
			transforms.append(Transform3D(basis, midpoint))

	var segment_count: int = 0
	for route_kind: String in route_transforms:
		var transforms: Array = route_transforms[route_kind] as Array
		if transforms.is_empty():
			continue
		var plane: PlaneMesh = PlaneMesh.new()
		plane.size = Vector2.ONE
		var multimesh: MultiMesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = plane
		multimesh.instance_count = transforms.size()
		for i: int in range(transforms.size()):
			multimesh.set_instance_transform(i, transforms[i] as Transform3D)

		var surface: MultiMeshInstance3D = MultiMeshInstance3D.new()
		surface.name = "RouteSurfaces_%s" % route_kind
		surface.multimesh = multimesh
		surface.material_override = route_materials[route_kind] as StandardMaterial3D
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		container.add_child(surface)
		segment_count += transforms.size()

	return segment_count


func _build_anchors(parent: Node3D, raw_anchors: Variant) -> void:
	if not (raw_anchors is Array):
		return

	var container: Node3D = Node3D.new()
	container.name = "Anchors"
	parent.add_child(container)

	var items: Array = raw_anchors as Array
	for item_v: Variant in items:
		if not (item_v is Dictionary):
			continue
		var entry: Dictionary = item_v as Dictionary
		var marker: Marker3D = Marker3D.new()
		marker.name = str(entry.get("id", "Anchor"))
		marker.position = _parse_vec3(entry.get("pos", [0.0, 0.0, 0.0]))
		marker.rotation_degrees = Vector3(0.0, float(entry.get("yaw_deg", 0.0)), 0.0)
		container.add_child(marker)


func _build_triggers(parent: Node3D, raw_triggers: Variant) -> void:
	if not (raw_triggers is Array):
		return

	var container: Node3D = Node3D.new()
	container.name = "Triggers"
	parent.add_child(container)

	var items: Array = raw_triggers as Array
	for item_v: Variant in items:
		if not (item_v is Dictionary):
			continue
		var entry: Dictionary = item_v as Dictionary
		var trigger_id: String = str(entry.get("id", "Trigger"))
		var pos: Vector3 = _parse_vec3(entry.get("pos", [0.0, 0.0, 0.0]))
		var size: Vector3 = _parse_vec3(entry.get("size", [2.0, 2.0, 2.0]))

		var area: Area3D = Area3D.new()
		area.name = trigger_id
		area.position = pos
		area.monitoring = true
		area.monitorable = false
		area.collision_layer = 0
		area.collision_mask = 1

		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = Vector3(maxf(size.x, 0.5), maxf(size.y, 0.5), maxf(size.z, 0.5))

		var collider: CollisionShape3D = CollisionShape3D.new()
		collider.name = "Collider"
		collider.shape = shape
		area.add_child(collider)

		area.body_entered.connect(_on_trigger_body_entered.bind(trigger_id))
		container.add_child(area)


func _on_trigger_body_entered(body: Node3D, trigger_id: String) -> void:
	if not (body is CharacterBody3D):
		return
	print("Trigger fired: %s" % trigger_id)


func _wire_lab_camera() -> void:
	var scene_root: Node = get_parent()
	if scene_root == null:
		return
	var player: Node3D = scene_root.get_node_or_null("Player") as Node3D
	var camera_rig: Node3D = scene_root.get_node_or_null("CameraRig") as Node3D
	if player != null and camera_rig != null and camera_rig.has_method("set_target"):
		camera_rig.call("set_target", player)


func _parse_vec3(raw: Variant) -> Vector3:
	if raw is Array:
		var arr: Array = raw as Array
		if arr.size() >= 3:
			return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
	return Vector3.ZERO
