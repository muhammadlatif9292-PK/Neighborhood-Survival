class_name PrologueBuilder
extends Node3D

## Procedurally builds Hamad's intact Fajr bedroom and transitions
## to the foggy ruined dream-world street when the front door trigger is entered.

const BEDROOM_SIZE := Vector3(5.0, 0.2, 5.0)
const STREET_SIZE := Vector3(10.0, 0.2, 20.0)
const RUBBLE_COUNT: int = 18

var _world_environment: WorldEnvironment = null
var _environment: Environment = null
var _sky_material: ProceduralSkyMaterial = null
var _sun_light: DirectionalLight3D = null
var _bedroom_root: Node3D = null
var _outside_root: Node3D = null
var _door_trigger: Area3D = null
var _has_transitioned: bool = false


func _ready() -> void:
	_setup_warm_dawn_environment()
	_build_bedroom()


func _setup_warm_dawn_environment() -> void:
	_sky_material = ProceduralSkyMaterial.new()
	_sky_material.sky_top_color = Color(0.06, 0.08, 0.14)
	_sky_material.sky_horizon_color = Color(0.42, 0.26, 0.18)
	_sky_material.ground_bottom_color = Color(0.05, 0.04, 0.04)
	_sky_material.ground_horizon_color = Color(0.24, 0.15, 0.11)

	var sky := Sky.new()
	sky.sky_material = _sky_material

	_environment = Environment.new()
	_environment.background_mode = Environment.BG_SKY
	_environment.sky = sky
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_environment.ambient_light_color = Color(0.85, 0.62, 0.42)
	_environment.ambient_light_energy = 0.45
	_environment.fog_enabled = false

	_world_environment = WorldEnvironment.new()
	_world_environment.name = "WorldEnvironment"
	_world_environment.environment = _environment
	add_child(_world_environment)

	_sun_light = DirectionalLight3D.new()
	_sun_light.name = "DawnLight"
	_sun_light.light_color = Color(1.0, 0.78, 0.56)
	_sun_light.light_energy = 1.1
	_sun_light.shadow_enabled = true
	_sun_light.rotation_degrees = Vector3(-28.0, -35.0, 0.0)
	add_child(_sun_light)


