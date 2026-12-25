class_name MapView
extends Control
## The map: areas you have been to, with their names, the roads between them,
## and where your chests stand. Where roads lead that you haven't followed yet
## is shown faintly. North is up.

const CELL := 84.0
const AROUND := 4
const COLORS := {
	"town": Color(0.62, 0.5, 0.4), "village": Color(0.52, 0.5, 0.42), "farm": Color(0.55, 0.52, 0.32),
	"lake": Color(0.4, 0.55, 0.68), "forest": Color(0.26, 0.38, 0.33),
}

var world: OpenWorld
var player: Player
var events: Events
var _places := {} # tile -> [[color, where in the area from 0 to 1]]

const MARKS := {"market": Color(1.0, 0.78, 0.25), "police": Color(0.4, 0.62, 1.0), "pharmacy": Color(0.35, 0.9, 0.5), "sawmill": Color(0.85, 0.6, 0.38)}


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var here := OpenWorld.tile_of(player.global_position)
	var side := CELL * (AROUND * 2 + 1)
	var from := (size - Vector2(side, side)) / 2
	draw_rect(Rect2(from - Vector2(16, 16), Vector2(side + 32, side + 32)), Color(0.05, 0.08, 0.14, 0.92))
	var homes := _homes()
	var font := get_theme_default_font()
	for x in AROUND * 2 + 1:
		for y in AROUND * 2 + 1:
			var tile := here + Vector2i(x - AROUND, y - AROUND)
			var been := world.seen.has(tile)
			var heard := world.rumors.has(tile)
			if not been and not heard and not _is_signposted(tile):
				continue
			var box := Rect2(from + Vector2(x, y) * CELL, Vector2(CELL, CELL))
			var kind := world.kind_of(tile)
			draw_rect(box.grow(-1.5), Color(COLORS[kind], 1.0 if been else 0.3))
			for way in world.exits_of(tile) if been else ([] as Array[Vector2i]):
				draw_line(box.get_center(), box.get_center() + Vector2(way) * CELL / 2, Color(0.85, 0.87, 0.9, 0.75), 4.0)
			if kind != "forest":
				_write(font, world.name_of(tile), box.position + Vector2(0, 20), CELL, Color(1, 1, 1, 1.0 if been else 0.6))
			for mark: Array in _places_in(tile) if been else []:
				draw_circle(box.position + mark[1] * CELL, 5.5, Color(0, 0, 0, 0.8))
				draw_circle(box.position + mark[1] * CELL, 4.0, mark[0])
			var rare := world.landmark_of(tile) if been or heard else ""
			if rare != "":
				_write(font, Landmarks.sign_of(rare), box.position + Vector2(0, CELL / 2 + 14), CELL, Landmarks.color_of(rare))
				if been:
					var plan_at: Vector2 = _landmark_at(tile)
					draw_circle(box.position + plan_at * CELL, 6.0, Color(0, 0, 0, 0.8))
					draw_circle(box.position + plan_at * CELL, 4.5, Landmarks.color_of(rare))
			if homes.has(tile):
				_write(font, "Chest", box.position + Vector2(0, CELL - 8), CELL, Color(1.0, 0.8, 0.45))
	if events and events.drop_known and not events.drop.is_empty():
		var there := from + (Vector2(events.drop.at[0], events.drop.at[2]) / Config.TILE - Vector2(here) + Vector2.ONE * (AROUND + 0.5)) * CELL
		if Rect2(from, Vector2(side, side)).has_point(there):
			draw_circle(there, 8.5, Color(0, 0, 0, 0.8))
			draw_circle(there, 6.5, Color(1.0, 0.25, 0.2))
			_write(font, "Supplies", there + Vector2(-50, 22), 100, Color(1.0, 0.55, 0.5))
	for car in _cars():
		var there := from + (car / Config.TILE - Vector2(here) + Vector2.ONE * (AROUND + 0.5)) * CELL
		if Rect2(from, Vector2(side, side)).has_point(there):
			draw_rect(Rect2(there - Vector2(5, 7), Vector2(10, 14)), Color(0, 0, 0, 0.8))
			draw_rect(Rect2(there - Vector2(3.5, 5.5), Vector2(7, 11)), Color(1.0, 0.5, 0.2))
			_write(font, "Car", there + Vector2(-40, 20), 80, Color(1.0, 0.7, 0.45))
	var at := from + (Vector2(player.global_position.x, player.global_position.z) / Config.TILE - Vector2(here) + Vector2.ONE * (AROUND + 0.5)) * CELL
	var ahead := Vector2(0, -1).rotated(-player.look.x)
	draw_colored_polygon(PackedVector2Array([at + ahead * 13, at + ahead.rotated(2.5) * 10, at + ahead.rotated(-2.5) * 10]), Color(1.0, 0.45, 0.2))
	_write(font, "N", from + Vector2(0, -20), side)
	var x := from.x + 20
	for use: String in MARKS:
		draw_circle(Vector2(x, from.y + side + 6), 5.0, MARKS[use])
		draw_string(font, Vector2(x + 12, from.y + side + 11), use.capitalize(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		x += 110


## Markets and the like in an area you know
func _places_in(tile: Vector2i) -> Array:
	if not _places.has(tile):
		var plan := world.plan_of(tile)
		_places[tile] = plan.houses.filter(func(house: Dictionary) -> bool: return house.has("use")).map(func(house: Dictionary) -> Array:
			return [MARKS[house.use], (house.at - plan.origin) / Config.TILE + Vector2(0.5, 0.5)])
	return _places[tile]


func _landmark_at(tile: Vector2i) -> Vector2:
	var key := [tile, "rare"]
	if not _places.has(key):
		var plan := world.plan_of(tile)
		_places[key] = (plan.landmark.at - plan.origin) / Config.TILE + Vector2(0.5, 0.5)
	return _places[key]


## A road leads there from somewhere you have been.
func _is_signposted(tile: Vector2i) -> bool:
	return OpenWorld.AROUND.any(func(way: Vector2i) -> bool: return world.seen.has(tile + way) and world.road_between(tile, tile + way))


func _write(font: Font, text: String, at: Vector2, wide: float, color := Color.WHITE) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, 13, 5, Color(0, 0, 0, 0.7))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, 13, color)


## Cars the survivor knows of, also far away
func _cars() -> Array[Vector2]:
	var found: Array[Vector2] = []
	for tile: Vector2i in world.states:
		if not world.places.has(tile):
			for thing: Dictionary in world.states[tile].get("things", []):
				if thing.has("car") and thing.known:
					found.append(Vector2(thing.at[0], thing.at[2]))
	for car: Car in get_tree().get_nodes_in_group("cars"):
		if car.known:
			found.append(Vector2(car.global_position.x, car.global_position.z))
	return found


## Areas with a chest, also those that aren't built at the moment
func _homes() -> Dictionary:
	var found := {}
	for tile: Vector2i in world.states:
		if not world.places.has(tile):
			for thing: Dictionary in world.states[tile].get("things", []):
				if thing.has("holds"):
					found[tile] = true
	for chest: Chest in get_tree().get_nodes_in_group("chests"):
		found[OpenWorld.tile_of(chest.global_position)] = true
	return found
