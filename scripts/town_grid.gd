class_name TownGrid
extends RefCounted
## Where one can walk in one area, in squares of half a meter, and the way from one
## place to another. Doors and windows are ways too, at a price: a zombie
## has to break them.

const CELL := 0.5
const BODY := 0.27 # room a zombie needs beside a wall

var _grid := AStarGrid2D.new()
var _openings := {} # square -> Opening
var _price := {} # Opening -> the row of squares in the middle of the wall
var _side := int(Config.TILE / CELL)
var _origin := Vector2.ZERO
var _solids: Array[Array] = []
var _trees: Array[Dictionary] = []
var _walls: Array[Wall] = [] # built by the survivor
var _parked := {} # car -> [where, half its size]
var _ends := {} # squares beside a gate that nobody fits through
var _ways: Array[Dictionary] = []


func _init(of: TownBuilder) -> void:
	_origin = of.plan.origin
	_solids = of.solids.duplicate() # another thread reads them
	_trees = of.standing_trees()
	for house in of.openings:
		for opening: Opening in house:
			_ways.append({"opening": opening, "place": opening.global_transform, "window": opening.is_window, "wide": opening.wide})


## The long part, done in another thread. It touches nothing but numbers.
func lay() -> void:
	_grid.region = Rect2i(0, 0, _side, _side)
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.offset = Vector2.ONE * (CELL / 2 - Config.TILE / 2) + _origin
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	for solid in _solids:
		_mark(solid[0], solid[1])
	for tree in _trees:
		_mark_tree(tree)
	for way in _ways:
		_mark_way(way)


## Back in the main thread: from now on it follows every door and board.
func adopt() -> void:
	for way in _ways:
		var opening: Opening = way.opening
		opening.passable = way.has("passable")
		weigh(opening)
		opening.changed.connect(weigh.bind(opening))


func _mark_tree(tree: Dictionary) -> void:
	var half: float = 0.035 * roundf(tree.height)
	_mark(Transform3D(Basis(), Vector3(tree.at.x, 1, tree.at.y)), Vector3(half, 1, half), true)


func _mark(place: Transform3D, half: Vector3, spare_ways := false) -> void:
	var box := place * AABB(-half, half * 2)
	if box.position.y > 1.6 or box.end.y < 0.35:
		return
	var back := place.affine_inverse()
	var from := square(box.position - Vector3(BODY, 0, BODY))
	var to := square(box.end + Vector3(BODY, 0, BODY))
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			var here := back * Vector3(point(Vector2i(x, y)).x, place.origin.y, point(Vector2i(x, y)).z)
			if absf(here.x) <= half.x + BODY and absf(here.z) <= half.z + BODY and not (spare_ways and _openings.has(Vector2i(x, y))):
				_grid.set_point_solid(Vector2i(x, y))


## Something was taken away: what is still there is marked anew.
func clear(at: Vector3, half: float, of: TownBuilder) -> void:
	var from := square(at - Vector3(half, 0, half))
	var to := square(at + Vector3(half, 0, half))
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			var id := Vector2i(x, y)
			if not _openings.has(id):
				_grid.set_point_solid(id, false)
	for solid in of.solids:
		var reach: float = solid[1].length() + half * 1.5 + 1.0
		if solid[0].origin.distance_squared_to(at) < reach * reach:
			_mark(solid[0], solid[1], true)
	for tree: Dictionary in of.trees_near(at, half + 2.0):
		_mark_tree(tree)
	for wall in _walls:
		if is_instance_valid(wall) and wall.global_position.distance_to(at) < half + 3.0:
			_mark_wall(wall)
	for car: Variant in _parked:
		if _parked[car][0].origin.distance_to(at) < half + 4.0:
			_mark(_parked[car][0], _parked[car][1], true)


## A car stands there now, and nobody walks through it.
func park(car: Node3D, place: Transform3D, half: Vector3) -> void:
	_parked[car] = [place, half]
	_mark(place, half, true)


