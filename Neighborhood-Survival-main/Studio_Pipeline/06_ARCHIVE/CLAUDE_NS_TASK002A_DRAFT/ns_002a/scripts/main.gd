extends Node3D
## Task 002a test level. Everything is built in code from primitives: no imported assets.
## Walls are at least 0.5 m thick so nothing tunnels at 11 m/s.

var player: Player
var rig: CameraRig
var touch: TouchInput
var logger: PerfLogger
var overlay: DebugOverlay
var swipe_test: SwipeTest

var _mats := {}


func _ready() -> void:
	Engine.max_fps = int(Tuning.f("system.default_max_fps", 30.0))
	if not OS.has_feature("mobile"):
		Input.emulate_touch_from_mouse = true      # mouse acts as a finger on desktop
	_build_environment()
	_build_level()
	_build_actors()
	_build_ui()


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.50, 0.55, 0.60)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.60, 0.63, 0.68)
	env.ambient_light_energy = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.50, 0.55, 0.60)
	env.fog_density = 0.016
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	sun.light_energy = 0.9
	sun.shadow_enabled = false                     # no real-time shadows on the Low preset
	add_child(sun)


func _build_level() -> void:
	var level := Node3D.new()
	level.name = "Level"
	add_child(level)
	_box(level, Vector3(0, -0.5, 0), Vector3(600, 1, 600), Color(0.30, 0.32, 0.30))
	# Road strip for the straight run test: 16 m wide, from z=+60 to z=-240, no collider.
	_box(level, Vector3(0, 0.02, -90), Vector3(16, 0.04, 300), Color(0.18, 0.18, 0.20), Vector3.ZERO, false)
	for i in 12:
		_box(level, Vector3(-9.0, 0.6, 40.0 - i * 25.0), Vector3(0.3, 1.2, 0.3), Color(0.9, 0.8, 0.2), Vector3.ZERO, false)
	# Jump test steps. Jump height is about 1.1 m with the default tuning: 1.0 passes, 1.4 does not.
	_box(level, Vector3(-4, 0.2, 40), Vector3(2, 0.4, 2), Color(0.6, 0.6, 0.65))
	_box(level, Vector3(-1, 0.4, 40), Vector3(2, 0.8, 2), Color(0.65, 0.6, 0.6))
	_box(level, Vector3(2, 0.5, 40), Vector3(2, 1.0, 2), Color(0.6, 0.65, 0.6))
	_box(level, Vector3(5, 0.7, 40), Vector3(2, 1.4, 2), Color(0.7, 0.55, 0.55))
	# Ramp, pillars (camera collision test), thick walls.
	_box(level, Vector3(0, 0.6, 20), Vector3(6, 0.4, 8), Color(0.55, 0.6, 0.7), Vector3(-12, 0, 0))
	for p in [Vector2(-6, 10), Vector2(6, 0), Vector2(-6, -12), Vector2(6, -24)]:
		_box(level, Vector3(p.x, 2.0, p.y), Vector3(1.2, 4.0, 1.2), Color(0.5, 0.5, 0.55))
	_box(level, Vector3(-12, 1.5, -10), Vector3(0.6, 3.0, 60), Color(0.45, 0.45, 0.5))
	_box(level, Vector3(12, 1.5, -10), Vector3(0.6, 3.0, 60), Color(0.45, 0.45, 0.5))
	_box(level, Vector3(0, 1.5, 62), Vector3(30, 3.0, 0.6), Color(0.45, 0.45, 0.5))


func _build_actors() -> void:
	player = (load("res://scenes/player.tscn") as PackedScene).instantiate() as Player
	player.position = Vector3(0.0, 1.0, 55.0)
	add_child(player)
	rig = CameraRig.new()
	rig.target = player
	add_child(rig)
	player.camera_rig = rig


func _build_ui() -> void:
	var touch_layer := CanvasLayer.new()
	touch_layer.layer = 10
	add_child(touch_layer)
	touch = TouchInput.new()
	touch_layer.add_child(touch)
	player.bind_input(touch)

	logger = PerfLogger.new()
	add_child(logger)
	logger.start()

	var test_layer := CanvasLayer.new()
	test_layer.layer = 15
	add_child(test_layer)
	swipe_test = SwipeTest.new()
	swipe_test.touch = touch
	test_layer.add_child(swipe_test)

	overlay = DebugOverlay.new()
	overlay.touch = touch
	overlay.player = player
	overlay.rig = rig
	overlay.logger = logger
	overlay.swipe_test = swipe_test
	add_child(overlay)


func _mat(color: Color) -> StandardMaterial3D:
	if not _mats.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX   # cheapest lit mode
		_mats[color] = m
	return _mats[color]


func _box(parent: Node, pos: Vector3, size: Vector3, color: Color, rot_deg := Vector3.ZERO, solid := true) -> Node3D:
	var node: Node3D
	if solid:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		sb.add_child(cs)
		node = sb
	else:
		node = Node3D.new()
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color)
	node.add_child(mi)
	node.position = pos
	node.rotation_degrees = rot_deg
	parent.add_child(node)
	return node
