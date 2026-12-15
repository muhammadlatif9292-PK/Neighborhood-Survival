class_name CombatDummy
extends CharacterBody3D

enum Role {
	HOSTILE_AGENT,
	PROTECTED_CAMEO,
	PROTECTED_ALLY,
	NEUTRAL,
	UNTAGGED,
}

const ROLE_COLORS: Dictionary = {
	Role.HOSTILE_AGENT: Color(0.85, 0.20, 0.20, 1.0),
	Role.PROTECTED_CAMEO: Color(0.20, 0.75, 0.90, 1.0),
	Role.PROTECTED_ALLY: Color(0.20, 0.80, 0.35, 1.0),
	Role.NEUTRAL: Color(0.75, 0.75, 0.75, 1.0),
	Role.UNTAGGED: Color(0.55, 0.45, 0.65, 1.0),
}

var _configured: bool = false
var _role: int = Role.UNTAGGED
var _entity_id: StringName = &""
var _safety_tag: SafetyEntityTag = null
var _combat_target: CombatTarget = null
var _agent: DummyThreatAgent = null


func configure(role: int, entity_id: StringName) -> void:
	if _configured:
		return
	_configured = true
	_role = role
	_entity_id = entity_id

	# Layer 4 (bit value 8) for combat dummy; mask layer 1 (world only).
	collision_layer = 8
	collision_mask = 1

	_configure_geometry(role)
	_configure_safety_tag(role, entity_id)
	_configure_combat_target(role)
	_configure_agent(role)


func get_agent() -> DummyThreatAgent:
	if _agent != null and is_instance_valid(_agent):
		return _agent
	return null


func get_combat_target() -> CombatTarget:
	if _combat_target != null and is_instance_valid(_combat_target):
		return _combat_target
	return null


func get_safety_tag() -> SafetyEntityTag:
	if _safety_tag != null and is_instance_valid(_safety_tag):
		return _safety_tag
	return null


func get_role() -> int:
	return _role


func get_entity_id() -> StringName:
	return _entity_id


func is_configured() -> bool:
	return _configured


func _configure_geometry(role: int) -> void:
	var min_dim: float = CombatTuning.f("dummy.min_collider_dim_m")
	var width: float = maxf(CombatTuning.f("dummy.width_m"), min_dim)
	var raw_height: float = (
		CombatTuning.f("dummy.cameo_height_m")
		if role == Role.PROTECTED_CAMEO
		else CombatTuning.f("dummy.hostile_height_m")
	)
	var height: float = maxf(raw_height, min_dim)
	var dims := Vector3(width, height, width)
	var half_y := Vector3(0.0, height * 0.5, 0.0)

	var col: CollisionShape3D = get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col == null:
		col = CollisionShape3D.new()
		col.name = "CollisionShape3D"
		add_child(col)
	var box_shape := BoxShape3D.new()
	box_shape.size = dims
	col.shape = box_shape
	col.position = half_y

	var visual: MeshInstance3D = get_node_or_null("Visual") as MeshInstance3D
	if visual == null:
		visual = MeshInstance3D.new()
		visual.name = "Visual"
		add_child(visual)
	var box_mesh := BoxMesh.new()
	box_mesh.size = dims
	visual.mesh = box_mesh
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.position = half_y
	var mat := StandardMaterial3D.new()
	mat.albedo_color = ROLE_COLORS.get(role, Color(0.75, 0.75, 0.75, 1.0))
	visual.material_override = mat


func _configure_safety_tag(role: int, entity_id: StringName) -> void:
	var existing: Node = get_node_or_null("SafetyTag")
	if role == Role.UNTAGGED:
		if existing != null and is_instance_valid(existing):
			remove_child(existing)
			existing.free()
		_safety_tag = null
		return

	var tag: SafetyEntityTag = existing as SafetyEntityTag
	if tag == null:
		if existing != null and is_instance_valid(existing):
			remove_child(existing)
			existing.free()
		tag = SafetyEntityTag.new()
		tag.name = "SafetyTag"
		add_child(tag)

	tag.entity_id = entity_id
	match role:
		Role.HOSTILE_AGENT:
			tag.faction = SafetyTypes.Faction.HOSTILE
			tag.fear_enabled = false
		Role.PROTECTED_CAMEO:
			tag.faction = SafetyTypes.Faction.PROTECTED_CAMEO
			tag.fear_enabled = true
		Role.PROTECTED_ALLY:
			tag.faction = SafetyTypes.Faction.PROTECTED_ALLY
			tag.fear_enabled = false
		Role.NEUTRAL:
			tag.faction = SafetyTypes.Faction.NEUTRAL
			tag.fear_enabled = true
	_safety_tag = tag


func _configure_combat_target(role: int) -> void:
	var existing: Node = get_node_or_null("CombatTarget")
	var ct: CombatTarget = existing as CombatTarget
	if ct == null:
		if existing != null and is_instance_valid(existing):
			remove_child(existing)
			existing.free()
		ct = CombatTarget.new()
		ct.name = "CombatTarget"
		add_child(ct)

	var is_protected: bool = (role == Role.PROTECTED_CAMEO or role == Role.PROTECTED_ALLY)
	if is_protected:
		ct.max_hp = CombatTuning.f_global("combat_foundation.test_cameo_hp", 100.0)
	else:
		ct.max_hp = CombatTuning.f_global("combat_foundation.test_hostile_hp", 100.0)
	ct.reset()
	_combat_target = ct


func _configure_agent(role: int) -> void:
	var existing: Node = get_node_or_null("DummyThreatAgent")
	if role != Role.HOSTILE_AGENT:
		if existing != null and is_instance_valid(existing):
			remove_child(existing)
			existing.free()
		_agent = null
		return

	var ag: DummyThreatAgent = existing as DummyThreatAgent
	if ag == null:
		if existing != null and is_instance_valid(existing):
			remove_child(existing)
			existing.free()
		ag = DummyThreatAgent.new()
		ag.name = "DummyThreatAgent"
		add_child(ag)
	_agent = ag
