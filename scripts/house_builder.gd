class_name HouseBuilder
## One house you can walk into: walls with windows, a door on its hinge,
## a roof under snow, and a few things inside.

const PLASTER: Array[Color] = [Color(0.72, 0.68, 0.6), Color(0.6, 0.66, 0.68), Color(0.68, 0.6, 0.5), Color(0.58, 0.62, 0.54), Color(0.76, 0.75, 0.73)]
const WINDOW_LOW := 0.95
const WINDOW_TOP := 2.2
const WINDOW_WIDE := 1.2


static func make(house: Dictionary) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.transform = Transform3D(Basis(Vector3.UP, house.turn), Vector3(house.at.x, 0, house.at.y))
	body.add_to_group("houses")
	var kit := MeshKit.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = house.seed
	var wide: float = house.size.x
	var deep: float = house.size.y
	var high: float = house.storeys * Config.STOREY
	var outside := Paints.rough(PLASTER[house.color], 0.5)

	# Walls: each runs along its own x axis, with the outside towards +z.
	var walls := [
		[Vector3(0, 0, deep / 2), 0.0, wide, true],
		[Vector3(0, 0, -deep / 2), PI, wide, false],
		[Vector3(wide / 2, 0, 0), PI / 2, deep, false],
		[Vector3(-wide / 2, 0, 0), -PI / 2, deep, false],
	]
	for wall: Array in walls:
		var place := Transform3D(Basis(Vector3.UP, wall[1]), wall[0])
		_wall(body, kit, place, wall[2], house.storeys, wall[3], outside)

	var doorway := Opening.new(0.0, Config.DOOR_HEIGHT, Config.DOOR_WIDTH, false)
	doorway.position = Vector3(0, 0, deep / 2 - Config.WALL / 2)
	body.add_child(doorway)
	doorway.hang_door()

	# Floor, ceiling and a step at the door
	var boards := Paints.rough(Color(0.42, 0.33, 0.25), 0.7)
	kit.box(Vector3(0, 0, 0), Vector3(wide - 0.1, 0.1, deep - 0.1), boards)
	kit.box(Vector3(0, Config.STOREY, 0), Vector3(wide - 0.1, 0.12, deep - 0.1), Paints.plain(Color(0.62, 0.6, 0.56)))
	kit.box(Vector3(0, 0.01, deep / 2 + 0.5), Vector3(1.8, 0.06, 1.0), Paints.rough(Color(0.5, 0.53, 0.58), 0.4))
	MeshKit.solid(body, Vector3(0, -0.2, 0), Vector3(wide, 0.5, deep))
	MeshKit.solid(body, Vector3(0, Config.STOREY, 0), Vector3(wide, 0.12, deep))

	_roof(body, kit, wide, deep, high, outside, dice)
	_furniture(body, kit, wide, deep, dice, house)
	kit.place_in(body)
	return body


static func _wall(body: StaticBody3D, kit: MeshKit, place: Transform3D, long: float, storeys: int, has_door: bool, paint: Material) -> void:
	for storey in storeys:
		var base := storey * Config.STOREY
		var openings: Array[Dictionary] = []
		if has_door and storey == 0:
			openings.append({"x": 0.0, "wide": Config.DOOR_WIDTH, "low": 0.0, "top": Config.DOOR_HEIGHT})
		elif has_door:
			openings.append({"x": 0.0, "wide": WINDOW_WIDE, "low": WINDOW_LOW, "top": WINDOW_TOP})
		for side: float in [-1.0, 1.0]:
			openings.append({"x": side * long * 0.3, "wide": WINDOW_WIDE, "low": WINDOW_LOW, "top": WINDOW_TOP})
		openings.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.x < b.x)
		var from := -long / 2
		for opening in openings:
			_block(body, kit, place, from, opening.x - opening.wide / 2, base, base + Config.STOREY, paint)
			from = opening.x + opening.wide / 2
			_block(body, kit, place, opening.x - opening.wide / 2, from, base, base + opening.low, paint)
			_block(body, kit, place, opening.x - opening.wide / 2, from, base + opening.top, base + Config.STOREY, paint)
			_frame(body, kit, place, opening, base)
		_block(body, kit, place, from, long / 2, base, base + Config.STOREY, paint)


