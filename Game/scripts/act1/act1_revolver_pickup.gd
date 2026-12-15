class_name Act1RustedRevolverPickup
extends Area3D

## Architecture:
## Mobile-friendly Area3D ground pickup for the old, rust-stiffened revolver
## placed near the Kid NPC on the ruined street.
## Uses a lightweight procedural 3D silhouette (no .tscn or binary media) with
## gentle bob/spin idle feedback and an Area3D trigger that emits `revolver_picked_up`.
## All signal connections are explicitly cleaned up in `_exit_tree()` to avoid leaks.

signal revolver_picked_up(player: Node3D)
signal player_in_pickup_range(in_range: bool)

const PICKUP_RADIUS_M: float = 1.85

var _collected: bool = false
var _player_inside: Node3D = null
var _visual_root: Node3D = null
var _spin_time_s: float = 0.0


func _ready() -> void:
	name = "Act1RustedRevolverPickup"
	monitoring = true
	monitorable = false
	_build_trigger_shape()
	_build_procedural_revolver()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func is_collected() -> bool:
	return _collected


func is_player_in_range() -> bool:
	return not _collected and is_instance_valid(_player_inside)


func try_collect(player: Node3D) -> bool:
	if _collected or not is_instance_valid(player):
		return false
	if global_position.distance_to(player.global_position) > PICKUP_RADIUS_M + 0.65:
		return false
	_collected = true
	monitoring = false
	_player_inside = null
	if is_instance_valid(_visual_root):
		_visual_root.visible = false
	player_in_pickup_range.emit(false)
	revolver_picked_up.emit(player)
	queue_free()
	return true


func _process(delta: float) -> void:
	if _collected or _visual_root == null:
		return
	_spin_time_s += delta
	_visual_root.rotation.y = _spin_time_s * 1.4
	_visual_root.position.y = 0.34 + sin(_spin_time_s * 3.0) * 0.06


func _on_body_entered(body: Node3D) -> void:
	if _collected:
		return
	if body.is_in_group("player"):
		_player_inside = body
		player_in_pickup_range.emit(true)


func _on_body_exited(body: Node3D) -> void:
	if body == _player_inside:
		_player_inside = null
		player_in_pickup_range.emit(false)


func _build_trigger_shape() -> void:
	var shape := CollisionShape3D.new()
	shape.name = "PickupSphere"
	var sphere := SphereShape3D.new()
	sphere.radius = PICKUP_RADIUS_M
	shape.shape = sphere
	shape.position = Vector3(0.0, 0.5, 0.0)
	add_child(shape)


func _build_procedural_revolver() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "RustedRevolverVisual"
	_visual_root.position = Vector3(0.0, 0.34, 0.0)
	add_child(_visual_root)

	var rust_mat := StandardMaterial3D.new()
	rust_mat.albedo_color = Color(0.42, 0.25, 0.16)
	rust_mat.roughness = 0.86
	rust_mat.metallic = 0.48
	rust_mat.emission_enabled = true
	rust_mat.emission = Color(0.55, 0.26, 0.10)
	rust_mat.emission_energy_multiplier = 0.45

	var grip_mat := StandardMaterial3D.new()
	grip_mat.albedo_color = Color(0.26, 0.16, 0.10)
	grip_mat.roughness = 0.90

	# Barrel
	var barrel := MeshInstance3D.new()
	var barrel_mesh := BoxMesh.new()
	barrel_mesh.size = Vector3(0.06, 0.07, 0.34)
	barrel.mesh = barrel_mesh
	barrel.material_override = rust_mat
	barrel.position = Vector3(0.0, 0.06, -0.14)
	_visual_root.add_child(barrel)

	# Seized cylinder drum
	var drum := MeshInstance3D.new()
	var drum_mesh := CylinderMesh.new()
	drum_mesh.top_radius = 0.055
	drum_mesh.bottom_radius = 0.055
	drum_mesh.height = 0.11
	drum.mesh = drum_mesh
	drum.material_override = rust_mat
	drum.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	drum.position = Vector3(0.0, 0.04, 0.04)
	_visual_root.add_child(drum)

	# Wooden grip
	var grip := MeshInstance3D.new()
	var grip_mesh := BoxMesh.new()
	grip_mesh.size = Vector3(0.06, 0.18, 0.08)
	grip.mesh = grip_mesh
	grip.material_override = grip_mat
	grip.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	grip.position = Vector3(0.0, -0.06, 0.13)
	_visual_root.add_child(grip)

	# Subtle ground marker ring
	var ring := MeshInstance3D.new()
	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 0.42
	ring_mesh.bottom_radius = 0.42
	ring_mesh.height = 0.02
	ring.mesh = ring_mesh
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.92, 0.62, 0.22, 0.45)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0.95, 0.65, 0.20)
	ring_mat.emission_energy_multiplier = 0.65
	ring.material_override = ring_mat
	ring.position = Vector3(0.0, 0.02, 0.0)
	add_child(ring)


func _exit_tree() -> void:
	if body_entered.is_connected(_on_body_entered):
		body_entered.disconnect(_on_body_entered)
	if body_exited.is_connected(_on_body_exited):
		body_exited.disconnect(_on_body_exited)
	_player_inside = null
