class_name Homestead
extends RefCounted
## What the survivor has built out of walls, gates and roofs, on a grid of two
## meters. It knows where a piece fits, what holds up a roof, and whether a
## place is closed in on all sides.

const SIDE := 2.0
const HIGH := 2.4
const WAYS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var world: OpenWorld
var walls := {} # edge -> Wall, also for gates
var roofs := {} # cell -> Roof


# Places on the grid. An edge is the west (0) or north (1) side of a cell.

static func cell_of(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / SIDE), floori(at.z / SIDE))


static func edge_of(at: Vector3, turn: float) -> Vector3i:
	if absf(cos(turn)) > 0.5: # it runs along x
		return Vector3i(floori(at.x / SIDE), roundi(at.z / SIDE), 1)
	return Vector3i(roundi(at.x / SIDE), floori(at.z / SIDE), 0)


static func edge_between(cell: Vector2i, way: Vector2i) -> Vector3i:
	return Vector3i(cell.x + maxi(way.x, 0), cell.y + maxi(way.y, 0), 1 if way.x == 0 else 0)


static func snaps(id: String) -> bool:
	return id in ["wall", "slit", "gate", "roof"]


## Where a piece goes that is meant for about this place
static func slot(id: String, at: Vector3, turn: float) -> Transform3D:
	var angle := snappedf(turn, PI / 2)
	if id == "roof":
		var cell := cell_of(at)
		return Transform3D(Basis(Vector3.UP, angle), Vector3(cell.x + 0.5, 0, cell.y + 0.5) * SIDE + Vector3.UP * HIGH)
	var edge := edge_of(at, angle)
	var aside := Vector3(0, 0, 0.5) if edge.z == 0 else Vector3(0.5, 0, 0)
	return Transform3D(Basis(Vector3.UP, angle), (Vector3(edge.x, 0, edge.y) + aside) * SIDE)


func is_taken(id: String, place: Transform3D) -> bool:
	if id == "roof":
		return roofs.has(cell_of(place.origin))
	return walls.has(edge_of(place.origin, place.basis.get_euler().y))


## A roof needs a wall under it, or a neighbor that has one.
func holds_up(cell: Vector2i) -> bool:
	return _has_wall(cell) or WAYS.any(func(way: Vector2i) -> bool: return roofs.has(cell + way) and _has_wall(cell + way))


func _has_wall(cell: Vector2i) -> bool:
	return WAYS.any(func(way: Vector2i) -> bool: return walls.has(edge_between(cell, way)))


func roofed(at: Vector3) -> bool:
	return roofs.has(cell_of(at))


## Walls all around and a roof over all of it
func encloses(at: Vector3) -> bool:
	return roofed(at) and not _room(at, true).is_empty()


## Walls all around, with or without a roof
func walled(at: Vector3) -> bool:
	return not walls.is_empty() and not _room(at, false).is_empty()


## The cells one can walk to without passing a wall or gate, or none when
## there is a way out
func _room(at: Vector3, roof: bool) -> Dictionary:
	var room := {cell_of(at): true}
	var open: Array[Vector2i] = [cell_of(at)]
	while not open.is_empty():
		var cell: Vector2i = open.pop_back()
		if (roof and not roofs.has(cell)) or room.size() > Config.ROOM_MOST:
			return {}
		for way in WAYS:
			if not room.has(cell + way) and not walls.has(edge_between(cell, way)):
				room[cell + way] = true
				open.append(cell + way)
	return room


## Whether the light of a fire comes out: through a gate that is open or gone
func shines(at: Vector3) -> bool:
	if not encloses(at):
		return true
	for cell: Vector2i in _room(at, true):
		for way in WAYS:
			var wall: Wall = walls.get(edge_between(cell, way))
			if wall and wall.shines():
				return true
	return false


# Building and falling

func join(thing: Node3D) -> void:
	if thing is Wall:
		walls[thing.edge()] = thing
		for grid: TownGrid in world.grids.values():
			grid.put(thing)
		thing.changed.connect(func() -> void:
			for grid: TownGrid in world.grids.values():
				grid.weigh(thing))
	elif thing is Roof:
		roofs[cell_of(thing.global_position)] = thing


## It isn't there any more, for whatever reason.
func forget(thing: Node3D) -> void:
	for list: Dictionary in [walls, roofs]:
		var key: Variant = list.find_key(thing)
		if key != null:
			list.erase(key)


## Broken or taken apart. Roofs that nothing holds up any more come down.
func tear_down(thing: Node3D) -> void:
	forget(thing)
	if thing is Wall:
		for tile: Vector2i in world.grids:
			world.grids[tile].drop(thing, world.places[tile])
	thing.remove_from_group("built")
	thing.remove_from_group("usable")
	thing.remove_from_group("openings")
	thing.queue_free()
	for cell: Vector2i in roofs.keys():
		if roofs.has(cell) and not holds_up(cell):
			Sounds.play_at(roofs[cell], roofs[cell].global_position, "timber")
			tear_down(roofs[cell])