static func _block(body: StaticBody3D, kit: MeshKit, place: Transform3D, x0: float, x1: float, y0: float, y1: float, paint: Material) -> void:
	if x1 - x0 < 0.01 or y1 - y0 < 0.01:
		return
	var middle := place * Vector3((x0 + x1) / 2, (y0 + y1) / 2, -Config.WALL / 2)
	var size := Vector3(x1 - x0, y1 - y0, Config.WALL)
	kit.box(middle, size, paint, place.basis)
	MeshKit.solid(body, middle, size, place.basis)


static func _frame(body: StaticBody3D, kit: MeshKit, place: Transform3D, opening: Dictionary, base: float) -> void:
	var wood := Paints.plain(Color(0.33, 0.26, 0.2))
	var high: float = opening.top - opening.low
	var y: float = base + (opening.low + opening.top) / 2
	for side: float in [-1.0, 1.0]:
		kit.box(place * Vector3(opening.x + side * (opening.wide / 2 + 0.04), y, 0), Vector3(0.12, high + 0.12, 0.12), wood, place.basis)
	kit.box(place * Vector3(opening.x, base + opening.top + 0.05, 0), Vector3(opening.wide + 0.2, 0.12, 0.12), wood, place.basis)
	if opening.low == 0.0:
		return
	var glass_at := place * Vector3(opening.x, y, -Config.WALL / 2)
	if base == 0.0:
		var window := Opening.new(opening.low, opening.top, opening.wide, true)
		window.transform = Transform3D(place.basis, place * Vector3(opening.x, 0, -Config.WALL / 2))
		body.add_child(window)
	else:
		kit.box(glass_at, Vector3(opening.wide, high, 0.02), Paints.glass(), place.basis)
		MeshKit.solid(body, glass_at, Vector3(opening.wide, high, 0.06), place.basis)
		kit.box(glass_at, Vector3(0.05, high, 0.05), wood, place.basis)
		kit.box(glass_at, Vector3(opening.wide, 0.05, 0.05), wood, place.basis)
	# The sill, with snow on it
	kit.box(place * Vector3(opening.x, base + opening.low - 0.04, 0.08), Vector3(opening.wide + 0.24, 0.08, 0.26), wood, place.basis)
	kit.box(place * Vector3(opening.x, base + opening.low + 0.03, 0.09), Vector3(opening.wide + 0.16, 0.07, 0.2), Paints.snow(), place.basis)


static func _roof(body: StaticBody3D, kit: MeshKit, wide: float, deep: float, high: float, outside: Material, dice: RandomNumberGenerator) -> void:
	var rise := deep * 0.36
	var gable := PrismMesh.new()
	gable.size = Vector3(deep, rise, wide)
	kit.add(gable, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, high + rise / 2, 0)), outside)
	var slope := Vector2(deep / 2, rise)
	var angle := slope.angle()
	var long := slope.length() + 0.5
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.RIGHT, side * angle)
		var along := turn * Vector3(0, 0, side)
		var up := turn * Vector3.UP
		var middle := Vector3(0, high + rise, 0) + along * long / 2
		kit.box(middle + up * 0.06, Vector3(wide + 0.8, 0.12, long), Paints.rough(Color(0.3, 0.27, 0.27), 0.9), turn)
		kit.box(middle + up * 0.21 - along * 0.08, Vector3(wide + 0.7, 0.2, long - 0.12), Paints.snow(), turn)
		MeshKit.solid(body, middle + up * 0.12, Vector3(wide + 0.8, 0.3, long), turn)
	var brick := Paints.rough(Color(0.4, 0.34, 0.33), 0.8)
	var chimney := Vector3(wide * dice.randf_range(-0.3, 0.3), high + rise * 0.9, -deep * 0.16)
	kit.box(chimney, Vector3(0.7, 1.9, 0.7), brick)
	kit.box(chimney + Vector3(0, 1.0, 0), Vector3(0.8, 0.14, 0.8), Paints.snow())


