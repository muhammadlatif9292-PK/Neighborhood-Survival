class_name PrologueBuilder
extends Node3D

## Act 1 world builder used only by act1_world_lab.tscn.
##
## Lifecycle: Godot readies children before parents, and this node's parent
## (GreyboxArena) is still iterating its children when _ready() runs, so add_child()
## on the parent fails there and the real Player/CameraRig/Main wiring have not run
## yet. _ready() therefore only resolves references and parks the player; the world is
## built on a deferred call once the whole scene is initialised. The existing Player,
## CameraRig, TouchInput and GameplayRouter are reused untouched.
##
## Coordinates: +X east, -Z north. The bedroom is at the origin and the story
## runs north: house -> court -> concealed connector bend -> main avenue.

signal world_built
signal stage_changed(stage_id: StringName)
signal infected_revealed(infected: Node3D)
signal first_contact(infected: Node3D)

const CHARACTER_VISUAL_SCRIPT := preload("res://scripts/act1_character_visual.gd")
const INFECTED_SCRIPT := preload("res://scripts/act1_infected_adult.gd")
const HUD_SCRIPT := preload("res://scripts/act1_hud.gd")
const MOUSE_LOOK_SCRIPT := preload("res://scripts/act1_mouse_look.gd")
const SURVIVAL_CONTROLLER_SCRIPT := preload("res://scripts/act1_survival_controller.gd")
const SURVIVAL_HUD_SCRIPT := preload("res://scripts/act1_survival_hud.gd")
const CHUNK_VALIDATOR_SCRIPT := preload("res://scripts/chunks/chunk_pair_validator.gd")
const CHUNK_DIRECTOR_SCRIPT := preload("res://scripts/chunks/run_director.gd")
const CHUNK_MANAGER_SCRIPT := preload("res://scripts/chunks/chunk_manager.gd")

const CHUNK_LIBRARY_PATH := "res://chunks/chunk_library.tres"
const CHUNK_PAIRS_PATH := "res://configuration/chunk_pairs.json"
const AVENUE_BREACH_X_MIN := 16.0
const AVENUE_BREACH_X_MAX := 32.0

const PLAYER_START := Vector3(0.40, 0.05, 1.20)

# Road cross-section contract: 6 m clear carriageway + 1.5 m footpath each side.
const ROAD_CARRIAGE_WIDTH := 6.0
const ROAD_FOOTPATH_WIDTH := 1.5
const ROAD_HALF_WIDTH := 4.5
const FLANK_CENTER_OFFSET := 5.2
const FLANK_THICKNESS := 0.6
const FLANK_HEIGHT := 7.5
const WALL_T := 0.30

# Court: an oval whose southern tip meets the house front.
const COURT_CENTER := Vector2(0.0, -29.5)
const COURT_RX := 16.5
const COURT_RZ := 16.5
const COURT_MOUTH_ANGLE_DEG := 35.0

# Connector centreline (x, z). Two bends hide the avenue from the court.
const CONNECTOR_PATH: Array[Vector2] = [
	Vector2(13.5, -39.0),
	Vector2(26.0, -39.0),
	Vector2(26.0, -55.0),
	Vector2(9.0, -55.0),
	Vector2(9.0, -74.0),
]
const REVEAL_GATE_CENTER := Vector3(26.0, 1.1, -49.0)
const REVEAL_GATE_SIZE := Vector3(10.0, 2.2, 1.2)
const INFECTED_SPAWN := Vector3(10.0, 0.06, -87.0)
const AVENUE_ENTRY_POINT := Vector3(9.0, 0.06, -80.0)

# Avenue cross-section along Z: footpath, bay, carriageway, bay, footpath.
const AVENUE_Z_SOUTH := -74.0
const AVENUE_Z_NORTH := -88.0
const AVENUE_HALF_X := 34.0

var _arena: Node3D = null
var _subviewport: SubViewport = null
var _player: Player = null
var _camera_rig: CameraRig = null
var _hud: Control = null
var _infected: CharacterBody3D = null
var _survival_controller: Node = null
var _survival_hud: CanvasLayer = null
var _chunk_manager: Node = null
var _run_director: RefCounted = null
var _escape_barricade: StaticBody3D = null

var _world_built: bool = false
var _fan_pivot: Node3D = null
var _curtain_pivots: Array[Node3D] = []
var _tree_canopies: Array[Node3D] = []
var _front_door: Node3D = null
var _bedroom_door: Node3D = null
var _bedroom_lamp: OmniLight3D = null
var _living_lamp: OmniLight3D = null
var _street_lamp: OmniLight3D = null
var _clock_s: float = 0.0
var _prev_player_z: float = 0.0
var _reveal_armed: bool = false
var _reveal_fired: bool = false
var _contact_fired: bool = false
var _opened_doors: Dictionary = {}
var _stage: StringName = &"bedroom"
var _reveal_area: Area3D = null

var _m: Dictionary = {}
var _ring_mouth_ends: Array[Vector2] = []


func _ready() -> void:
	_arena = get_parent() as Node3D
	if _arena == null:
		push_error("Act 1 world builder must be a child of GreyboxArena.")
		return
	_subviewport = _arena.get_parent() as SubViewport
	if _subviewport == null:
		push_error("Act 1 world builder could not find Main's SubViewport.")
		return
	_player = _subviewport.get_node_or_null("Player") as Player
	_camera_rig = _subviewport.get_node_or_null("CameraRig") as CameraRig
	if _player == null or _camera_rig == null:
		push_error("Act 1 lab requires the existing Player and CameraRig nodes.")
		return
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_build_world.call_deferred()


func is_world_built() -> bool:
	return _world_built


func get_stage() -> StringName:
	return _stage


func get_infected() -> CharacterBody3D:
	if _infected != null and is_instance_valid(_infected):
		return _infected
	return null


func get_survival_controller() -> Node:
	return _survival_controller


func get_survival_hud() -> CanvasLayer:
	return _survival_hud


func get_chunk_manager() -> Node:
	return _chunk_manager


func get_escape_barricade() -> StaticBody3D:
	return _escape_barricade


func has_reveal_fired() -> bool:
	return _reveal_fired


func _build_world() -> void:
	_create_materials()
	_prepare_environment()
	_prepare_real_player()
	_build_ground()
	_build_home()
	_build_court()
	_build_connector()
	_build_avenue()
	_build_triggers()
	_batch_static_boxes()
	_build_hud()
	_setup_survival_loop()
	_prev_player_z = _player.global_position.z
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	_world_built = true
	world_built.emit()
	print("ACT1_LAB: world built; player/controller preserved; no child or infected before reveal.")


func _physics_process(_delta: float) -> void:
	if not _world_built or _player == null or not is_instance_valid(_player):
		return
	var z := _player.global_position.z
	# The gate only arms once the player has been clearly on the court side of it.
	if z > REVEAL_GATE_CENTER.z + 2.0 and _player.global_position.x > 8.0:
		_reveal_armed = true
	_update_indoor_light_gating(z)
	_prev_player_z = z


func _process(delta: float) -> void:
	_clock_s += delta
	if _fan_pivot != null:
		_fan_pivot.rotation.y += delta * 1.8
	for index in range(_curtain_pivots.size()):
		_curtain_pivots[index].rotation.z = sin(_clock_s * 1.25 + float(index) * 0.8) * 0.035
	for index in range(_tree_canopies.size()):
		var canopy := _tree_canopies[index]
		canopy.rotation.z = sin(_clock_s * 0.62 + float(index)) * 0.025
		canopy.rotation.x = cos(_clock_s * 0.48 + float(index) * 0.6) * 0.018
	if _street_lamp != null and _reveal_fired:
		_street_lamp.light_energy = 0.9 + 0.1 * sin(_clock_s * 5.4)


# --------------------------------------------------------------------------- setup

