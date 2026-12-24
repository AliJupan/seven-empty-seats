class_name TownGrid
extends RefCounted
## Where one can walk, in squares of half a meter, and the way from one
## place to another. Doors and windows are ways too, at a price: a zombie
## has to break them.

const CELL := 0.5
const BODY := 0.27 # room a zombie needs beside a wall
const SEARCHES := 3 # at most, in one physics frame

var _grid := AStarGrid2D.new()
var _openings := {} # square -> Opening
var _price := {} # Opening -> the row of squares in the middle of the wall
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
		if not (node.get_parent() is Door or node.get_parent() is Opening):
			_mark(node)
	for opening: Opening in town.get_tree().get_nodes_in_group("openings"):
		_mark_way(opening)
		_weigh(opening)
		opening.changed.connect(_weigh.bind(opening))


## The squares that lead through a wall
func _mark_way(opening: Opening) -> void:
	var place := opening.global_transform
	if opening.is_window:
		for side: float in [-0.95, 0.95]:
			if not is_free(place * Vector3(0, 0, side)):
				return # something stands in front of it
	opening.passable = true
	_price[opening] = {}
	var half := 0.28 if opening.is_window else opening.wide / 2 - BODY + 0.02
	for x: float in [-half, 0.0, half]:
		for i in range(0, 7) if opening.is_window else range(2, 5):
			var id := square(place * Vector3(x, 0, -0.72 + i * 0.24))
			if i == 3:
				_price[opening][id] = true # so that every way in is paid for once
			if _openings.has(id) or (opening.is_window and not _grid.is_point_solid(id)):
				continue
			_openings[id] = opening
			_grid.set_point_solid(id, false)


func _weigh(opening: Opening) -> void:
	for id: Vector2i in _price.get(opening, {}):
		_grid.set_point_weight_scale(id, opening.weight())


func opening_at(at: Vector3) -> Opening:
	return _openings.get(square(at))


## From the shapes themselves, so it always fits what stands in the town
func _mark(node: CollisionShape3D) -> void:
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
	var from := square(box.position - Vector3(BODY, 0, BODY))
	var to := square(box.end + Vector3(BODY, 0, BODY))
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			var here := back * Vector3(point(Vector2i(x, y)).x, place.origin.y, point(Vector2i(x, y)).z)
			if absf(here.x) <= half.x + BODY and absf(here.z) <= half.z + BODY:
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


## Whether one can walk there in a straight line, with nothing shut in between
func straight(from: Vector3, to: Vector3) -> bool:
	var way := Vector3(to.x - from.x, 0, to.z - from.z)
	var steps := ceili(way.length() / 0.25)
	for i in steps + 1:
		var id := square(from + way * (float(i) / maxi(steps, 1)))
		var opening: Opening = _openings.get(id)
		if opening and (opening.is_window or opening.holds()):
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
