class_name Act1CharacterVisual
extends Node3D

## Procedural humanoid rig used for Hamad and the first infected adult.
## Hierarchy-only animation (no skeleton import) so it stays inside the greybox asset
## guard and costs ~25 MeshInstance3D per character. The rig faces -Z like Player and is
## driven by the parent's real velocity and Player.get_locomotion_state(); it never
## writes to the parent. When the cleared CC0 rig path is approved for Game/ (see the
## TASK_006 report), this node is the slot that gets replaced.

enum Style { HAMAD, INFECTED_ADULT }

const HIP_HEIGHT := 0.92
const THIGH := 0.42
const SHIN := 0.42
const ANKLE_HEIGHT := 0.08

@export var style: Style = Style.HAMAD

var _body: CharacterBody3D = null
var _player: Player = null
var _palette: Array[StandardMaterial3D] = []
var _threatening: bool = false
var _phase: float = 0.0
var _time: float = 0.0
var _landing_dip: float = 0.0
var _smoothed_speed: float = 0.0

var _rig: Node3D = null
var _pelvis: Node3D = null
var _torso: Node3D = null
var _head: Node3D = null
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _debug_pose: Dictionary = {}


func _ready() -> void:
	_body = get_parent() as CharacterBody3D
	_player = get_parent() as Player
	if _player != null:
		_player.landed.connect(_on_player_landed)
	if _palette.size() < 7:
		_palette = _default_palette()
	_build_character()


func set_threatening(value: bool) -> void:
	_threatening = value


func set_shared_palette(palette: Array[StandardMaterial3D]) -> void:
	_palette.clear()
	_palette.append_array(palette)
	if _rig != null:
		push_warning("Act1CharacterVisual palette changed after the rig was built; ignored.")


func get_debug_pose() -> Dictionary:
	return _debug_pose.duplicate()


func get_lowest_sole_y() -> float:
	# World Y of the lowest foot sole point; used to verify ground contact.
	var lowest := INF
	for foot in _feet:
		var sole := foot.global_transform * Vector3(0.0, -0.08, -0.06)
		var heel := foot.global_transform * Vector3(0.0, -0.08, 0.07)
		lowest = minf(lowest, minf(sole.y, heel.y))
	return lowest


func get_head_top_y() -> float:
	return _head.global_position.y + 0.13 if _head != null else 0.0


func _on_player_landed(impact_speed: float) -> void:
	_landing_dip = clampf(impact_speed * 0.02, 0.04, 0.22)