func _create_materials() -> void:
	_m["plaster"] = _mat(Color(0.86, 0.81, 0.72), 0.94)
	_m["floor_wood"] = _mat(Color(0.35, 0.24, 0.17), 0.88)
	_m["brick"] = _mat(Color(0.45, 0.25, 0.19), 0.91)
	_m["brick_dark"] = _mat(Color(0.32, 0.20, 0.17), 0.93)
	_m["roof"] = _mat(Color(0.20, 0.23, 0.27), 0.91)
	_m["wood"] = _mat(Color(0.29, 0.20, 0.13), 0.86)
	_m["wood_light"] = _mat(Color(0.54, 0.38, 0.23), 0.86)
	_m["metal"] = _mat(Color(0.20, 0.23, 0.25), 0.62, 0.35)
	_m["rubble"] = _mat(Color(0.45, 0.40, 0.35), 0.98)
	_m["glass"] = _mat(Color(0.23, 0.36, 0.41, 0.48), 0.24)
	(_m["glass"] as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_m["window_dark"] = _mat(Color(0.05, 0.07, 0.09), 0.3)
	_m["fabric"] = _mat(Color(0.25, 0.32, 0.37), 0.96)
	_m["awning"] = _mat(Color(0.54, 0.20, 0.17), 0.96)
	_m["road"] = _mat(Color(0.21, 0.22, 0.24), 0.98)
	_m["marking"] = _mat(Color(0.67, 0.63, 0.45), 0.95)
	_m["sidewalk"] = _mat(Color(0.48, 0.47, 0.44), 0.96)
	_m["court"] = _mat(Color(0.39, 0.37, 0.34), 0.97)
	_m["grass"] = _mat(Color(0.23, 0.28, 0.20), 1.0)
	_m["leaf"] = _mat(Color(0.19, 0.30, 0.18), 1.0)
	_m["car_a"] = _mat(Color(0.30, 0.10, 0.10), 0.55, 0.25)
	_m["car_b"] = _mat(Color(0.14, 0.20, 0.27), 0.55, 0.25)
	_m["van"] = _mat(Color(0.66, 0.64, 0.58), 0.6, 0.2)
	var beacon_mat := StandardMaterial3D.new()
	beacon_mat.albedo_color = Color(0.86, 0.62, 0.18)
	beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beacon_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	beacon_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_m["exit_beacon"] = beacon_mat
	# Character palettes: skin, shirt, pants, shoes, hair, detail, eyes.
	_m["skin"] = _mat(Color(0.55, 0.36, 0.26), 0.85)
	_m["skin_inf"] = _mat(Color(0.36, 0.43, 0.37), 0.9)
	_m["shirt_h"] = _mat(Color(0.16, 0.27, 0.34), 0.92)
	_m["shirt_inf"] = _mat(Color(0.27, 0.26, 0.20), 0.95)
	_m["pants"] = _mat(Color(0.10, 0.13, 0.17), 0.92)
	_m["shoes"] = _mat(Color(0.05, 0.055, 0.06), 0.8)
	_m["hair"] = _mat(Color(0.03, 0.025, 0.022), 0.9)
	_m["detail"] = _mat(Color(0.03, 0.02, 0.02), 0.9)


func _prepare_environment() -> void:
	var world := _subviewport.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world != null and world.environment != null:
		var env := world.environment
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.11, 0.12, 0.15)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.50, 0.46, 0.43)
		env.ambient_light_energy = 0.78
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.fog_enabled = false
		env.ssao_enabled = false
		env.sdfgi_enabled = false
		env.glow_enabled = false
	var sun := _subviewport.get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if sun != null:
		sun.rotation_degrees = Vector3(-35.0, -28.0, 0.0)
		sun.light_color = Color(1.0, 0.80, 0.62)
		sun.light_energy = 0.95
		sun.shadow_enabled = false


func _prepare_real_player() -> void:
	_player.teleport(PLAYER_START, 0.0)
	_player.set_gameplay_mode(Player.GameplayMode.EXPLORATION)
	_player.clear_movement_constraint()
	# The capsule/nose placeholder is hidden; the rig below replaces it visually.
	var old_visual := _player.get_node_or_null("PlayerVisual") as Node3D
	if old_visual != null:
		old_visual.visible = false
	var visual := CHARACTER_VISUAL_SCRIPT.new() as Act1CharacterVisual
	visual.name = "Act1HamadVisual"
	visual.style = Act1CharacterVisual.Style.HAMAD
	var palette: Array[StandardMaterial3D] = [
		_m["skin"], _m["shirt_h"], _m["pants"], _m["shoes"], _m["hair"], _m["detail"], _m["detail"]]
	visual.set_shared_palette(palette)
	_player.add_child(visual)
	_camera_rig.set_target(_player)


func _build_ground() -> void:
	# One invisible slab is the only walkable ground. Every reachable area is sealed by
	# real walls (verified by the flood-fill test), so the slab can stay continuous.
	var body := StaticBody3D.new()
	body.name = "Act1GroundCollider"
	body.position = Vector3(0.0, -0.5, -46.0)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(72.0, 1.0, 112.0)
	col.shape = shape
	body.add_child(col)
	_arena.add_child(body)
	# Visual-only grass beyond the walls, slightly below the floors to avoid z-fighting.
	_box(_arena, "OuterGrassVisual", Vector3(0.0, -0.06, -46.0), Vector3(120.0, 0.04, 160.0), _m["grass"])


# --------------------------------------------------------------------------- helpers

func _mat(color: Color, roughness: float = 0.9, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	if metallic <= 0.01 and roughness >= 0.85:
		material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
		material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return material


func _box(parent: Node3D, box_name: String, pos: Vector3, size: Vector3, material: Material, solid: bool = false, yaw: float = 0.0) -> Node3D:
	var host: Node3D
	if solid:
		var body := StaticBody3D.new()
		var collision := CollisionShape3D.new()
		collision.name = "CollisionShape3D"
		var shape := BoxShape3D.new()
		shape.size = Vector3(maxf(size.x, 0.1), maxf(size.y, 0.1), maxf(size.z, 0.1))
		collision.shape = shape
		body.add_child(collision)
		host = body
	else:
		host = Node3D.new()
	host.name = box_name
	host.position = pos
	host.rotation.y = yaw
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Mesh"
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	host.add_child(mesh_instance)
	parent.add_child(host)
	return host


func _wall(wall_name: String, a: Vector2, b: Vector2, height: float, material: Material, thickness: float = WALL_T, y0: float = 0.0, solid: bool = true) -> Node3D:
	var d := b - a
	var length := d.length() + thickness
	var mid := (a + b) * 0.5
	var yaw := atan2(-d.y, d.x)
	return _box(_arena, wall_name, Vector3(mid.x, y0 + height * 0.5, mid.y), Vector3(length, height, thickness), material, solid, yaw)


func _house_wall_seg(wall_name: String, along_x: bool, fixed: float, v0: float, v1: float, y0: float, height: float, skins: Array) -> void:
	if height <= 0.0 or v1 - v0 < 0.01:
		return
	var a := Vector2(v0, fixed) if along_x else Vector2(fixed, v0)
	var b := Vector2(v1, fixed) if along_x else Vector2(fixed, v1)
	_wall(wall_name, a, b, height, _m["brick"], WALL_T, y0, true)
	for index in range(skins.size()):
		var n: Vector2 = skins[index]
		var offset := n * (WALL_T * 0.5 + 0.015)
		var sa := a + offset
		var sb := b + offset
		_wall("%s_skin%d" % [wall_name, index], sa, sb, height, _m["plaster"], 0.03, y0, false)


func _wall_run(prefix: String, along_x: bool, fixed: float, from_v: float, to_v: float, openings: Array, skins: Array, height: float = 2.9) -> void:
	# Walls may be described in either direction along their axis; normalise ascending.
	var lo := minf(from_v, to_v)
	var hi := maxf(from_v, to_v)
	var cursor := lo
	var idx := 0
	# _wall() extends each box by half a wall thickness so corners close. That extension must
	# not intrude into openings, so segments that touch an opening are pulled back by it.
	var pull := WALL_T * 0.5
	for opening: Vector2 in openings:
		var seg_start := cursor + (pull if idx > 0 else 0.0)
		_house_wall_seg("%s_%d" % [prefix, idx], along_x, fixed, seg_start, opening.x - pull, 0.0, height, skins)
		_house_wall_seg("%s_hdr%d" % [prefix, idx], along_x, fixed, opening.x + pull, opening.y - pull, 2.3, height - 2.3, skins)
		cursor = opening.y
		idx += 1
	_house_wall_seg("%s_%d" % [prefix, idx], along_x, fixed, cursor + (pull if idx > 0 else 0.0), hi, 0.0, height, skins)


func _floor(floor_name: String, center: Vector2, size: Vector2, material: Material) -> void:
	_box(_arena, floor_name, Vector3(center.x, -0.15, center.y), Vector3(size.x, 0.30, size.y), material, false)


func _make_door(door_id: StringName, hinge_pos: Vector3, width: float, open_yaw: float) -> Node3D:
	var hinge := Node3D.new()
	hinge.name = "%sHinge" % str(door_id)
	hinge.position = hinge_pos
	_arena.add_child(hinge)
	var panel := StaticBody3D.new()
	panel.name = "Panel"
	panel.position = Vector3(width * 0.5, 1.1, 0.0)
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, 2.2, 0.12)
	col.shape = shape
	panel.add_child(col)
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Mesh"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 2.2, 0.08)
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _m["wood"]
	panel.add_child(mesh_instance)
	_box(panel, "Handle", Vector3(width * 0.5 - 0.18, -0.05, -0.08), Vector3(0.06, 0.12, 0.12), _m["metal"], false)
	hinge.add_child(panel)
	hinge.set_meta("open_yaw", open_yaw)
	hinge.set_meta("shape", col)
	return hinge


