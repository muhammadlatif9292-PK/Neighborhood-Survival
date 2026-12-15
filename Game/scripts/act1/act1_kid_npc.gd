class_name Act1KidNPC
extends CharacterBody3D

## Architecture:
## Hilarious, mildly infected neighborhood Kid NPC holding the bottle of Machine Oil.
## Registered in groups "infected_kid", "protected_kid", and "protected_cameo" so
## zombies completely ignore the Kid and Hamad's strikes can never harm them.
##
## Mobile-First Interaction:
## Uses a single lightweight Area3D proximity trigger instead of per-frame raycasts.
## The Kid playfully dodges away twice with cheeky banter before handing over the
## Machine Oil bottle on the third interaction (or immediately if Hamad already holds
## the jammed revolver and presses Interact while inside the trigger).

signal banter_spoken(line: String)
signal oil_handed_over(player: Node3D)
signal player_proximity_changed(in_range: bool)

const EVASION_HOPS_REQUIRED: int = 2
const INTERACT_RADIUS_M: float = 2.35
const HOP_SPEED_MPS: float = 4.6

const BANTER_LINES: Array[String] = [
	"Hehe! No way, big bro — this shiny oil bottle is MY treasure!",
	"Too slow! Even those grumpy zombies walk faster — and they don't even look at me!",
	"Okay, okay! Fine, take the slippery juice! Fix that rusty clicker already!",
]

var _evasion_count: int = 0
var _oil_given: bool = false
var _player_in_range: Node3D = null
var _hop_target: Vector3 = Vector3.ZERO
var _is_hopping: bool = false

var _interact_area: Area3D = null
var _visual_root: Node3D = null
var _oil_bottle_mesh: Node3D = null


func _ready() -> void:
	add_to_group("infected_kid")
	add_to_group("protected_kid")
	add_to_group("protected_cameo")
	_build_procedural_kid()
	_build_interact_area()


func has_oil() -> bool:
	return not _oil_given


func is_player_in_range() -> bool:
	return is_instance_valid(_player_in_range)


func try_interact(player: Node3D, player_has_jammed_revolver: bool) -> bool:
	if _oil_given or not is_instance_valid(player):
		return false

	var dist: float = global_position.distance_to(player.global_position)
	if dist > INTERACT_RADIUS_M + 0.65:
		return false

	if not player_has_jammed_revolver:
		banter_spoken.emit("Whoa, look at that rusty revolver on the ground! Grab it first — I'm keeping my oil!")
		return false

	if _evasion_count < EVASION_HOPS_REQUIRED:
		var line_idx: int = mini(_evasion_count, BANTER_LINES.size() - 2)
		banter_spoken.emit(BANTER_LINES[line_idx])
		_evasion_count += 1
		_start_playful_evasion_hop(player.global_position)
		return false

	_oil_given = true
	if is_instance_valid(_oil_bottle_mesh):
		_oil_bottle_mesh.visible = false
	banter_spoken.emit(BANTER_LINES[2])
	oil_handed_over.emit(player)
	return true


func _physics_process(delta: float) -> void:
	if _visual_root != null:
		var t: float = float(Time.get_ticks_msec()) * 0.008
		var bounce: float = absf(sin(t)) * (0.14 if _is_hopping else 0.05)
		_visual_root.position.y = bounce
		_visual_root.rotation.z = sin(t * 0.7) * 0.06

	if _is_hopping:
		var to_hop: Vector3 = _hop_target - global_position
		to_hop.y = 0.0
		if to_hop.length() <= 0.35:
			_is_hopping = false
			velocity = Vector3.ZERO
		else:
			var dir: Vector3 = to_hop.normalized()
			velocity = Vector3(dir.x * HOP_SPEED_MPS, 0.0, dir.z * HOP_SPEED_MPS)
			rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(1.0, delta * 9.0))
			move_and_slide()
			position.x = clampf(position.x, -3.8, 3.8)
			position.z = clampf(position.z, -18.0, -4.0)


func _start_playful_evasion_hop(player_pos: Vector3) -> void:
	var away := global_position - player_pos
	away.y = 0.0
	if away.length_squared() < 0.01:
		away = Vector3(1.0, 0.0, -1.0)
	away = away.normalized()

	var lateral := Vector3(-away.z, 0.0, away.x) * (1.0 if (_evasion_count % 2 == 0) else -1.0)
	var candidate := global_position + (away * 2.8 + lateral * 2.2)
	candidate.x = clampf(candidate.x, -3.6, 3.6)
	candidate.z = clampf(candidate.z, -17.5, -5.5)
	_hop_target = candidate
	_is_hopping = true