func _process(delta: float) -> void:
	if _rig == null:
		return
	_time += delta
	var speed := 0.0
	var lateral := 0.0
	if _body != null:
		var flat := Vector3(_body.velocity.x, 0.0, _body.velocity.z)
		speed = flat.length()
		lateral = flat.dot(_body.global_transform.basis.x)
	_smoothed_speed = lerpf(_smoothed_speed, speed, clampf(delta * 10.0, 0.0, 1.0))
	var state := _player.get_locomotion_state() if _player != null else Player.LocomotionState.IDLE
	var infected := style == Style.INFECTED_ADULT
	var walk_ratio := clampf(_smoothed_speed / 3.2, 0.0, 1.0)
	var run_ratio := clampf((_smoothed_speed - 3.2) / 4.0, 0.0, 1.0)
	var cadence := clampf(_smoothed_speed / 1.65, 0.0, 3.3)
	if infected:
		cadence = clampf(_smoothed_speed / 1.5, 0.0, 1.5)
	_phase = fposmod(_phase + delta * cadence * TAU, TAU * 64.0)

	var amp := 0.42 * walk_ratio + 0.16 * run_ratio
	var flex_amp := 0.50 * walk_ratio + 0.60 * run_ratio
	if infected:
		amp = 0.40 * walk_ratio
		flex_amp = 0.30 * walk_ratio
	var theta: Array[float] = [sin(_phase) * amp, -sin(_phase) * amp]
	var flex: Array[float] = [maxf(0.0, cos(_phase)) * flex_amp, maxf(0.0, -cos(_phase)) * flex_amp]
	if infected:
		theta[0] *= 0.65  # dragging left leg
		flex[0] *= 0.5
	var arm_swing: Array[float] = [-theta[0] * 0.85, -theta[1] * 0.85]
	var elbow: Array[float] = [0.18 + walk_ratio * 0.25 + run_ratio * 0.55, 0.18 + walk_ratio * 0.25 + run_ratio * 0.55]
	var torso_pitch := -(0.04 + walk_ratio * 0.06 + run_ratio * 0.16)
	var torso_twist := sin(_phase) * 0.10 * (walk_ratio + run_ratio * 0.4)
	var rig_roll := 0.0
	var rig_pitch := 0.0
	var crouch := 0.0
	var head_pitch := 0.0
	var head_roll := 0.0
	var breathe := sin(_time * 1.7) * (1.0 - walk_ratio)

	if infected:
		torso_pitch = -0.24 - walk_ratio * 0.10
		torso_twist = sin(_phase) * 0.18
		rig_roll = sin(_phase) * 0.07
		head_pitch = -0.22
		head_roll = 0.2
		arm_swing[0] = 0.05 + breathe * 0.05
		elbow[0] = 0.25
		arm_swing[1] = 0.45 + walk_ratio * 0.45
		elbow[1] = 0.55
		if _threatening:
			arm_swing[1] = 1.35
			arm_swing[0] = 1.1
			elbow[0] = 0.35
			elbow[1] = 0.25
			head_pitch = -0.05
	else:
		match state:
			Player.LocomotionState.AIRBORNE:
				theta = [0.55, -0.20]
				flex = [0.30, 0.75]
				arm_swing = [0.9, 0.9]
				elbow = [0.5, 0.5]
				torso_pitch = -0.12
			Player.LocomotionState.VAULTING:
				theta = [0.95, 0.75]
				flex = [0.9, 0.9]
				arm_swing = [1.2, 1.2]
				torso_pitch = -0.35
			Player.LocomotionState.SLIDING:
				theta = [1.25, 1.1]
				flex = [0.15, 0.25]
				arm_swing = [-0.6, -0.6]
				elbow = [0.25, 0.25]
				torso_pitch = 0.55
				rig_pitch = 0.12
				crouch = 0.40
			Player.LocomotionState.DODGING:
				rig_roll = clampf(-lateral * 0.07, -0.55, 0.55)
				theta = [0.5, -0.4]
				flex = [0.5, 0.5]
				torso_pitch = -0.12
			Player.LocomotionState.STAGGERED:
				torso_pitch = 0.38
				arm_swing = [0.7, 0.9]
				elbow = [0.3, 0.3]
				theta = [0.15, -0.12]
				flex = [0.3, 0.2]
				head_pitch = 0.25
	crouch += _landing_dip
	_landing_dip = move_toward(_landing_dip, 0.0, delta * 0.9)

	# Pose application.
	for i in range(2):
		_legs[i].rotation.x = theta[i]
		_knees[i].rotation.x = -flex[i]
		_feet[i].rotation.x = (theta[i] - flex[i]) * -0.85
		_arms[i].rotation.x = arm_swing[i]
		_elbows[i].rotation.x = elbow[i]
	_torso.rotation = Vector3(torso_pitch + breathe * 0.012, torso_twist, 0.0)
	_head.rotation = Vector3(head_pitch - torso_pitch * 0.5 + breathe * 0.01, -torso_twist * 0.6, head_roll)
	_rig.rotation = Vector3(rig_pitch, 0.0, rig_roll)

	# Keep the lowest foot planted on the ground: compute ankle heights analytically.
	var lowest_ankle := INF
	for i in range(2):
		var ankle_y := HIP_HEIGHT - (THIGH * cos(theta[i]) + SHIN * cos(theta[i] - flex[i]))
		lowest_ankle = minf(lowest_ankle, ankle_y)
	var plant := ANKLE_HEIGHT - lowest_ankle
	_rig.position.y = clampf(plant, -0.22, 0.02) - crouch
	_debug_pose = {
		"leg_l": theta[0], "leg_r": theta[1], "arm_l": arm_swing[0], "arm_r": arm_swing[1],
		"torso_pitch": torso_pitch, "rig_y": _rig.position.y, "speed": _smoothed_speed,
		"state": int(state), "threatening": _threatening,
	}