func _build_bedroom() -> void:
	_bedroom_root = Node3D.new()
	_bedroom_root.name = "BedroomRoot"
	add_child(_bedroom_root)

	# Warm interior bedside lamp glow
	var room_lamp := OmniLight3D.new()
	room_lamp.name = "BedroomWarmLamp"
	room_lamp.light_color = Color(1.0, 0.76, 0.48)
	room_lamp.light_energy = 1.4
	room_lamp.omni_range = 7.0
	room_lamp.position = Vector3(-1.4, 2.2, 1.4)
	_bedroom_root.add_child(room_lamp)

	# Materials created purely in code
	var floor_mat := _create_material(Color(0.36, 0.25, 0.17), 0.78)
	var wall_mat := _create_material(Color(0.76, 0.72, 0.65), 0.9)
	var wood_dark_mat := _create_material(Color(0.29, 0.18, 0.11), 0.72)
	var wood_desk_mat := _create_material(Color(0.45, 0.30, 0.18), 0.68)
	var toy_wood_mat := _create_material(Color(0.72, 0.55, 0.34), 0.65)
	var mattress_mat := _create_material(Color(0.84, 0.82, 0.78), 0.92)
	var blanket_mat := _create_material(Color(0.18, 0.28, 0.38), 0.9)
	var door_mat := _create_material(Color(0.34, 0.21, 0.12), 0.62)
	var brass_mat := _create_material(Color(0.82, 0.66, 0.24), 0.3, 0.75)

	# 1. 5x5 meter bedroom floor (BoxMesh + StaticBody3D)
	_create_static_box(
		_bedroom_root,
		"BedroomFloor",
		BEDROOM_SIZE,
		Vector3(0.0, -BEDROOM_SIZE.y * 0.5, 0.0),
		floor_mat
	)

	# Far wall framing the front door (at z = -2.5)
	_create_static_box(
		_bedroom_root,
		"FarWallLeft",
		Vector3(1.9, 2.8, 0.16),
		Vector3(-1.55, 1.4, -2.5),
		wall_mat
	)
	_create_static_box(
		_bedroom_root,
		"FarWallRight",
		Vector3(1.9, 2.8, 0.16),
		Vector3(1.55, 1.4, -2.5),
		wall_mat
	)
	_create_static_box(
		_bedroom_root,
		"FarWallHeader",
		Vector3(1.2, 0.6, 0.16),
		Vector3(0.0, 2.5, -2.5),
		wall_mat
	)

	# 2. Bed in the back-left corner (BoxMesh frame, mattress, blanket, pillow)
	var bed_group := Node3D.new()
	bed_group.name = "BedroomBed"
	bed_group.position = Vector3(-1.65, 0.0, 1.35)
	_bedroom_root.add_child(bed_group)

	_create_static_box(bed_group, "BedFrame", Vector3(1.25, 0.32, 2.05), Vector3(0.0, 0.16, 0.0), wood_dark_mat)
	_create_mesh_box(bed_group, "BedMattress", Vector3(1.16, 0.20, 1.94), Vector3(0.0, 0.42, 0.0), mattress_mat)
	_create_mesh_box(bed_group, "BedBlanket", Vector3(1.18, 0.08, 1.32), Vector3(0.0, 0.51, -0.28), blanket_mat)
	_create_mesh_box(bed_group, "BedPillow", Vector3(0.74, 0.14, 0.42), Vector3(0.0, 0.56, 0.66), mattress_mat)
	_create_mesh_box(bed_group, "BedHeadboard", Vector3(1.25, 0.92, 0.10), Vector3(0.0, 0.46, 1.0), wood_dark_mat)

	# 3. Wooden desk with wooden toy sword (small CylinderMesh) on top
	var desk_group := Node3D.new()
	desk_group.name = "WoodenDesk"
	desk_group.position = Vector3(1.65, 0.0, 0.4)
	_bedroom_root.add_child(desk_group)

	_create_static_box(desk_group, "DeskTop", Vector3(1.2, 0.08, 0.72), Vector3(0.0, 0.76, 0.0), wood_desk_mat)
	_create_mesh_box(desk_group, "DeskLegFL", Vector3(0.07, 0.72, 0.07), Vector3(-0.52, 0.36, -0.28), wood_dark_mat)
	_create_mesh_box(desk_group, "DeskLegFR", Vector3(0.07, 0.72, 0.07), Vector3(0.52, 0.36, -0.28), wood_dark_mat)
	_create_mesh_box(desk_group, "DeskLegBL", Vector3(0.07, 0.72, 0.07), Vector3(-0.52, 0.36, 0.28), wood_dark_mat)
	_create_mesh_box(desk_group, "DeskLegBR", Vector3(0.07, 0.72, 0.07), Vector3(0.52, 0.36, 0.28), wood_dark_mat)

	# Wooden toy sword resting flat on the desk (small CylinderMesh blade + crossguard)
	var toy_sword := Node3D.new()
	toy_sword.name = "WoodenToySword"
	toy_sword.position = Vector3(-0.08, 0.825, -0.05)
	toy_sword.rotation_degrees = Vector3(0.0, 22.0, 90.0)
	desk_group.add_child(toy_sword)

	var blade_mesh := CylinderMesh.new()
	blade_mesh.top_radius = 0.014
	blade_mesh.bottom_radius = 0.024
	blade_mesh.height = 0.56
	var blade_instance := MeshInstance3D.new()
	blade_instance.name = "ToySwordBlade"
	blade_instance.mesh = blade_mesh
	blade_instance.material_override = toy_wood_mat
	toy_sword.add_child(blade_instance)

	var guard_mesh := CylinderMesh.new()
	guard_mesh.top_radius = 0.016
	guard_mesh.bottom_radius = 0.016
	guard_mesh.height = 0.16
	var guard_instance := MeshInstance3D.new()
	guard_instance.name = "ToySwordGuard"
	guard_instance.mesh = guard_mesh
	guard_instance.material_override = wood_dark_mat
	guard_instance.position = Vector3(0.0, -0.18, 0.0)
	guard_instance.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	toy_sword.add_child(guard_instance)

	# 4. Front door on the far wall (BoxMesh)
	var door_group := Node3D.new()
	door_group.name = "FrontDoor"
	door_group.position = Vector3(0.0, 0.0, -2.46)
	_bedroom_root.add_child(door_group)

	_create_static_box(door_group, "DoorPanel", Vector3(1.12, 2.16, 0.08), Vector3(0.0, 1.08, 0.0), door_mat)
	_create_mesh_box(door_group, "DoorHandle", Vector3(0.14, 0.04, 0.08), Vector3(0.40, 1.02, 0.07), brass_mat)

	# 5. Trigger zone in front of the front door
	_door_trigger = Area3D.new()
	_door_trigger.name = "FrontDoorTrigger"
	_door_trigger.position = Vector3(0.0, 1.0, -1.85)
	_door_trigger.monitoring = true
	_door_trigger.monitorable = false

	var trigger_shape := CollisionShape3D.new()
	trigger_shape.name = "TriggerShape"
	var trigger_box := BoxShape3D.new()
	trigger_box.size = Vector3(1.4, 2.0, 1.0)
	trigger_shape.shape = trigger_box
	_door_trigger.add_child(trigger_shape)

	_door_trigger.body_entered.connect(_on_door_trigger_body_entered)
	_bedroom_root.add_child(_door_trigger)


func _on_door_trigger_body_entered(body: Node3D) -> void:
	if _has_transitioned:
		return
	if body is CharacterBody3D or body.is_in_group("player"):
		_has_transitioned = true
		print("Door Opened: Transitioning to Dream World...")
		call_deferred("_transition_to_outside")