func unpark(car: Node3D, of: TownBuilder) -> void:
	if _parked.has(car):
		var at: Vector3 = _parked[car][0].origin
		_parked.erase(car)
		clear(at, 2.8, of)


## The squares that lead through a wall
func _mark_way(way: Dictionary) -> void:
	var place: Transform3D = way.place
	if way.window:
		for side: float in [-0.95, 0.95]:
			if not is_free(place * Vector3(0, 0, side)):
				return # something stands in front of it
	way.passable = true
	_price[way.opening] = {}
	var half: float = 0.28 if way.window else way.wide / 2 - BODY + 0.02
	for x: float in [-half, 0.0, half]:
		for i in range(0, 7) if way.window else range(2, 5):
			var id := square(place * Vector3(x, 0, -0.72 + i * 0.24))
			if i == 3:
				_price[way.opening][id] = true # so that every way in is paid for once
			if _openings.has(id) or (way.window and not _grid.is_point_solid(id)):
				continue
			_openings[id] = way.opening
			_grid.set_point_solid(id, false)


## A wall or gate was built. Like a door, it is a way at a price.
func put(wall: Wall) -> void:
	_walls.append(wall)
	_mark_wall(wall)


## And now it is gone.
func drop(wall: Wall, of: TownBuilder) -> void:
	_walls.erase(wall)
	for id: Vector2i in _price.get(wall, {}):
		_openings.erase(id)
		_grid.set_point_weight_scale(id, 1.0)
	_price.erase(wall)
	clear(wall.global_position, 1.3, of)


func _mark_wall(wall: Wall) -> void:
	var back := wall.global_transform.affine_inverse()
	var middle := _raw(wall.global_position)
	_price[wall] = {}
	for x in range(middle.x - 3, middle.x + 4):
		for y in range(middle.y - 3, middle.y + 4):
			var id := Vector2i(x, y)
			if not _grid.is_in_boundsv(id):
				continue
			var here := back * point(id)
			if absf(here.x) > 1.0 + BODY or absf(here.z) > 0.07 + BODY:
				continue
			if absf(here.x) > 1.0 and wall.kind == "gate":
				if not _openings.has(id) and not _grid.is_point_solid(id):
					_ends[id] = true
					_grid.set_point_solid(id)
				continue
			if _ends.erase(id):
				_grid.set_point_solid(id, false)
			if absf(here.x) > 1.0 and _openings.has(id) and _openings[id] != wall: # the next wall's
				continue
			if wall.kind == "gate" and absf(here.x) > 0.4: # its posts
				_grid.set_point_solid(id)
			elif not _grid.is_point_solid(id) and (not _openings.has(id) or _openings[id] is Wall):
				_openings[id] = wall
				_price[wall][id] = true
	weigh(wall)


func weigh(opening: Opening) -> void:
	for id: Vector2i in _price.get(opening, {}):
		_grid.set_point_weight_scale(id, maxf(1.0, opening.weight() / 2) if opening is Wall else opening.weight()) # walls are two squares thick


func opening_at(at: Vector3) -> Opening:
	return _openings.get(square(at))


func square(at: Vector3) -> Vector2i:
	return _raw(at).clamp(Vector2i.ZERO, Vector2i.ONE * (_side - 1))


func _raw(at: Vector3) -> Vector2i:
	return Vector2i(((Vector2(at.x, at.z) - _origin + Vector2.ONE * Config.TILE / 2) / CELL).floor())


func point(id: Vector2i) -> Vector3:
	return Vector3((id.x + 0.5) * CELL - Config.TILE / 2 + _origin.x, 0, (id.y + 0.5) * CELL - Config.TILE / 2 + _origin.y)


func is_free(at: Vector3) -> bool:
	return not _grid.is_point_solid(square(at)) and not _openings.get(square(at)) is Wall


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


func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	var start := free_near(from)
	var goal := free_near(to)
	if start.x < 0 or goal.x < 0:
		return points
	for id in _grid.get_id_path(start, goal, true):
		points.append(point(id))
	return points