var _head_mesh: MeshInstance3D = null
var _torso_meshes: Array[MeshInstance3D] = []
var _arm_meshes: Array[MeshInstance3D] = []
var _head_mat: StandardMaterial3D = null
var _torso_mat: StandardMaterial3D = null
var _arms_mat: StandardMaterial3D = null
var _lower_mat: StandardMaterial3D = null
var _cam_dist_m: float = 5.0
var _cam_dist_override_m: float = -1.0
var _fade_head_alpha: float = 1.0
var _fade_torso_alpha: float = 1.0
var _fade_arm_alpha: float = 1.0

# --------------------------------------------------------------------------- build

func _default_palette() -> Array[StandardMaterial3D]:
	var palette: Array[StandardMaterial3D] = []
	var colors: Array[Color] = [
		Color(0.55, 0.36, 0.26), Color(0.16, 0.27, 0.34), Color(0.10, 0.13, 0.17), Color(0.05, 0.055, 0.06),
		Color(0.03, 0.025, 0.022), Color(0.03, 0.02, 0.02), Color(0.03, 0.02, 0.02)]
	if style == Style.INFECTED_ADULT:
		colors[0] = Color(0.36, 0.43, 0.37)
		colors[1] = Color(0.27, 0.26, 0.20)
	for color in colors:
		palette.append(_material(color))
	return palette


