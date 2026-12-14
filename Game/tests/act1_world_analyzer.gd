class_name Act1WorldAnalyzer
extends RefCounted

## Physics-backed walkability analysis of the Act 1 lab. Casts rays for ground and the
## player's real capsule for clearance, then flood-fills from the player start. Used by
## test_act1_world_lab.gd to prove the world is connected, sealed and has no gaps.

const X0 := -36.0
const X1 := 40.0
const Z0 := -104.0
const Z1 := 10.0
const STEP := 0.5
const CAPSULE_RADIUS := 0.35
const CAPSULE_HEIGHT := 1.75
const MAX_STEP_UP := 0.35

var nx: int = 0
var nz: int = 0
var ground := PackedFloat32Array()
var blocked := PackedByteArray()  # 0 free, 1 blocked by collider, 2 no ground (void)
var reach := PackedByteArray()
var _reach_count: int = 0
var _leaks: int = 0
var _edge_hits: int = 0


func analyze(space: PhysicsDirectSpaceState3D, player_rid: RID, start: Vector3) -> void:
	nx = int((X1 - X0) / STEP)
	nz = int((Z1 - Z0) / STEP)
	ground.resize(nx * nz)
	blocked.resize(nx * nz)
	reach.resize(nx * nz)
	var capsule := CapsuleShape3D.new()
	capsule.radius = CAPSULE_RADIUS
	capsule.height = CAPSULE_HEIGHT
	for iz in range(nz):
		for ix in range(nx):
			var x := X0 + (ix + 0.5) * STEP
			var z := Z0 + (iz + 0.5) * STEP
			var idx := iz * nx + ix
			var ray := PhysicsRayQueryParameters3D.create(Vector3(x, 1.6, z), Vector3(x, -3.0, z), 1)
			ray.exclude = [player_rid]
			var hit := space.intersect_ray(ray)
			if hit.is_empty():
				ground[idx] = -999.0
				blocked[idx] = 2
				continue
			var gy: float = (hit.position as Vector3).y
			ground[idx] = gy
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = capsule
			query.transform = Transform3D(Basis.IDENTITY, Vector3(x, gy + CAPSULE_HEIGHT * 0.5 + 0.04, z))
			query.collision_mask = 1
			query.exclude = [player_rid]
			blocked[idx] = 1 if not space.intersect_shape(query, 1).is_empty() else 0
	var sx := int((start.x - X0) / STEP)
	var sz := int((start.z - Z0) / STEP)
	var stack: Array[int] = [sz * nx + sx]
	reach[sz * nx + sx] = 1
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not stack.is_empty():
		var cur: int = stack.pop_back()
		var cx := cur % nx
		var cz := cur / nx
		for d in dirs:
			var ax := cx + d.x
			var az := cz + d.y
			if ax < 0 or az < 0 or ax >= nx or az >= nz:
				continue
			var ai := az * nx + ax
			if reach[ai] == 1 or blocked[ai] != 0:
				continue
			if absf(ground[ai] - ground[cur]) > MAX_STEP_UP:
				continue
			reach[ai] = 1
			stack.append(ai)
	_reach_count = 0
	_leaks = 0
	_edge_hits = 0
	for iz in range(nz):
		for ix in range(nx):
			if reach[iz * nx + ix] != 1:
				continue
			_reach_count += 1
			if ix == 0 or iz == 0 or ix == nx - 1 or iz == nz - 1:
				_edge_hits += 1
			for d in dirs:
				var ax := ix + d.x
				var az := iz + d.y
				if ax >= 0 and az >= 0 and ax < nx and az < nz and blocked[az * nx + ax] == 2:
					_leaks += 1


func reachable_count() -> int:
	return _reach_count


func leak_count() -> int:
	return _leaks


func edge_hit_count() -> int:
	return _edge_hits


func is_reachable(x: float, z: float) -> bool:
	var ix := int((x - X0) / STEP)
	var iz := int((z - Z0) / STEP)
	if ix < 0 or iz < 0 or ix >= nx or iz >= nz:
		return false
	return reach[iz * nx + ix] == 1


func ground_y(x: float, z: float) -> float:
	var ix := int((x - X0) / STEP)
	var iz := int((z - Z0) / STEP)
	if ix < 0 or iz < 0 or ix >= nx or iz >= nz:
		return -999.0
	return ground[iz * nx + ix]


## Reachable positions on a coarser grid, optionally filtered by a predicate(x, z) -> bool.
func sample_reachable(spacing: float, keep: Callable = Callable()) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var z := Z1 - 0.25
	while z > Z0:
		var x := X0 + 0.25
		while x < X1:
			if is_reachable(x, z) and (not keep.is_valid() or keep.call(x, z)):
				out.append(Vector3(x, ground_y(x, z), z))
			x += spacing
		z -= spacing
	return out