func _transition_to_outside() -> void:
	_has_transitioned = true

	# 1. Delete the bedroom nodes
	if is_instance_valid(_bedroom_root):
		_bedroom_root.queue_free()
		_bedroom_root = null
		_door_trigger = null

	# 2. Change lighting to dark grey fog
	if is_instance_valid(_sky_material):
		_sky_material.sky_top_color = Color(0.10, 0.11, 0.13)
		_sky_material.sky_horizon_color = Color(0.20, 0.21, 0.23)
		_sky_material.ground_bottom_color = Color(0.07, 0.07, 0.08)
		_sky_material.ground_horizon_color = Color(0.16, 0.17, 0.19)

	if is_instance_valid(_environment):
		_environment.ambient_light_color = Color(0.32, 0.34, 0.37)
		_environment.ambient_light_energy = 0.55
		_environment.fog_enabled = true
		_environment.fog_light_color = Color(0.18, 0.19, 0.21)
		_environment.fog_density = 0.055
		_environment.fog_sky_affect = 0.9

	if is_instance_valid(_sun_light):
		_sun_light.light_color = Color(0.68, 0.72, 0.78)
		_sun_light.light_energy = 0.55
		_sun_light.rotation_degrees = Vector3(-52.0, 20.0, 0.0)

	# 3. Generate the ruined street (20x10m dark grey floor + random rubble boxes)
	if is_instance_valid(_outside_root):
		_outside_root.queue_free()

	_outside_root = Node3D.new()
	_outside_root.name = "DreamWorldStreetRoot"
	add_child(_outside_root)

	var street_mat := _create_material(Color(0.15, 0.16, 0.18), 0.94)
	var rubble_dark_mat := _create_material(Color(0.23, 0.24, 0.26), 0.92)
	var rubble_brick_mat := _create_material(Color(0.34, 0.21, 0.18), 0.9)

	_create_static_box(
		_outside_root,
		"RuinedStreetFloor",
		STREET_SIZE,
		Vector3(0.0, -STREET_SIZE.y * 0.5, -10.0),
		street_mat
	)

	var rng := RandomNumberGenerator.new()
	rng.randomize()

	for i: int in range(RUBBLE_COUNT):
		var size := Vector3(
			rng.randf_range(0.45, 1.35),
			rng.randf_range(0.30, 1.05),
			rng.randf_range(0.45, 1.45)
		)

		# Keep the start spawn pocket clear while scattering rubble along the 20m street
		var pos_z: float = rng.randf_range(-19.0, -3.0)
		var side: float = -1.0 if (i % 2 == 0) else 1.0
		var pos_x: float = side * rng.randf_range(1.6, 4.1)
		var mat: StandardMaterial3D = rubble_brick_mat if (i % 3 == 0) else rubble_dark_mat

		var rubble_body := _create_static_box(
			_outside_root,
			"RubbleBox_%02d" % i,
			size,
			Vector3(pos_x, size.y * 0.5, pos_z),
			mat
		)
		rubble_body.rotation_degrees = Vector3(
			rng.randf_range(-8.0, 8.0),
			rng.randf_range(0.0, 360.0),
			rng.randf_range(-8.0, 8.0)
		)

	# 4. Spawn placeholder Player Capsule (CharacterBody3D) at the start of the street
	_spawn_street_player(_outside_root)

	# 5. Confirm transition in console
	print("Dream World Loaded: Find the infected.")


func _spawn_street_player(parent: Node3D) -> CharacterBody3D:
	var player := CharacterBody3D.new()
	player.name = "PlayerCapsule"
	player.add_to_group("player")
	player.position = Vector3(0.0, 0.95, -1.2)

	var capsule_mesh := CapsuleMesh.new()
	capsule_mesh.radius = 0.35
	capsule_mesh.height = 1.70

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "CapsuleVisual"
	mesh_instance.mesh = capsule_mesh
	mesh_instance.material_override = _create_material(Color(0.24, 0.44, 0.56), 0.65)
	player.add_child(mesh_instance)

	var collision_shape := CollisionShape3D.new()
	collision_shape.name = "CapsuleCollision"
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.35
	capsule_shape.height = 1.70
	collision_shape.shape = capsule_shape
	player.add_child(collision_shape)

	# Attach an active third-person overview camera so the spawned player is immediately visible
	var camera := Camera3D.new()
	camera.name = "PlaceholderCamera"
	camera.position = Vector3(0.0, 2.2, 3.6)
	camera.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
	camera.current = true
	player.add_child(camera)

	parent.add_child(player)
	return player


func _create_material(
	albedo: Color,
	roughness_value: float = 0.8,
	metallic_value: float = 0.0
) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.roughness = roughness_value
	mat.metallic = metallic_value
	return mat


func _create_mesh_box(
	parent: Node3D,
	node_name: String,
	box_size: Vector3,
	pos: Vector3,
	mat: StandardMaterial3D
) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = box_size

	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = mat
	instance.position = pos
	parent.add_child(instance)
	return instance


func _create_static_box(
	parent: Node3D,
	node_name: String,
	box_size: Vector3,
	pos: Vector3,
	mat: StandardMaterial3D
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos

	var mesh := BoxMesh.new()
	mesh.size = box_size
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Mesh"
	mesh_instance.mesh = mesh
	mesh_instance.material_override = mat
	body.add_child(mesh_instance)

	var shape := BoxShape3D.new()
	shape.size = box_size
	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	collision.shape = shape
	body.add_child(collision)

	parent.add_child(body)
	return body