func _build_character() -> void:
	var skin_col := _palette[0].albedo_color
	var shirt_col := _palette[1].albedo_color
	var pants_col := _palette[2].albedo_color
	var shoes_col := _palette[3].albedo_color
	var hair_col := _palette[4].albedo_color
	var detail_col := _palette[5].albedo_color
	var eyes_col := _palette[6].albedo_color

	_head_mat = _group_material()
	_torso_mat = _group_material()
	_arms_mat = _group_material()
	_lower_mat = _group_material()

	_rig = Node3D.new()
	_rig.name = "Rig"
	add_child(_rig)
	_pelvis = Node3D.new()
	_pelvis.name = "Pelvis"
	_pelvis.position = Vector3(0.0, HIP_HEIGHT, 0.0)
	_rig.add_child(_pelvis)
	_add_merged_mesh(_pelvis, "PelvisMesh", _lower_mat, [
		_part(_capsule_prim(0.16, 0.30), Vector3(0.0, 0.02, 0.0), Vector3(1.12, 1.0, 0.82), pants_col)
	])

	_torso = Node3D.new()
	_torso.name = "Torso"
	_torso.position = Vector3(0.0, 0.0, 0.0)
	_pelvis.add_child(_torso)
	var torso_parts: Array[Dictionary] = [
		_part(_capsule_prim(0.19, 0.64), Vector3(0.0, 0.30, 0.0), Vector3(1.10, 1.0, 0.74), shirt_col),
	]
	if style == Style.INFECTED_ADULT:
		torso_parts.append(_part(_box_prim(Vector3(0.20, 0.30, 0.04)), Vector3(0.05, 0.28, -0.135), Vector3.ONE, detail_col))
	_torso_meshes.append(_add_merged_mesh(_torso, "TorsoMesh", _torso_mat, torso_parts))
	_torso_meshes.append(_add_merged_mesh(_torso, "NeckMesh", _torso_mat, [
		_part(_capsule_prim(0.05, 0.14), Vector3(0.0, 0.62, 0.0), Vector3.ONE, skin_col),
	]))

	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, 0.70, 0.0)
	_torso.add_child(_head)
	_head_mesh = _add_merged_mesh(_head, "HeadMesh", _head_mat, [
		_part(_sphere_prim(0.13), Vector3(0.0, 0.07, 0.0), Vector3(0.92, 1.08, 1.0), skin_col),
		_part(_sphere_prim(0.135), Vector3(0.0, 0.11, 0.015), Vector3(0.95, 0.72, 1.0), hair_col),
		_part(_sphere_prim(0.02), Vector3(-0.045, 0.09, -0.118), Vector3.ONE, eyes_col),
		_part(_sphere_prim(0.02), Vector3(0.045, 0.09, -0.118), Vector3.ONE, eyes_col),
		_part(_sphere_prim(0.025), Vector3(0.0, 0.055, -0.13), Vector3.ONE, skin_col),
	])

	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "ArmL" if side < 0.0 else "ArmR"
		arm.position = Vector3(side * 0.245, 0.56, 0.0)
		_torso.add_child(arm)
		_arm_meshes.append(_add_merged_mesh(arm, "UpperArm", _arms_mat, [
			_part(_capsule_prim(0.056, 0.31), Vector3(0.0, -0.15, 0.0), Vector3.ONE, shirt_col)
		]))
		var elbow := Node3D.new()
		elbow.name = "Elbow"
		elbow.position = Vector3(0.0, -0.30, 0.0)
		arm.add_child(elbow)
		_arm_meshes.append(_add_merged_mesh(elbow, "Forearm", _arms_mat, [
			_part(_capsule_prim(0.048, 0.29), Vector3(0.0, -0.14, 0.0), Vector3.ONE, skin_col),
		]))
		_arm_meshes.append(_add_merged_mesh(elbow, "Hand", _arms_mat, [
			_part(_sphere_prim(0.052), Vector3(0.0, -0.30, 0.0), Vector3.ONE, skin_col),
		]))
		_arms.append(arm)
		_elbows.append(elbow)

		var leg := Node3D.new()
		leg.name = "LegL" if side < 0.0 else "LegR"
		leg.position = Vector3(side * 0.10, -0.01, 0.0)
		_pelvis.add_child(leg)
		_add_merged_mesh(leg, "Thigh", _lower_mat, [
			_part(_capsule_prim(0.086, 0.44), Vector3(0.0, -THIGH * 0.5, 0.0), Vector3.ONE, pants_col)
		])
		var knee := Node3D.new()
		knee.name = "Knee"
		knee.position = Vector3(0.0, -THIGH, 0.0)
		leg.add_child(knee)
		_add_merged_mesh(knee, "Shin", _lower_mat, [
			_part(_capsule_prim(0.066, 0.44), Vector3(0.0, -SHIN * 0.5, 0.0), Vector3.ONE, pants_col)
		])
		var foot := Node3D.new()
		foot.name = "Foot"
		foot.position = Vector3(0.0, -SHIN, 0.0)
		knee.add_child(foot)
		_add_merged_mesh(foot, "Shoe", _lower_mat, [
			_part(_box_prim(Vector3(0.11, 0.08, 0.27)), Vector3(0.0, -0.04, -0.06), Vector3.ONE, shoes_col)
		])
		_legs.append(leg)
		_knees.append(knee)
		_feet.append(foot)
	_debug_pose = {"state": 0}


func _physics_process(_delta: float) -> void:
	if style != Style.HAMAD:
		return
	var dist := _cam_dist_override_m
	if dist < 0.0:
		dist = 5.0
		if is_inside_tree() and get_viewport() != null:
			var cam := get_viewport().get_camera_3d()
			if cam != null:
				var eye_pos := global_position + Vector3(0.0, 1.50, 0.0)
				dist = cam.global_position.distance_to(eye_pos)
	update_silhouette_fade(dist)
	# Hard recovery: never allow head or body meshes to stay latched hidden outside close-up range.
	if _cam_dist_m > 1.80:
		if _head_mesh != null:
			_head_mesh.visible = true
		for torso_mesh in _torso_meshes:
			if torso_mesh != null:
				torso_mesh.visible = true
		for arm_mesh in _arm_meshes:
			if arm_mesh != null:
				arm_mesh.visible = true


