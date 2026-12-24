class_name TownGrid
extends RefCounted
## Where one can walk, in squares of half a meter, and the way from one
## place to another. Doors are walkable, at a price: a zombie breaks them.

const CELL := 0.5
const BODY := 0.27 # room a zombie needs beside a wall
const SEARCHES := 3 # at most, in one physics frame

var _grid := AStarGrid2D.new()
var _doors := {} # square -> Door
var _side := int(Config.WORLD_HALF * 2 / CELL)
var _frame := -1
var _used := 0


func _init(town: Node3D) -> void:
	_grid.region = Rect2i(0, 0, _side, _side)
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.offset = Vector2.ONE * (CELL / 2 - Config.WORLD_HALF)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	for node: CollisionShape3D in town.find_children("*", "CollisionShape3D", true, false):
		var door := node.get_parent() as Door
		_mark(node, door)


## From the shapes themselves, so it always fits what stands in the town
func _mark(node: CollisionShape3D, door: Door) -> void:
	var half: Vector3
	if node.shape is BoxShape3D:
		half = node.shape.size / 2
	elif node.shape is CylinderShape3D:
		half = Vector3(node.shape.radius, node.shape.height / 2, node.shape.radius)
	else:
		return
	var place := node.global_transform
	var box := place * AABB(-half, half * 2)
	if box.position.y > 1.6 or box.end.y < 0.35:
		return
	var back := place.affine_inverse()
	var grow := 0.0 if door else BODY
	var from := square(box.position - Vector3(grow, 0, grow))
	var to := square(box.end + Vector3(grow, 0, grow))
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			var here := back * Vector3(point(Vector2i(x, y)).x, place.origin.y, point(Vector2i(x, y)).z)
			if absf(here.x) > half.x + grow + (CELL / 2 if door else 0.0) or absf(here.z) > half.z + grow + (CELL / 2 if door else 0.0):
				continue
			if door:
				_doors[Vector2i(x, y)] = door
				_grid.set_point_weight_scale(Vector2i(x, y), 8.0)
			else:
				_grid.set_point_solid(Vector2i(x, y))


func square(at: Vector3) -> Vector2i:
	var id := Vector2i(((Vector2(at.x, at.z) + Vector2.ONE * Config.WORLD_HALF) / CELL).floor())
	return id.clamp(Vector2i.ZERO, Vector2i.ONE * (_side - 1))


func point(id: Vector2i) -> Vector3:
	return Vector3((id.x + 0.5) * CELL - Config.WORLD_HALF, 0, (id.y + 0.5) * CELL - Config.WORLD_HALF)


func is_free(at: Vector3) -> bool:
	return not _grid.is_point_solid(square(at))


## The closest free square, or (-1, -1)
func free_near(at: Vector3) -> Vector2i:
	var middle := square(at)
	for ring in 6:
		var best := Vector2i(-1, -1)
		var nearest := INF
		for x in range(-ring, ring + 1):
			for y in range(-ring, ring + 1):
				var id := middle + Vector2i(x, y)
				if maxi(absi(x), absi(y)) != ring or not _grid.is_in_boundsv(id) or _grid.is_point_solid(id):
					continue
				var gap := point(id).distance_to(Vector3(at.x, 0, at.z))
				if gap < nearest:
					nearest = gap
					best = id
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)


## Whether one can walk there in a straight line, with no door in between
func straight(from: Vector3, to: Vector3) -> bool:
	var way := Vector3(to.x - from.x, 0, to.z - from.z)
	var steps := ceili(way.length() / 0.25)
	for i in steps + 1:
		var id := square(from + way * (float(i) / maxi(steps, 1)))
		if _doors.has(id) and is_instance_valid(_doors[id]) and not _doors[id].is_open:
			return false
		if i > 1 and _grid.is_point_solid(id): # whoever leans on a wall may leave it
			return false
	return true


## False when this frame has done enough searching. Ask again in the next.
func may_search() -> bool:
	var now := Engine.get_physics_frames()
	if now != _frame:
		_frame = now
		_used = 0
	_used += 1
	return _used <= SEARCHES


func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	var start := free_near(from)
	var goal := free_near(to)
	if start.x < 0 or goal.x < 0:
		return points
	for id in _grid.get_id_path(start, goal, true):
		points.append(point(id))
	return points