func _add_trigger(trigger_name: String, pos: Vector3, size: Vector3, callback: Callable) -> Area3D:
	var area := Area3D.new()
	area.name = trigger_name
	area.position = pos
	area.monitoring = true
	area.monitorable = false
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	area.add_child(collision)
	area.body_entered.connect(callback)
	_arena.add_child(area)
	return area


# --------------------------------------------------------------------------- house

func _build_home() -> void:
	var plaster: Material = _m["plaster"]
	var tile: Material = _m["plaster"]
	var wood_floor: Material = _m["floor_wood"]
	# --- Bedroom (intact, personal, safe) ---
	_floor("BedroomFloor", Vector2(0.0, 0.0), Vector2(5.7, 4.9), wood_floor)
	_wall_run("BedroomWest", false, -2.7, -2.3, 2.3, [], [Vector2(1.0, 0.0)])
	_wall_run("BedroomSouth", true, 2.3, -2.7, 2.7, [], [Vector2(0.0, -1.0)])
	_wall_run("BedroomEast", false, 2.7, -2.3, 2.3, [Vector2(-0.8, 0.8)], [Vector2(-1.0, 0.0), Vector2(1.0, 0.0)])
	_wall_run("BedroomNorth", true, -2.3, -2.7, 2.7, [Vector2(-1.15, 1.15)], [Vector2(0.0, 1.0), Vector2(0.0, -1.0)])
	_build_bedroom_furniture()
	# --- Attached wudu washroom ---
	_floor("WuduFloor", Vector2(4.5, 0.0), Vector2(3.9, 4.9), tile)
	_wall_run("WuduNorth", true, -2.3, 2.7, 6.4, [], [Vector2(0.0, 1.0)])
	_wall_run("WuduSouth", true, 2.3, 2.7, 6.4, [], [Vector2(0.0, -1.0)])
	_wall_run("WuduEast", false, 6.4, -2.3, 2.3, [], [Vector2(-1.0, 0.0)])
	_box(_arena, "WuduBasinPedestal", Vector3(5.55, 0.40, 0.90), Vector3(0.50, 0.80, 0.42), plaster, true)
	_box(_arena, "WuduBasin", Vector3(5.55, 0.86, 0.90), Vector3(0.82, 0.12, 0.50), plaster, false)
	_box(_arena, "WuduTap", Vector3(5.55, 1.02, 0.70), Vector3(0.08, 0.20, 0.08), _m["metal"], false)
	_box(_arena, "WuduMirror", Vector3(6.21, 1.85, 0.90), Vector3(0.025, 0.85, 0.66), _m["glass"], false)
	_box(_arena, "WuduStool", Vector3(4.2, 0.22, 1.7), Vector3(0.34, 0.44, 0.34), _m["wood_light"], false)
	# --- Hallway: the first shock. Damaged but walkable ---
	_floor("HallFloor", Vector2(0.0, -5.0), Vector2(3.1, 5.5), wood_floor)
	_wall_run("HallWest", false, -1.3, -2.3, -7.7, [], [Vector2(1.0, 0.0)])
	_wall_run("HallEast", false, 1.3, -2.3, -7.7, [], [Vector2(-1.0, 0.0)])
	_build_hall_damage()
	# --- Living room ---
	_floor("LivingFloor", Vector2(0.0, -10.55), Vector2(6.9, 6.0), wood_floor)
	_wall_run("LivingWest", false, -3.3, -7.7, -13.4, [], [Vector2(1.0, 0.0)])
	_wall_run("LivingSouth", true, -7.7, -3.3, 3.3, [Vector2(-1.15, 1.15)], [Vector2(0.0, -1.0)])
	_wall_run("LivingEast", false, 3.3, -7.7, -13.4, [Vector2(-11.0, -9.0)], [Vector2(-1.0, 0.0), Vector2(1.0, 0.0)])
	_wall_run("LivingNorth", true, -13.4, -3.3, 3.3, [Vector2(-1.15, 1.15)], [Vector2(0.0, 1.0)])
	_build_living_room()
	# --- Kitchen ---
	_floor("KitchenFloor", Vector2(4.85, -10.55), Vector2(3.4, 6.0), tile)
	_wall_run("KitchenSouth", true, -7.7, 3.3, 6.4, [], [Vector2(0.0, -1.0)])
	_wall_run("KitchenEast", false, 6.4, -7.7, -13.4, [], [Vector2(-1.0, 0.0)])
	_wall_run("KitchenNorth", true, -13.4, 3.3, 6.4, [], [Vector2(0.0, 1.0)])
	_build_kitchen()
	# --- Foyer and porch ---
	_floor("FoyerFloor", Vector2(0.0, -15.1), Vector2(4.7, 3.7), tile)
	_wall_run("FoyerWest", false, -2.2, -13.4, -16.8, [], [Vector2(1.0, 0.0)])
	_wall_run("FoyerEast", false, 2.2, -13.4, -16.8, [], [Vector2(-1.0, 0.0)])
	_wall_run("FoyerNorth", true, -16.8, -2.2, 2.2, [Vector2(-1.15, 1.15)], [Vector2(0.0, 1.0)])
	_box(_arena, "ShoeRack", Vector3(-1.80, 0.30, -15.20), Vector3(0.50, 0.60, 0.35), _m["wood"], true)
	_box(_arena, "CoatStand", Vector3(1.75, 1.10, -14.00), Vector3(0.10, 2.20, 0.10), _m["wood"], false)
	_floor("PorchFloor", Vector2(0.0, -18.4), Vector2(5.0, 3.3), _m["court"])
	_box(_arena, "PorchPillarLeft", Vector3(-2.20, 1.25, -19.7), Vector3(0.32, 2.50, 0.32), plaster, true)
	_box(_arena, "PorchPillarRight", Vector3(2.20, 1.25, -19.7), Vector3(0.32, 2.50, 0.32), plaster, true)
	_box(_arena, "PorchLintel", Vector3(0.0, 2.55, -19.7), Vector3(4.72, 0.22, 0.34), _m["wood"], false)
	# Warm timber doorway trims highlight indoor circulation paths without extra lights.
	_box(_arena, "BedroomDoorTrimLintel", Vector3(0.0, 2.26, -2.30), Vector3(2.40, 0.10, 0.36), _m["wood_light"], false)
	_box(_arena, "HallArchTrimLintel", Vector3(0.0, 2.26, -7.70), Vector3(2.40, 0.10, 0.36), _m["wood_light"], false)
	_box(_arena, "LivingFoyerTrimLintel", Vector3(0.0, 2.26, -13.40), Vector3(2.40, 0.10, 0.36), _m["wood_light"], false)
	_box(_arena, "FrontDoorTrimLintel", Vector3(0.0, 2.26, -16.80), Vector3(2.40, 0.10, 0.36), _m["wood_light"], false)
	_bedroom_door = _make_door(&"BedroomDoor", Vector3(-1.12, 0.0, -2.30), 2.2, 1.45)
	_front_door = _make_door(&"FrontDoor", Vector3(-1.12, 0.0, -16.80), 2.2, 1.45)
	_build_house_animation_details()