func set_cam_dist_override_for_test(dist_m: float) -> void:
	_cam_dist_override_m = dist_m
	if dist_m >= 0.0:
		update_silhouette_fade(dist_m)


func update_silhouette_fade(cam_dist_m: float) -> void:
	_cam_dist_m = cam_dist_m
	if style != Style.HAMAD:
		return
	_fade_head_alpha = _band_alpha(cam_dist_m, 1.35, 1.65)
	_fade_torso_alpha = _band_alpha(cam_dist_m, 1.05, 1.35)
	_fade_arm_alpha = _band_alpha(cam_dist_m, 0.85, 1.05)
	_apply_part_fade(_head_mesh, _head_mat, _fade_head_alpha)
	for torso_mesh in _torso_meshes:
		_apply_part_fade(torso_mesh, _torso_mat, _fade_torso_alpha)
	for arm_mesh in _arm_meshes:
		_apply_part_fade(arm_mesh, _arms_mat, _fade_arm_alpha)


func get_fade_state_for_test() -> Dictionary:
	return {
		"cam_dist_m": _cam_dist_m,
		"head_alpha": _fade_head_alpha,
		"torso_alpha": _fade_torso_alpha,
		"arm_alpha": _fade_arm_alpha,
		"head_visible": _head_mesh != null and _head_mesh.visible,
		"torso_visible": not _torso_meshes.is_empty() and _torso_meshes[0].visible,
		"arms_visible": not _arm_meshes.is_empty() and _arm_meshes[0].visible,
		"legs_visible": not _legs.is_empty() and _legs[0].visible,
	}


func _band_alpha(dist_m: float, zero_at: float, full_at: float) -> float:
	if dist_m > 1.80 or dist_m >= full_at:
		return 1.0
	if dist_m <= zero_at:
		return 0.0
	return clampf((dist_m - zero_at) / maxf(0.001, full_at - zero_at), 0.0, 1.0)


func _apply_part_fade(mesh_inst: MeshInstance3D, mat: StandardMaterial3D, alpha: float) -> void:
	if mesh_inst == null:
		return
	mesh_inst.visible = alpha > 0.01
	if mat != null:
		if alpha >= 0.99:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
		elif alpha <= 0.01:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			mat.albedo_color = Color(1.0, 1.0, 1.0, 0.0)
		else:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(1.0, 1.0, 1.0, alpha)


func _part(prim: PrimitiveMesh, pos: Vector3, scale_val: Vector3, color: Color) -> Dictionary:
	return {"prim": prim, "pos": pos, "scale": scale_val, "color": color}


func _capsule_prim(radius: float, height: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = maxf(height, radius * 2.0)
	c.radial_segments = 10
	c.rings = 3
	return c


func _sphere_prim(radius: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 10
	s.rings = 5
	return s


func _box_prim(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _add_merged_mesh(parent: Node3D, node_name: String, material: StandardMaterial3D, parts: Array[Dictionary]) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for entry in parts:
		var prim: PrimitiveMesh = entry["prim"]
		var pos: Vector3 = entry["pos"]
		var sc: Vector3 = entry["scale"]
		var col: Color = entry["color"]
		var xform := Transform3D(Basis.from_scale(sc), pos)
		var inv_scale := Vector3(1.0 / maxf(sc.x, 0.001), 1.0 / maxf(sc.y, 0.001), 1.0 / maxf(sc.z, 0.001))
		var n_xform := Basis.from_scale(inv_scale)
		var arrays := prim.get_mesh_arrays()
		var verts := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var norms := arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
		var indices := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
		st.set_color(col)
		if indices.is_empty():
			for vi in range(verts.size()):
				st.set_normal((n_xform * norms[vi]).normalized())
				st.add_vertex(xform * verts[vi])
		else:
			for idx in indices:
				st.set_normal((n_xform * norms[idx]).normalized())
				st.add_vertex(xform * verts[idx])
	st.index()
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = st.commit()
	mi.material_override = material
	parent.add_child(mi)
	return mi


func _group_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.9
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return material


func _material(albedo: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = albedo
	material.roughness = 0.9
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return material