func _build_interact_area() -> void:
	_interact_area = Area3D.new()
	_interact_area.name = "KidInteractArea"
	_interact_area.monitoring = true
	_interact_area.monitorable = false

	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = INTERACT_RADIUS_M
	shape.shape = sphere
	shape.position = Vector3(0.0, 0.7, 0.0)
	_interact_area.add_child(shape)

	_interact_area.body_entered.connect(_on_body_entered)
	_interact_area.body_exited.connect(_on_body_exited)
	add_child(_interact_area)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_in_range = body
		player_proximity_changed.emit(true)
		if not _oil_given and _evasion_count == 0:
			banter_spoken.emit("Psst! Hey big bro! The zombies don't even see me — wanna trade for my shiny oil?")


func _on_body_exited(body: Node3D) -> void:
	if body == _player_in_range:
		_player_in_range = null
		player_proximity_changed.emit(false)


func _build_procedural_kid() -> void:
	var col := CollisionShape3D.new()
	col.name = "KidCollider"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.15
	col.shape = cap
	col.position = Vector3(0.0, 0.58, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	_visual_root.name = "KidVisual"
	add_child(_visual_root)

	var hoodie_mat := StandardMaterial3D.new()
	hoodie_mat.albedo_color = Color(0.86, 0.56, 0.16)
	hoodie_mat.roughness = 0.82

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.66, 0.72, 0.54) # Mildly infected pale tint
	skin_mat.roughness = 0.75

	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.18, 0.42, 0.68)
	cap_mat.roughness = 0.78

	var oil_mat := StandardMaterial3D.new()
	oil_mat.albedo_color = Color(0.95, 0.74, 0.18)
	oil_mat.metallic = 0.55
	oil_mat.roughness = 0.24
	oil_mat.emission_enabled = true
	oil_mat.emission = Color(0.85, 0.58, 0.12)
	oil_mat.emission_energy_multiplier = 0.55

	# Small energetic body
	var torso := MeshInstance3D.new()
	var torso_mesh := BoxMesh.new()
	torso_mesh.size = Vector3(0.38, 0.48, 0.26)
	torso.mesh = torso_mesh
	torso.material_override = hoodie_mat
	torso.position = Vector3(0.0, 0.68, 0.0)
	_visual_root.add_child(torso)

	var head := MeshInstance3D.new()
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.28, 0.28, 0.28)
	head.mesh = head_mesh
	head.material_override = skin_mat
	head.position = Vector3(0.0, 1.08, 0.0)
	_visual_root.add_child(head)

	var hat := MeshInstance3D.new()
	var hat_mesh := BoxMesh.new()
	hat_mesh.size = Vector3(0.32, 0.10, 0.34)
	hat.mesh = hat_mesh
	hat.material_override = cap_mat
	hat.position = Vector3(0.0, 1.24, -0.02)
	_visual_root.add_child(hat)

	# Held Machine Oil bottle
	_oil_bottle_mesh = Node3D.new()
	_oil_bottle_mesh.name = "MachineOilBottle"
	_oil_bottle_mesh.position = Vector3(0.28, 0.80, -0.18)
	_visual_root.add_child(_oil_bottle_mesh)

	var bottle := MeshInstance3D.new()
	var bottle_cyl := CylinderMesh.new()
	bottle_cyl.top_radius = 0.055
	bottle_cyl.bottom_radius = 0.075
	bottle_cyl.height = 0.24
	bottle.mesh = bottle_cyl
	bottle.material_override = oil_mat
	_oil_bottle_mesh.add_child(bottle)

	var spout := MeshInstance3D.new()
	var spout_cyl := CylinderMesh.new()
	spout_cyl.top_radius = 0.012
	spout_cyl.bottom_radius = 0.032
	spout_cyl.height = 0.12
	spout.mesh = spout_cyl
	spout.material_override = oil_mat
	spout.position = Vector3(0.0, 0.16, 0.0)
	_oil_bottle_mesh.add_child(spout)


func _exit_tree() -> void:
	if is_instance_valid(_interact_area):
		if _interact_area.body_entered.is_connected(_on_body_entered):
			_interact_area.body_entered.disconnect(_on_body_entered)
		if _interact_area.body_exited.is_connected(_on_body_exited):
			_interact_area.body_exited.disconnect(_on_body_exited)
	_player_in_range = null