func _build_bedroom_furniture() -> void:
	_box(_arena, "BedFrame", Vector3(-1.58, 0.25, 1.20), Vector3(1.32, 0.50, 2.00), _m["wood"], true)
	_box(_arena, "BedMattress", Vector3(-1.58, 0.54, 1.20), Vector3(1.22, 0.14, 1.90), _m["plaster"], false)
	_box(_arena, "BedBlanket", Vector3(-1.58, 0.64, 0.85), Vector3(1.23, 0.08, 1.15), _m["fabric"], false)
	_box(_arena, "BedPillow", Vector3(-1.58, 0.66, 1.90), Vector3(0.76, 0.13, 0.38), _m["plaster"], false)
	_box(_arena, "BedHeadboard", Vector3(-1.58, 0.80, 2.10), Vector3(1.36, 0.95, 0.10), _m["wood"], false)
	_box(_arena, "DeskBody", Vector3(1.55, 0.40, 1.45), Vector3(1.40, 0.80, 0.75), _m["wood"], true)
	_box(_arena, "DeskTop", Vector3(1.55, 0.82, 1.45), Vector3(1.46, 0.05, 0.80), _m["wood_light"], false)
	_box(_arena, "LaptopBase", Vector3(1.40, 0.87, 1.30), Vector3(0.58, 0.045, 0.40), _m["metal"], false)
	var screen := _box(_arena, "LaptopScreen", Vector3(1.40, 1.10, 1.50), Vector3(0.58, 0.43, 0.045), _m["metal"], false)
	_box(screen, "LaptopDisplay", Vector3(0.0, 0.0, -0.026), Vector3(0.48, 0.32, 0.012), _m["window_dark"], false)
	_box(_arena, "NotebookOne", Vector3(1.90, 0.87, 1.50), Vector3(0.33, 0.045, 0.27), _m["plaster"], false)
	_box(_arena, "NotebookTwo", Vector3(1.86, 0.92, 1.50), Vector3(0.31, 0.035, 0.25), _m["fabric"], false)
	# Carpentry tools on a wall rack and the desk: this is his room.
	_box(_arena, "ToolRack", Vector3(2.48, 1.55, 0.35), Vector3(0.06, 1.0, 0.9), _m["wood"], false)
	_box(_arena, "HammerHandle", Vector3(2.43, 1.55, 0.10), Vector3(0.05, 0.40, 0.05), _m["wood_light"], false)
	_box(_arena, "HammerHead", Vector3(2.43, 1.77, 0.10), Vector3(0.12, 0.07, 0.22), _m["metal"], false)
	_box(_arena, "WoodenHandPlane", Vector3(1.05, 0.90, 1.60), Vector3(0.34, 0.09, 0.12), _m["wood_light"], false)
	# Prayer space: clean and dignified. No forced prayer, buff or timer is attached.
	_box(_arena, "PrayerMat", Vector3(0.20, 0.018, -0.60), Vector3(0.95, 0.035, 1.45), _m["fabric"], false)
	_box(_arena, "PrayerMatBorder", Vector3(0.20, 0.040, -0.60), Vector3(0.84, 0.018, 1.34), _m["wood_light"], false)
	_box(_arena, "BedroomWindowGlass", Vector3(-2.545, 1.65, 0.25), Vector3(0.025, 1.05, 1.65), _m["glass"], false)
	_box(_arena, "BedroomWindowSill", Vector3(-2.47, 1.08, 0.25), Vector3(0.20, 0.08, 1.85), _m["wood"], false)


func _build_hall_damage() -> void:
	_box(_arena, "HallBrokenPlaster", Vector3(-1.10, 1.25, -5.8), Vector3(0.06, 1.30, 1.40), _m["rubble"], false)
	_box(_arena, "HallBrokenPlasterLow", Vector3(1.10, 0.55, -4.9), Vector3(0.06, 0.80, 1.10), _m["rubble"], false)
	var beam := _box(_arena, "HallFallenBeam", Vector3(-0.2, 2.15, -6.1), Vector3(1.60, 0.18, 0.22), _m["wood"], false)
	beam.rotation.z = -0.16
	_box(_arena, "HallRubbleA", Vector3(-0.65, 0.20, -6.75), Vector3(0.55, 0.40, 0.50), _m["rubble"], true, 0.4)
	_box(_arena, "HallRubbleB", Vector3(0.70, 0.14, -4.3), Vector3(0.48, 0.28, 0.55), _m["brick"], false, -0.5)
	_box(_arena, "HallRubbleC", Vector3(-0.8, 0.10, -4.8), Vector3(0.44, 0.20, 0.30), _m["plaster"], false)
	var picture := _box(_arena, "HallCrackedPicture", Vector3(1.12, 1.62, -3.4), Vector3(0.04, 0.64, 0.46), _m["wood"], false)
	picture.rotation.z = 0.12
	var wire := _box(_arena, "HallHangingWire", Vector3(0.5, 2.45, -5.5), Vector3(0.035, 0.75, 0.035), _m["metal"], false)
	wire.rotation.z = 0.25


func _build_living_room() -> void:
	_box(_arena, "SofaBase", Vector3(-1.95, 0.40, -9.30), Vector3(2.15, 0.80, 0.90), _m["fabric"], true)
	_box(_arena, "SofaBack", Vector3(-1.95, 0.95, -8.95), Vector3(2.15, 0.62, 0.18), _m["fabric"], false)
	_box(_arena, "SofaCushion", Vector3(-1.95, 0.84, -9.35), Vector3(1.80, 0.12, 0.65), _m["plaster"], false)
	_box(_arena, "TVCabinet", Vector3(2.40, 0.40, -10.40), Vector3(1.0, 0.80, 0.48), _m["wood"], true)
	_box(_arena, "TVScreen", Vector3(2.40, 1.15, -10.40), Vector3(0.9, 0.60, 0.08), _m["metal"], false)
	_box(_arena, "BreakfastTable", Vector3(0.55, 0.40, -11.40), Vector3(1.65, 0.80, 0.92), _m["wood_light"], true)
	var chair := _box(_arena, "BreakfastChair", Vector3(1.60, 0.36, -12.2), Vector3(0.48, 0.72, 0.46), _m["wood"], false)
	chair.rotation.z = 0.12
	_box(_arena, "AbandonedCup", Vector3(0.18, 0.86, -11.4), Vector3(0.12, 0.12, 0.12), _m["plaster"], false)
	_box(_arena, "DroppedNewspaper", Vector3(-0.58, 0.018, -12.15), Vector3(0.65, 0.025, 0.42), _m["plaster"], false, 0.28)
	var frame := _box(_arena, "BrokenFrame", Vector3(-2.90, 0.16, -12.50), Vector3(0.44, 0.09, 0.56), _m["wood"], false)
	frame.rotation.z = 0.4


func _build_kitchen() -> void:
	_box(_arena, "KitchenCounter", Vector3(4.80, 0.70, -8.35), Vector3(2.30, 1.40, 0.70), _m["wood"], true)
	_box(_arena, "KitchenCounterTop", Vector3(4.80, 1.42, -8.35), Vector3(2.40, 0.08, 0.80), _m["plaster"], false)
	_box(_arena, "KitchenFridge", Vector3(5.90, 1.05, -12.40), Vector3(0.78, 2.10, 0.78), _m["plaster"], true)
	_box(_arena, "KitchenCabinet", Vector3(4.00, 1.85, -13.1), Vector3(0.84, 0.70, 0.40), _m["wood"], false)
	_box(_arena, "KitchenBowl", Vector3(4.20, 1.48, -8.30), Vector3(0.34, 0.06, 0.22), _m["metal"], false)
	_box(_arena, "KitchenChair", Vector3(4.10, 0.34, -12.0), Vector3(0.46, 0.68, 0.45), _m["wood"], false)


func _build_house_animation_details() -> void:
	_fan_pivot = Node3D.new()
	_fan_pivot.name = "CeilingFanRotor"
	_fan_pivot.position = Vector3(0.0, 2.70, 0.0)
	_arena.add_child(_fan_pivot)
	_box(_fan_pivot, "FanHub", Vector3.ZERO, Vector3(0.20, 0.08, 0.20), _m["metal"], false)
	for index in range(3):
		var blade := _box(_fan_pivot, "FanBlade_%d" % index, Vector3.ZERO, Vector3(0.13, 0.035, 1.18), _m["wood"], false)
		var angle := TAU * float(index) / 3.0
		blade.position = Vector3(-sin(angle) * 0.6, 0.0, -cos(angle) * 0.6)
		blade.rotation.y = angle
	_bedroom_lamp = _add_light("WarmBedroomLamp", Vector3(-1.55, 2.35, 1.20), Color(1.0, 0.70, 0.43), 0.65, 4.2)
	_living_lamp = _add_light("LivingRoomLamp", Vector3(0.0, 2.50, -10.5), Color(0.95, 0.80, 0.60), 0.35, 5.0)
	_update_indoor_light_gating(PLAYER_START.z)
	for index in range(2):
		var curtain := Node3D.new()
		curtain.name = "CurtainPivot_%d" % index
		curtain.position = Vector3(-2.47, 1.95, -0.35 + float(index) * 1.20)
		_arena.add_child(curtain)
		_box(curtain, "CurtainFabric", Vector3(0.0, -0.65, 0.0), Vector3(0.05, 1.30, 0.55), _m["fabric"], false)
		_curtain_pivots.append(curtain)