## Along the walls, so that the way in stays free
static func _furniture(body: StaticBody3D, kit: MeshKit, wide: float, deep: float, dice: RandomNumberGenerator, house: Dictionary) -> void:
	var room := TownPlan.room_of(house)
	var wood := Paints.rough(Color(0.37, 0.27, 0.19), 0.9)
	var x := wide / 2 - Config.WALL
	var z := deep / 2 - Config.WALL
	var flip := 1.0 if dice.randf() < 0.5 else -1.0
	# Bed
	var bed := Vector3(flip * (x - 0.65), 0, -z + 1.15)
	_thing(body, kit, bed + Vector3(0, 0.25, 0), Vector3(1.2, 0.4, 2.1), wood)
	kit.box(bed + Vector3(0, 0.52, 0.2), Vector3(1.12, 0.18, 1.6), Paints.plain([Color(0.33, 0.41, 0.5), Color(0.45, 0.42, 0.33), Color(0.36, 0.45, 0.38)][dice.randi() % 3]))
	kit.box(bed + Vector3(0, 0.54, -0.8), Vector3(0.9, 0.16, 0.4), Paints.plain(Color(0.8, 0.8, 0.78)))
	var rest := Bed.new(room)
	rest.position = bed + Vector3(0, 0.6, 0.3)
	body.add_child(rest)
	# Wardrobe
	_thing(body, kit, Vector3(-flip * (x - 0.7), 1.0, -z + 0.35), Vector3(1.3, 1.9, 0.6), wood)
	kit.box(Vector3(-flip * (x - 0.7), 1.0, -z + 0.66), Vector3(0.02, 1.7, 0.02), Paints.plain(Color(0.15, 0.11, 0.08)))
	_spot(body, "wardrobe", Vector3(-flip * (x - 0.7), 1.0, -z + 0.6), house, room)
	# Kitchen counter, stove and a box of wood beside it
	_spot(body, "kitchen", Vector3(-flip * (x - 0.6), 0.9, 0.2), house, room)
	_thing(body, kit, Vector3(-flip * (x - 0.35), 0.48, 0.4), Vector3(0.6, 0.86, 1.8), wood)
	kit.box(Vector3(-flip * (x - 0.35), 0.94, 0.4), Vector3(0.66, 0.06, 1.86), Paints.plain(Color(0.6, 0.6, 0.6), 0.5))
	var stove := Stove.new(room)
	stove.name = "Stove"
	stove.position = Vector3(flip * (x - 0.38), 0.05, 0.1)
	stove.rotation.y = -flip * PI / 2
	body.add_child(stove)
	MeshKit.solid(body, stove.position + Vector3(0, 0.5, 0), Vector3(0.62, 0.9, 0.7))
	var box := Vector3(flip * (x - 0.3), 0.25, 0.95)
	_thing(body, kit, box, Vector3(0.5, 0.4, 0.6), wood)
	for log_at: float in [-0.15, 0.0, 0.15]:
		kit.box(box + Vector3(0, 0.22, log_at), Vector3(0.44, 0.1, 0.1), Paints.plain(Color(0.5, 0.38, 0.26)))
	_spot(body, "woodbox", box + Vector3(-flip * 0.2, 0.3, 0), house, room)
	# Table and chairs
	var table := Vector3(flip * wide * 0.2, 0, z - 1.7)
	kit.box(table + Vector3(0, 0.76, 0), Vector3(1.4, 0.07, 0.85), wood)
	for lx: float in [-0.6, 0.6]:
		for lz: float in [-0.34, 0.34]:
			kit.box(table + Vector3(lx, 0.39, lz), Vector3(0.07, 0.72, 0.07), wood)
	MeshKit.solid(body, table + Vector3(0, 0.4, 0), Vector3(1.4, 0.8, 0.85))
	for side: float in [-1.0, 1.0]:
		var chair := table + Vector3(dice.randf_range(-0.3, 0.3), 0, side * 0.75)
		kit.box(chair + Vector3(0, 0.45, 0), Vector3(0.42, 0.05, 0.42), wood)
		kit.box(chair + Vector3(0, 0.75, side * 0.19), Vector3(0.42, 0.6, 0.05), wood)
		for lx: float in [-0.17, 0.17]:
			for lz: float in [-0.17, 0.17]:
				kit.box(chair + Vector3(lx, 0.24, lz), Vector3(0.05, 0.4, 0.05), wood)


static func _spot(body: StaticBody3D, kind: String, at: Vector3, house: Dictionary, room: Rect2) -> void:
	var spot := SearchSpot.new(kind, house.seed, room)
	spot.position = at
	body.add_child(spot)


static func _thing(body: StaticBody3D, kit: MeshKit, middle: Vector3, size: Vector3, paint: Material) -> void:
	kit.box(middle, size, paint)
	MeshKit.solid(body, middle, size)