func _add_light(light_name: String, pos: Vector3, color: Color, energy: float, light_range: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.name = light_name
	lamp.position = pos
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = light_range
	lamp.shadow_enabled = false
	_arena.add_child(lamp)
	return lamp


func _update_indoor_light_gating(player_z: float) -> void:
	# Gate indoor fill lamps by zone so bedroom & living-room never overlap on mobile shaders.
	# Avenue FlickeringAvenueLamp stays active so Test #70b and town reveal stay deterministic.
	if _bedroom_lamp != null and is_instance_valid(_bedroom_lamp):
		_bedroom_lamp.visible = (player_z > -8.5)
	if _living_lamp != null and is_instance_valid(_living_lamp):
		_living_lamp.visible = (player_z > -21.0 and player_z < 0.5)


# --------------------------------------------------------------------------- court

func _court_point(angle_deg: float, radius: float) -> Vector2:
	var t := deg_to_rad(angle_deg)
	return Vector2(COURT_CENTER.x + cos(t) * radius, COURT_CENTER.y - sin(t) * radius)


func _build_court() -> void:
	# Round paving over the continuous ground slab (visual only; top sits 2 cm up).
	var paving := MeshInstance3D.new()
	paving.name = "CourtPaving"
	var disk := CylinderMesh.new()
	disk.top_radius = COURT_RX - 0.2
	disk.bottom_radius = COURT_RX - 0.2
	disk.height = 0.02
	disk.radial_segments = 48
	paving.mesh = disk
	paving.material_override = _m["court"]
	paving.position = Vector3(COURT_CENTER.x, 0.01, COURT_CENTER.y)
	_arena.add_child(paving)

	var mouth := CONNECTOR_PATH[0]
	var step := 7.5
	var angle := 0.0
	var last_keep := false
	var last_b := Vector2.ZERO
	_ring_mouth_ends.clear()
	while angle < 360.0 - 0.01:
		var a := _court_point(angle, COURT_RX)
		var b := _court_point(angle + step, COURT_RX)
		var mid := (a + b) * 0.5
		var near_house := mid.y >= -13.7
		var in_mouth := mid.distance_to(mouth) <= 5.0
		var keep := not near_house and not in_mouth
		if keep:
			_wall("CourtWall_%03d" % int(angle), a, b, 2.6, _m["brick_dark"], 0.5)
			if not last_keep and angle > 0.0:
				_ring_mouth_ends.append(a)
		elif last_keep and in_mouth:
			_ring_mouth_ends.append(last_b)
		last_keep = keep
		last_b = b
		angle += step
	# Close the gaps between the house front and the first kept ring segments.
	var west_x := -5.0
	var east_x := 7.0
	_wall("CourtWallJoinWest", Vector2(-3.3, -13.4), Vector2(west_x, COURT_CENTER.y + sqrt(COURT_RX * COURT_RX - west_x * west_x)), 2.6, _m["brick_dark"], 0.5)
	_wall("CourtWallJoinEast", Vector2(6.4, -13.4), Vector2(east_x, COURT_CENTER.y + sqrt(COURT_RX * COURT_RX - east_x * east_x)), 2.6, _m["brick_dark"], 0.5)

	_court_house("H1_WestBrickHouse", 180.0, 6.5, 5.0, 3.2)
	_court_house("H2_EastBrickHouse", 0.0, 6.5, 5.0, 3.3)
	_court_house("H3_NorthWestHouse", 135.0, 6.0, 5.0, 3.1)
	_court_house("H4_NorthHouse", 85.0, 6.5, 5.0, 3.2)

	# Quiet, abandoned domestic evidence: nobody is here.
	_box(_arena, "CourtPlanter", Vector3(-4.6, 0.34, -26.0), Vector3(3.0, 0.68, 2.0), _m["brick"], true)
	_box(_arena, "CourtPlanterSoil", Vector3(-4.6, 0.70, -26.0), Vector3(2.78, 0.08, 1.80), _m["grass"], false)
	_add_tree(Vector3(-4.6, 0.74, -26.0), 0)
	_add_tree(Vector3(4.6, 0.0, -36.0), 1)
	_box(_arena, "CourtBenchSeat", Vector3(6.0, 0.50, -23.2), Vector3(1.85, 0.12, 0.48), _m["wood"], true, 0.3)
	_box(_arena, "CourtBenchBack", Vector3(5.9, 0.92, -23.4), Vector3(1.85, 0.55, 0.10), _m["wood"], false, 0.3)
	_box(_arena, "CourtCrate", Vector3(-8.5, 0.35, -35.0), Vector3(0.78, 0.70, 0.72), _m["wood"], true, 0.28)
	_box(_arena, "CourtDiscardedBoard", Vector3(2.5, 0.05, -33.5), Vector3(1.25, 0.08, 0.34), _m["wood_light"], false, -0.4)
	_box(_arena, "CourtOldBicycleFrame", Vector3(-9.5, 0.55, -22.5), Vector3(1.5, 0.06, 0.06), _m["metal"], false, 0.6)
	_box(_arena, "CourtOldBicycleWheelA", Vector3(-9.0, 0.34, -22.2), Vector3(0.68, 0.68, 0.04), _m["metal"], false, 0.6)
	_box(_arena, "CourtDroppedBag", Vector3(1.2, 0.18, -22.0), Vector3(0.40, 0.36, 0.26), _m["fabric"], false, 0.8)
	_box(_arena, "CourtSpilledToyBlocks", Vector3(-1.8, 0.06, -30.0), Vector3(0.9, 0.12, 0.6), _m["wood_light"], false, 0.2)
	_box(_arena, "CourtFamilyCar", Vector3(10.0, 0.70, -22.0), Vector3(1.9, 1.40, 4.3), _m["car_b"], true, 0.55)
	_box(_arena, "CourtFamilyCarOpenDoor", Vector3(8.7, 0.80, -22.9), Vector3(0.06, 1.0, 1.2), _m["car_b"], false, 1.3)
	_box(_arena, "CourtRoadSignPost", Vector3(9.8, 1.15, -33.4), Vector3(0.10, 2.30, 0.10), _m["metal"], true)
	_box(_arena, "CourtRoadSign", Vector3(9.8, 2.18, -33.4), Vector3(0.65, 0.38, 0.08), _m["wood_light"], false, 0.5)


func _court_house(house_name: String, angle_deg: float, width: float, depth: float, height: float) -> void:
	var t := deg_to_rad(angle_deg)
	var dir := Vector2(cos(t), -sin(t))
	var center2 := _court_point(angle_deg, COURT_RX - 0.25 + depth * 0.5)
	var yaw := atan2(-cos(t), sin(t))
	var center := Vector3(center2.x, height * 0.5, center2.y)
	_box(_arena, house_name + "_Walls", center, Vector3(width, height, depth), _m["brick"], true, yaw)
	var roof_pos := Vector3(center2.x, height + 0.16, center2.y)
	_box(_arena, house_name + "_Roof", roof_pos, Vector3(width + 0.6, 0.30, depth + 0.6), _m["roof"], false, yaw)
	var face_dir := Vector2(-dir.x, -dir.y)
	var front := center2 + face_dir * (depth * 0.5 + 0.03)
	var side := Vector2(face_dir.y, -face_dir.x)
	for sgn: float in [-1.0, 1.0]:
		var wpos := front + side * (sgn * width * 0.28)
		_box(_arena, house_name + "_Window%d" % int(sgn), Vector3(wpos.x, 1.85, wpos.y), Vector3(1.0, 0.9, 0.06), _m["glass"], false, yaw)
	_box(_arena, house_name + "_Door", Vector3(front.x, 1.0, front.y), Vector3(0.95, 2.0, 0.07), _m["wood"], false, yaw)
	_box(_arena, house_name + "_Step", Vector3(front.x + face_dir.x * 0.25, 0.05, front.y + face_dir.y * 0.25), Vector3(1.4, 0.10, 0.5), _m["sidewalk"], false, yaw)


func _add_tree(pos: Vector3, index: int) -> void:
	var trunk := StaticBody3D.new()
	trunk.name = "TreeTrunk_%d" % index
	trunk.position = pos + Vector3(0.0, 1.45, 0.0)
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.3
	shape.height = 2.9
	col.shape = shape
	trunk.add_child(col)
	var trunk_mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.20
	cyl.bottom_radius = 0.32
	cyl.height = 2.9
	cyl.radial_segments = 8
	trunk_mesh.mesh = cyl
	trunk_mesh.material_override = _m["wood"]
	trunk.add_child(trunk_mesh)
	_arena.add_child(trunk)
	var canopy := Node3D.new()
	canopy.name = "WindCanopy_%d" % index
	canopy.position = pos + Vector3(0.0, 2.9, 0.0)
	_arena.add_child(canopy)
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 8
	sphere.rings = 5
	var arrays := sphere.get_mesh_arrays()
	var verts := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var norms := arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
	var indices := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaf_scale := Vector3(0.95, 0.74, 0.90)
	var xform_basis := Basis.from_scale(leaf_scale)
	var norm_basis := Basis.from_scale(Vector3(1.0 / leaf_scale.x, 1.0 / leaf_scale.y, 1.0 / leaf_scale.z))
	for offset: Vector3 in [Vector3.ZERO, Vector3(0.65, 0.18, 0.12), Vector3(-0.58, 0.10, -0.16)]:
		var xf := Transform3D(xform_basis, offset)
		for idx in indices:
			st.set_normal((norm_basis * norms[idx]).normalized())
			st.add_vertex(xf * verts[idx])
	st.index()
	var leaves := MeshInstance3D.new()
	leaves.name = "CanopyLeaves"
	leaves.mesh = st.commit()
	leaves.material_override = _m["leaf"]
	canopy.add_child(leaves)
	_tree_canopies.append(canopy)


# --------------------------------------------------------------------------- connector

func _offset_polyline(path: Array[Vector2], offset: float) -> Array[Vector2]:
	# Mitred offset of a polyline; positive offset is to the left of the travel direction.
	var out: Array[Vector2] = []
	for i in range(path.size()):
		var d1 := (path[i] - path[i - 1]).normalized() if i > 0 else (path[i + 1] - path[i]).normalized()
		var d2 := (path[i + 1] - path[i]).normalized() if i < path.size() - 1 else d1
		var n1 := Vector2(-d1.y, d1.x)
		var n2 := Vector2(-d2.y, d2.x)
		out.append(path[i] + (n1 + n2) * offset / (1.0 + n1.dot(n2)))
	return out


func _build_connector() -> void:
	var path: Array[Vector2] = []
	var lead := (CONNECTOR_PATH[1] - CONNECTOR_PATH[0]).normalized()
	path.append(CONNECTOR_PATH[0] - lead * 2.0)
	path.append_array(CONNECTOR_PATH)
	# Road surface: carriageway + footpath each side, per segment, with joint patches.
	for i in range(path.size() - 1):
		_road_segment(path[i], path[i + 1], i)
	for i in range(1, path.size() - 1):
		var yaw_a := atan2(-(path[i] - path[i - 1]).y, (path[i] - path[i - 1]).x)
		var yaw_b := atan2(-(path[i + 1] - path[i]).y, (path[i + 1] - path[i]).x)
		var yaw := lerp_angle(yaw_a, yaw_b, 0.5)
		_box(_arena, "RoadJoint_%d" % i, Vector3(path[i].x, -0.09, path[i].y), Vector3(ROAD_HALF_WIDTH * 2.0, 0.18, ROAD_HALF_WIDTH * 2.0), _m["road"], false, yaw)
	# Continuous masonry frontages either side: the avenue cannot be seen from the court.
	for side: float in [-1.0, 1.0]:
		var line := _offset_polyline(path, side * FLANK_CENTER_OFFSET)
		# Seal the court ring to this flank where the mouth opens.
		var nearest := Vector2.ZERO
		var best := INF
		for end_point in _ring_mouth_ends:
			if end_point.distance_to(line[0]) < best:
				best = end_point.distance_to(line[0])
				nearest = end_point
		if best < INF and best > 0.05:
			_wall("MouthClosure_%s" % ["L" if side > 0.0 else "R"], nearest, line[0], 3.2, _m["brick_dark"], 0.5)
		for i in range(line.size() - 1):
			var a := line[i]
			var b := line[i + 1]
			_wall("Flank_%s_%d" % ["L" if side > 0.0 else "R", i], a, b, FLANK_HEIGHT, _m["brick_dark"], FLANK_THICKNESS)
			_flank_details(a, b, side, i)


func _road_segment(start: Vector2, finish: Vector2, index: int) -> void:
	var d := finish - start
	var length := d.length() + 0.2
	var mid := (start + finish) * 0.5
	var yaw := atan2(-d.y, d.x)
	var dir := d.normalized()
	var left := Vector2(-dir.y, dir.x)
	_box(_arena, "RoadCarriage_%02d" % index, Vector3(mid.x, -0.09, mid.y), Vector3(length, 0.18, ROAD_CARRIAGE_WIDTH), _m["road"], false, yaw)
	var foot := ROAD_CARRIAGE_WIDTH * 0.5 + ROAD_FOOTPATH_WIDTH * 0.5
	for side: float in [-1.0, 1.0]:
		var p := mid + left * (side * foot)
		_box(_arena, "RoadFootpath_%d_%d" % [index, int(side)], Vector3(p.x, -0.045, p.y), Vector3(length, 0.18, ROAD_FOOTPATH_WIDTH), _m["sidewalk"], false, yaw)
	var marks := int(maxf(d.length() / 3.0, 1.0))
	for k in range(marks):
		var p2 := start + dir * ((float(k) + 0.5) * d.length() / float(marks))
		_box(_arena, "RoadMark_%d_%d" % [index, k], Vector3(p2.x, 0.004, p2.y), Vector3(1.3, 0.012, 0.12), _m["marking"], false, yaw)


func _flank_details(a: Vector2, b: Vector2, side: float, index: int) -> void:
	var d := b - a
	var length := d.length()
	if length < 2.0:
		return
	var dir := d.normalized()
	var yaw := atan2(-d.y, d.x)
	# Face of the wall that looks at the road: toward the centreline.
	var normal := Vector2(-dir.y, dir.x) * (-side)
	var count := int(length / 3.4)
	for k in range(count):
		var p := a + dir * ((float(k) + 0.5) * length / float(count)) + normal * (FLANK_THICKNESS * 0.5 + 0.03)
		var is_door := (k + index) % 3 == 0
		if is_door:
			_box(_arena, "FlankDoor_%d_%d_%d" % [int(side), index, k], Vector3(p.x, 1.05, p.y), Vector3(1.1, 2.1, 0.06), _m["wood"], false, yaw)
			_box(_arena, "FlankAwning_%d_%d_%d" % [int(side), index, k], Vector3(p.x + normal.x * 0.5, 2.55, p.y + normal.y * 0.5), Vector3(2.2, 0.10, 1.1), _m["awning"], false, yaw)
		else:
			_box(_arena, "FlankShopWindow_%d_%d_%d" % [int(side), index, k], Vector3(p.x, 1.5, p.y), Vector3(1.6, 1.3, 0.06), _m["window_dark"], false, yaw)
		_box(_arena, "FlankUpperWindow_%d_%d_%d" % [int(side), index, k], Vector3(p.x, 4.6, p.y), Vector3(1.2, 1.3, 0.06), _m["window_dark"], false, yaw)
	_box(_arena, "FlankCornice_%d_%d" % [int(side), index], Vector3((a.x + b.x) * 0.5 + normal.x * 0.35, 3.4, (a.y + b.y) * 0.5 + normal.y * 0.35), Vector3(length, 0.18, 0.5), _m["plaster"], false, yaw)


# --------------------------------------------------------------------------- avenue

func _build_avenue() -> void:
	var z_mid := (AVENUE_Z_SOUTH + AVENUE_Z_NORTH) * 0.5
	var width := AVENUE_HALF_X * 2.0
	_box(_arena, "AvenueSurface", Vector3(0.0, -0.09, z_mid), Vector3(width, 0.18, absf(AVENUE_Z_NORTH - AVENUE_Z_SOUTH)), _m["road"], false)
	_box(_arena, "AvenueFootpathSouth", Vector3(0.0, -0.045, AVENUE_Z_SOUTH - 0.75), Vector3(width, 0.18, ROAD_FOOTPATH_WIDTH), _m["sidewalk"], false)
	_box(_arena, "AvenueFootpathNorth", Vector3(0.0, -0.045, AVENUE_Z_NORTH + 0.75), Vector3(width, 0.18, ROAD_FOOTPATH_WIDTH), _m["sidewalk"], false)
	for k in range(-5, 6):
		_box(_arena, "AvenueMark_%d" % k, Vector3(float(k) * 5.6, 0.004, -81.0), Vector3(2.4, 0.012, 0.14), _m["marking"], false)
	# Building rows: south row has the connector mouth gap; north row splits around the 16 m escape breach.
	var gap_lo := CONNECTOR_PATH[4].x - FLANK_CENTER_OFFSET - FLANK_THICKNESS * 0.5
	var gap_hi := CONNECTOR_PATH[4].x + FLANK_CENTER_OFFSET + FLANK_THICKNESS * 0.5
	var south_z := AVENUE_Z_SOUTH + 3.0
	_building_row("AvenueSouthRowWest", -AVENUE_HALF_X, gap_lo, south_z, 6.0, 1.0)
	_building_row("AvenueSouthRowEast", gap_hi, AVENUE_HALF_X, south_z, 6.0, 1.0)
	_building_row("AvenueNorthRowWest", -AVENUE_HALF_X, AVENUE_BREACH_X_MIN, AVENUE_Z_NORTH - 3.0, 6.0, -1.0)
	_building_row("AvenueNorthRowEast", AVENUE_BREACH_X_MAX, AVENUE_HALF_X, AVENUE_Z_NORTH - 3.0, 6.0, -1.0)
	_box(_arena, "AvenueBreachRoad", Vector3(24.0, -0.09, -91.0), Vector3(16.0, 0.18, 6.0), _m["road"], false)
	_escape_barricade = _box(_arena, "EscapeBarricade", Vector3(24.0, 3.3, -91.0), Vector3(16.0, 6.6, 6.0), _m["wood"], true) as StaticBody3D
	_box(_arena, "EscapeBollardWest", Vector3(18.0, 0.55, -87.3), Vector3(3.8, 1.1, 1.2), _m["brick_dark"], true)
	_box(_arena, "EscapeBollardEast", Vector3(30.0, 0.55, -87.3), Vector3(3.8, 1.1, 1.2), _m["brick_dark"], true)
	# Overhead Escape Gateway frame and directional ground strips so the north breach reads from anywhere in the avenue.
	_box(_arena, "EscapeArchLeft", Vector3(19.7, 2.2, -87.9), Vector3(0.45, 4.4, 0.45), _m["metal"], false)
	_box(_arena, "EscapeArchRight", Vector3(28.3, 2.2, -87.9), Vector3(0.45, 4.4, 0.45), _m["metal"], false)
	_box(_arena, "EscapeArchHeader", Vector3(24.0, 4.3, -87.9), Vector3(9.2, 0.55, 0.50), _m["exit_beacon"], false)
	for gz_idx in range(3):
		var gz := -84.3 - float(gz_idx) * 1.45
		_box(_arena, "EscapeGuideStrip_%d" % gz_idx, Vector3(24.0, 0.015, gz), Vector3(1.6 - float(gz_idx) * 0.25, 0.014, 0.55), _m["exit_beacon"], false)
	_box(_arena, "AvenueBoundaryWest", Vector3(-AVENUE_HALF_X - 0.5, FLANK_HEIGHT * 0.5, -81.0), Vector3(1.0, FLANK_HEIGHT, 26.0), _m["brick_dark"], true)
	_box(_arena, "AvenueBoundaryEast", Vector3(AVENUE_HALF_X + 0.5, FLANK_HEIGHT * 0.5, -81.0), Vector3(1.0, FLANK_HEIGHT, 26.0), _m["brick_dark"], true)
	# Wreckage lives in the parking bays; the 6 m carriageway stays clear.
	_box(_arena, "AvenueWreckCarA", Vector3(-6.5, 0.65, -76.75), Vector3(4.3, 1.3, 1.9), _m["car_a"], true, 0.05)
	_box(_arena, "AvenueWreckCarB", Vector3(-22.0, 0.65, -85.2), Vector3(4.3, 1.3, 1.9), _m["car_b"], true, -0.08)
	_box(_arena, "AvenueStalledVan", Vector3(-15.0, 0.85, -85.3), Vector3(5.0, 1.7, 2.1), _m["van"], true, 0.05)
	_box(_arena, "AvenueOverturnedBin", Vector3(3.0, 0.45, -86.9), Vector3(0.7, 0.9, 0.7), _m["metal"], true, 0.4)
	_box(_arena, "AvenueDebrisPlank", Vector3(1.5, 0.05, -76.6), Vector3(1.6, 0.08, 0.25), _m["wood_light"], false, 0.5)
	_box(_arena, "AvenueBrokenSignPost", Vector3(30.0, 1.3, -74.8), Vector3(0.10, 2.6, 0.10), _m["metal"], true)
	_box(_arena, "AvenueSignBoard", Vector3(30.0, 2.45, -74.8), Vector3(1.1, 0.55, 0.10), _m["wood"], false)
	var lamp_post := _box(_arena, "AvenueLampPost", Vector3(-4.0, 2.2, -74.9), Vector3(0.16, 4.4, 0.16), _m["metal"], true)
	lamp_post.set_meta("is_lamp", true)
	_street_lamp = _add_light("FlickeringAvenueLamp", Vector3(-4.0, 4.4, -75.6), Color(0.92, 0.73, 0.51), 0.0, 9.0)


func _building_row(row_name: String, x0: float, x1: float, z_center: float, depth: float, face: float) -> void:
	var width := x1 - x0
	if width < 1.0:
		return
	var cx := (x0 + x1) * 0.5
	_box(_arena, row_name, Vector3(cx, FLANK_HEIGHT * 0.5, z_center), Vector3(width, FLANK_HEIGHT, depth), _m["brick"], true)
	var face_z := z_center + face * (depth * 0.5 + 0.03) * -1.0
	var count := int(width / 4.6)
	for k in range(count):
		var x := x0 + (float(k) + 0.5) * width / float(count)
		if k % 3 == 1:
			_box(_arena, "%s_Door_%d" % [row_name, k], Vector3(x, 1.05, face_z), Vector3(1.2, 2.1, 0.06), _m["wood"], false)
			_box(_arena, "%s_Awning_%d" % [row_name, k], Vector3(x, 2.6, face_z - face * 0.55), Vector3(2.4, 0.10, 1.1), _m["awning"], false)
		else:
			_box(_arena, "%s_Shop_%d" % [row_name, k], Vector3(x, 1.5, face_z), Vector3(2.2, 1.4, 0.06), _m["window_dark"], false)
		_box(_arena, "%s_Upper_%d" % [row_name, k], Vector3(x, 4.7, face_z), Vector3(1.4, 1.4, 0.06), _m["window_dark"], false)


# --------------------------------------------------------------------------- triggers & story

func _build_triggers() -> void:
	_add_trigger("BedroomDoorTrigger", Vector3(0.0, 1.0, -1.1), Vector3(2.2, 2.0, 1.4), _on_door_trigger.bind(_bedroom_door))
	_add_trigger("FrontDoorTrigger", Vector3(0.0, 1.0, -15.6), Vector3(2.2, 2.0, 1.4), _on_door_trigger.bind(_front_door))
	_add_trigger("HallwayStageTrigger", Vector3(0.0, 1.0, -6.9), Vector3(2.4, 2.0, 1.0), _on_stage_trigger.bind(&"hallway", "THE HOUSE  /  LEFT BEHIND", "Check the living room and kitchen before going outside."))
	_add_trigger("PorchStageTrigger", Vector3(0.0, 1.0, -19.2), Vector3(4.0, 2.0, 1.0), _on_stage_trigger.bind(&"porch", "OUTSIDE  /  THE COURT", "Explore the quiet residential court. There is no rush."))
	_add_trigger("CourtStageTrigger", Vector3(0.0, 1.0, -24.5), Vector3(8.0, 2.0, 1.5), _on_stage_trigger.bind(&"court", "THE RESIDENTIAL COURT", "Every house is silent. Look for a way out of the court."))
	var bend := CONNECTOR_PATH[1]
	_add_trigger("ConnectorStageTrigger", Vector3(bend.x, 1.0, bend.y), Vector3(8.0, 2.0, 2.0), _on_stage_trigger.bind(&"connector", "THE BEND IN THE ROAD", "The lane turns out of sight between the buildings."))
	_reveal_area = _add_trigger("TownRevealTrigger", REVEAL_GATE_CENTER, REVEAL_GATE_SIZE, _on_reveal_gate)


func _set_stage(stage_id: StringName, title: String, objective: String) -> void:
	if _stage == stage_id:
		return
	_stage = stage_id
	if _hud != null:
		_hud.call("set_stage", title, objective)
	stage_changed.emit(stage_id)


func _on_stage_trigger(body: Node3D, stage_id: StringName, title: String, objective: String) -> void:
	if body == _player and not _reveal_fired:
		_set_stage(stage_id, title, objective)


func _on_door_trigger(body: Node3D, hinge: Node3D) -> void:
	if body != _player or hinge == null:
		return
	var key := hinge.get_instance_id()
	if _opened_doors.has(key):
		return
	_opened_doors[key] = true
	# Collision is removed as the door starts to swing so it can never trap or push the player.
	var shape := hinge.get_meta("shape") as CollisionShape3D
	if shape != null:
		shape.set_deferred("disabled", true)
	var tween := create_tween()
	tween.tween_property(hinge, "rotation:y", float(hinge.get_meta("open_yaw")), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if hinge == _bedroom_door:
		_set_stage(&"hallway_door", "THE HOUSE  /  SOMETHING IS WRONG", "Step into the damaged hallway and look around.")
	elif hinge == _front_door:
		_set_stage(&"front_door", "OUTSIDE  /  THE COURT", "Walk out and explore the silent houses.")


func is_door_open(door_id: StringName) -> bool:
	var hinge := _bedroom_door if door_id == &"BedroomDoor" else _front_door
	return hinge != null and _opened_doors.has(hinge.get_instance_id())


func _on_reveal_gate(body: Node3D) -> void:
	if body != _player or _reveal_fired or not _reveal_armed:
		return
	# One-way gate: only a northward crossing (toward the town) can trigger it.
	if _player.velocity.z > -0.3 or _prev_player_z <= REVEAL_GATE_CENTER.z:
		return
	_reveal_fired = true
	_spawn_first_infected()
	_set_stage(&"town_reveal", "THE MAIN ROAD  /  MOVEMENT", "Something is coming from the road. Keep your distance.")
	if _hud != null:
		_hud.call("show_alert", "A FIGURE MOVES IN THE DISTANCE")
	print("ACT1_LAB: main-town reveal fired; first adult infected spawned.")


func _spawn_first_infected() -> void:
	if get_infected() != null:
		return
	var adult := INFECTED_SCRIPT.new() as CharacterBody3D
	adult.position = INFECTED_SPAWN
	adult.call("set_target", _player)
	adult.call("set_route", _connector_route())
	var palette: Array[StandardMaterial3D] = [
		_m["skin_inf"], _m["shirt_inf"], _m["pants"], _m["shoes"], _m["hair"], _m["detail"], _m["detail"]]
	adult.call("set_visual_palette", palette)
	adult.connect("contact_made", _on_infected_contact)
	_arena.add_child(adult)
	_infected = adult
	if _survival_controller != null and is_instance_valid(_survival_controller):
		_survival_controller.call("register_adult", adult)
	infected_revealed.emit(adult)


func _connector_route() -> PackedVector3Array:
	# Road centreline from the court mouth to the avenue; the infected follows it when it
	# has no direct line of sight, so buildings can never trap it.
	var route := PackedVector3Array()
	for point in CONNECTOR_PATH:
		route.append(Vector3(point.x, 0.06, point.y))
	route.append(AVENUE_ENTRY_POINT)
	route.append(INFECTED_SPAWN)
	return route


func _on_infected_contact(target: Node3D) -> void:
	if _survival_controller != null and is_instance_valid(_survival_controller):
		_survival_controller.call("on_adult_contact", _infected, target)
	if _contact_fired:
		return
	_contact_fired = true
	# First contact preserves TASK_006 stage and stagger verification; survival loop handles repeats.
	_player.apply_stagger()
	_set_stage(&"first_contact", "THE MAIN ROAD  /  FIRST CONTACT", "It caught you. Get away from it.")
	if _hud != null:
		_hud.call("show_alert", "HAMAD IS HIT")
	first_contact.emit(_infected)


func _despawn_adults_for_survival() -> void:
	if _infected != null and is_instance_valid(_infected):
		_infected.queue_free()
	_infected = null


func _respawn_adults_for_survival() -> void:
	_despawn_adults_for_survival()
	_spawn_first_infected()


func _setup_survival_loop() -> void:
	if _survival_controller != null and is_instance_valid(_survival_controller):
		return
	var ctrl := SURVIVAL_CONTROLLER_SCRIPT.new()
	ctrl.name = "Act1SurvivalController"
	add_child(ctrl)
	_survival_controller = ctrl

	var main_root: Node = _subviewport.get_parent().get_parent()
	var router: Node = main_root.get_node_or_null("GameplayRouter") if main_root != null else null
	var touch: Node = main_root.get_node_or_null("TouchInput") if main_root != null else null
	var vault_sensor: Node = _subviewport.get_node_or_null("VaultSensor")
	ctrl.call("bind_actors", _player, router, touch, vault_sensor)

	if _escape_barricade != null and is_instance_valid(_escape_barricade):
		var b_shape := _escape_barricade.get_node_or_null("CollisionShape3D") as CollisionShape3D
		var b_mesh := _escape_barricade.get_node_or_null("Mesh") as MeshInstance3D
		ctrl.call("bind_barricade", _escape_barricade, b_shape, b_mesh, _m.get("exit_beacon") as StandardMaterial3D)

	_init_escape_chunk_manager()
	if _chunk_manager != null and is_instance_valid(_chunk_manager):
		ctrl.call("bind_chunk_manager", _chunk_manager)

	ctrl.call("bind_adult_callbacks", Callable(self, "_despawn_adults_for_survival"), Callable(self, "_respawn_adults_for_survival"))

	if main_root != null:
		var surv_hud := SURVIVAL_HUD_SCRIPT.new() as CanvasLayer
		main_root.add_child(surv_hud)
		_survival_hud = surv_hud
		ctrl.call("bind_hud", surv_hud)


func _init_escape_chunk_manager() -> void:
	if _chunk_manager != null and is_instance_valid(_chunk_manager):
		return
	if not ResourceLoader.exists(CHUNK_LIBRARY_PATH):
		return
	var lib := ResourceLoader.load(CHUNK_LIBRARY_PATH) as ChunkLibrary
	if lib == null:
		return
	var loop := Engine.get_main_loop() as SceneTree
	var tuning_node: Node = loop.root.get_node_or_null("Tuning") if (loop != null and loop.root != null) else null
	var expected_hash := ""
	if CHUNK_VALIDATOR_SCRIPT.PairMatrix.has_raw_library_files(lib):
		expected_hash = CHUNK_VALIDATOR_SCRIPT.compute_library_hash(lib, tuning_node)
	var pairs: ChunkPairValidator.PairMatrix = CHUNK_VALIDATOR_SCRIPT.PairMatrix.load_json(CHUNK_PAIRS_PATH, lib, expected_hash)
	if pairs == null:
		return
	var director := CHUNK_DIRECTOR_SCRIPT.new()
	director.setup(lib, pairs, tuning_node)
	director.reset(-1)
	_run_director = director

	var mgr := CHUNK_MANAGER_SCRIPT.new()
	mgr.name = "ChunkManager"
	_arena.add_child(mgr)
	if not mgr.setup(director, pairs, lib):
		mgr.queue_free()
		return
	mgr.set_follow_target(_player)
	_chunk_manager = mgr


# --------------------------------------------------------------------------- batching

func _is_animated_visual(mesh_instance: MeshInstance3D) -> bool:
	var current: Node = mesh_instance
	while current != null and current != _arena:
		if current == _fan_pivot or current == _front_door or current == _bedroom_door or current == _escape_barricade:
			return true
		if _curtain_pivots.has(current) or _tree_canopies.has(current):
			return true
		current = current.get_parent()
	return false


func _batch_static_boxes() -> void:
	# Merge fixed box visuals into spatially bounded MultiMeshes (a handful of draw calls).
	# Collision shapes stay on their StaticBody3D hosts; animated door/fan/curtain/tree
	# meshes are excluded so their transforms stay independent.
	var grouped_transforms: Dictionary = {}
	var grouped_materials: Dictionary = {}
	var box_meshes: Array[MeshInstance3D] = []
	var stack: Array[Node] = [_arena]
	while not stack.is_empty():
		var current: Node = stack.pop_back()
		for child in current.get_children():
			stack.append(child)
			if not (child is MeshInstance3D):
				continue
			var mesh_instance := child as MeshInstance3D
			if not (mesh_instance.mesh is BoxMesh) or _is_animated_visual(mesh_instance):
				continue
			var material := mesh_instance.material_override as Material
			if material == null:
				continue
			var world_z := mesh_instance.global_position.z
			var zone := "home"
			if world_z <= -74.0:
				zone = "avenue"
			elif world_z <= -46.0:
				zone = "connector"
			elif world_z <= -14.0:
				zone = "court"
			var key := "%s_%s" % [str(material.get_instance_id()), zone]
			if not grouped_transforms.has(key):
				grouped_transforms[key] = []
				grouped_materials[key] = material
			var local_transform := _arena.global_transform.affine_inverse() * mesh_instance.global_transform
			var box := mesh_instance.mesh as BoxMesh
			local_transform.basis = local_transform.basis * Basis.from_scale(box.size)
			(grouped_transforms[key] as Array).append(local_transform)
			box_meshes.append(mesh_instance)
	for key in grouped_transforms.keys():
		var transforms: Array = grouped_transforms[key]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		var unit_box := BoxMesh.new()
		unit_box.size = Vector3.ONE
		multi.mesh = unit_box
		multi.instance_count = transforms.size()
		for index in range(transforms.size()):
			multi.set_instance_transform(index, transforms[index])
		var batch := MultiMeshInstance3D.new()
		batch.name = "StaticBoxBatch_%s" % str(key)
		batch.multimesh = multi
		batch.material_override = grouped_materials[key] as Material
		_arena.add_child(batch)
	for old_mesh in box_meshes:
		if is_instance_valid(old_mesh):
			old_mesh.queue_free()
	print("ACT1_LAB: %d static box visuals batched into %d MultiMeshes." % [box_meshes.size(), grouped_transforms.size()])


# --------------------------------------------------------------------------- HUD

func _build_hud() -> void:
	var root: Node = _subviewport.get_parent().get_parent()
	if root == null:
		return
	var layer := CanvasLayer.new()
	layer.name = "Act1HUDLayer"
	layer.layer = 8
	root.add_child(layer)
	var control := Control.new()
	control.name = "Act1HUD"
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.set_script(HUD_SCRIPT)
	layer.add_child(control)
	_hud = control
	var touch := root.get_node_or_null("TouchInput")
	if touch != null:
		control.call("bind_touch_input", touch)
	var mouse_look := Node.new()
	mouse_look.name = "Act1MouseLook"
	mouse_look.set_script(MOUSE_LOOK_SCRIPT)
	root.add_child(mouse_look)
	mouse_look.call("bind_camera_rig", _camera_rig)
	control.call("set_stage", "HAMAD'S HOME  /  BEFORE DAWN", "Leave your bedroom and explore the house.")
