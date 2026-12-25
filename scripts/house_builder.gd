class_name HouseBuilder
## One house you can walk into: walls with windows, a door on its hinge,
## a roof under snow, and a few things inside.

const PLASTER: Array[Color] = [Color(0.72, 0.68, 0.6), Color(0.6, 0.66, 0.68), Color(0.68, 0.6, 0.5), Color(0.58, 0.62, 0.54), Color(0.76, 0.75, 0.73)]
const TRIM: Array[Color] = [Color(0.25, 0.36, 0.3), Color(0.42, 0.2, 0.17), Color(0.24, 0.3, 0.4), Color(0.4, 0.31, 0.2), Color(0.3, 0.33, 0.35)]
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
	var chimney := dice.randf_range(-0.3, 0.3)
	var flip := 1.0 if dice.randf() < 0.5 else -1.0 # which side the stove is on
	var wide: float = house.size.x
	var deep: float = house.size.y
	var high: float = house.storeys * Config.STOREY
	var outside := Paints.photo("plaster", PLASTER[house.color])

	# Walls: each runs along its own x axis, with the outside towards +z.
	var walls := [
		[Vector3(0, 0, deep / 2), 0.0, wide, true],
		[Vector3(0, 0, -deep / 2), PI, wide, false],
		[Vector3(wide / 2, 0, 0), PI / 2, deep, false],
		[Vector3(-wide / 2, 0, 0), -PI / 2, deep, false],
	]
	for wall: Array in walls:
		var place := Transform3D(Basis(Vector3.UP, wall[1]), wall[0])
		_wall(body, kit, place, wall[2], house.storeys, wall[3], outside, Paints.photo("boards", TRIM[house.color]))
		_dress_wall(kit, place, wall[2], high, wall[3])

	var doorway := Opening.new(0.0, Config.DOOR_HEIGHT, Config.DOOR_WIDTH, false)
	doorway.position = Vector3(0, 0, deep / 2 - Config.WALL / 2)
	body.add_child(doorway)
	doorway.hang_door()

	# Floor, ceiling and a step at the door
	var boards := Paints.photo("floor", Color(0.42, 0.31, 0.21))
	kit.box(Vector3(0, 0, 0), Vector3(wide - 0.1, 0.1, deep - 0.1), boards)
	kit.box(Vector3(0, 0.01, deep / 2 + 0.5), Vector3(1.8, 0.06, 1.0), Paints.photo("concrete", Color(0.5, 0.53, 0.58)))
	MeshKit.solid(body, Vector3(0, -0.2, 0), Vector3(wide, 0.5, deep))
	if house.storeys > 1:
		Stairs.build(body, kit, wide, deep, flip)
		body.set_meta("stairs", Stairs.new(body.transform, wide, deep, flip))
	else:
		kit.box(Vector3(0, Config.STOREY, 0), Vector3(wide - 0.1, 0.12, deep - 0.1), Paints.photo("plaster", Color(0.62, 0.6, 0.56)))
		MeshKit.solid(body, Vector3(0, Config.STOREY, 0), Vector3(wide, 0.12, deep))

	_roof(body, kit, wide, deep, high, outside, chimney)
	if house.has("use"):
		_shop(body, kit, wide, deep, dice, house, flip)
	else:
		_furniture(body, kit, wide, deep, dice, house, flip)
	if house.storeys > 1:
		_upstairs(body, kit, wide, deep, high, dice, house, flip)
	kit.place_in(body)
	return body


static func _wall(body: StaticBody3D, kit: MeshKit, place: Transform3D, long: float, storeys: int, has_door: bool, paint: Material, trim: Material) -> void:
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
			_frame(body, kit, place, opening, base, trim)
		_block(body, kit, place, from, long / 2, base, base + Config.STOREY, paint)


## A base of stone, timber at the corners, and icicles under the eaves
static func _dress_wall(kit: MeshKit, place: Transform3D, long: float, high: float, has_door: bool) -> void:
	var stone := Paints.photo("stones", Color(0.4, 0.41, 0.43))
	var wood := Paints.photo("planks", Color(0.33, 0.26, 0.2))
	var gap := Config.DOOR_WIDTH / 2 + 0.12 if has_door else 0.0
	for side: float in [-1.0, 1.0]:
		var wide := long / 2 - gap + 0.04
		kit.box(place * Vector3(side * (gap + wide / 2), 0.2, 0.02), Vector3(wide, 0.44, 0.09), stone, place.basis)
		kit.box(place * Vector3(side * (long / 2 - 0.06), high / 2 + 0.2, 0.01), Vector3(0.16, high - 0.4, 0.07), wood, place.basis)
	if absf(place.basis.z.z) < 0.5: # the gable sides have none
		return
	var ice := CylinderMesh.new()
	ice.top_radius = 0.035
	ice.bottom_radius = 0.0
	ice.height = 1.0
	ice.radial_segments = 4
	ice.rings = 1
	var many := int(long / 0.55)
	for i in many:
		var tall := 0.16 + 0.26 * absf(sin(i * 2.7 + long))
		kit.add(ice, Transform3D(Basis.from_scale(Vector3(1, tall, 1)), place * Vector3((i + 0.5) * long / many - long / 2, high - 0.1 - tall / 2, 0.42)), Paints.ice())


static func _block(body: StaticBody3D, kit: MeshKit, place: Transform3D, x0: float, x1: float, y0: float, y1: float, paint: Material) -> void:
	if x1 - x0 < 0.01 or y1 - y0 < 0.01:
		return
	var middle := place * Vector3((x0 + x1) / 2, (y0 + y1) / 2, -Config.WALL / 2)
	var size := Vector3(x1 - x0, y1 - y0, Config.WALL)
	kit.box(middle, size, paint, place.basis)
	MeshKit.solid(body, middle, size, place.basis)


static func _frame(body: StaticBody3D, kit: MeshKit, place: Transform3D, opening: Dictionary, base: float, trim: Material) -> void:
	var wood := Paints.photo("planks", Color(0.33, 0.26, 0.2))
	var high: float = opening.top - opening.low
	var y: float = base + (opening.low + opening.top) / 2
	for side: float in [-1.0, 1.0]:
		kit.box(place * Vector3(opening.x + side * (opening.wide / 2 + 0.04), y, 0), Vector3(0.12, high + 0.12, 0.12), wood, place.basis)
	kit.box(place * Vector3(opening.x, base + opening.top + 0.05, 0), Vector3(opening.wide + 0.2, 0.12, 0.12), wood, place.basis)
	if opening.low == 0.0:
		return
	for side: float in [-1.0, 1.0]:
		# Shutters outside, with slats, and curtains inside
		var shutter: float = opening.x + side * (opening.wide / 2 + 0.36)
		kit.box(place * Vector3(shutter, y, 0.03), Vector3(0.5, high + 0.06, 0.05), trim, place.basis)
		for i in 3:
			kit.box(place * Vector3(shutter, y + (i - 1) * 0.38, 0.06), Vector3(0.4, 0.05, 0.03), wood, place.basis)
		kit.box(place * Vector3(opening.x + side * (opening.wide / 2 + 0.02), y + 0.02, -Config.WALL - 0.05), Vector3(0.24, high + 0.25, 0.05), Paints.plain(Color(0.62, 0.55, 0.45)), place.basis)
	kit.box(place * Vector3(opening.x, y + high / 2 + 0.14, -Config.WALL - 0.05), Vector3(opening.wide + 0.5, 0.04, 0.04), wood, place.basis)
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


static func _roof(body: StaticBody3D, kit: MeshKit, wide: float, deep: float, high: float, outside: Material, chimney_at: float) -> void:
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
		kit.box(middle + up * 0.06, Vector3(wide + 0.8, 0.12, long), Paints.photo("tiles", Color(0.33, 0.25, 0.22)), turn)
		kit.box(middle + up * 0.21 - along * 0.08, Vector3(wide + 0.7, 0.2, long - 0.12), Paints.snow(), turn)
		MeshKit.solid(body, middle + up * 0.12, Vector3(wide + 0.8, 0.3, long), turn)
	var brick := Paints.photo("brick", Color(0.4, 0.27, 0.23))
	var chimney := Vector3(wide * chimney_at, high + rise * 0.9, -deep * 0.16)
	kit.box(chimney, Vector3(0.7, 1.9, 0.7), brick)
	kit.box(chimney + Vector3(0, 1.0, 0), Vector3(0.8, 0.14, 0.8), Paints.snow())


## Along the walls, so that the way in stays free
static func _furniture(body: StaticBody3D, kit: MeshKit, wide: float, deep: float, dice: RandomNumberGenerator, house: Dictionary, flip: float) -> void:
	var room := TownPlan.room_of(house)
	var wood := Paints.photo("planks", Color(0.37, 0.27, 0.19))
	var x := wide / 2 - Config.WALL
	var z := deep / 2 - Config.WALL
	# With two floors people sleep upstairs, and the stairs are where the bed would be.
	var high: bool = house.storeys > 1
	var up := Config.STOREY + 0.02 if high else 0.0
	# Bed
	var bed := Vector3((-flip if high else flip) * (x - 0.65), up, -z + 1.15)
	var look: int = dice.randi() % 3 # the cloth in this house
	MeshKit.solid(body, bed + Vector3(0, 0.25, 0), Vector3(1.2, 0.4, 2.1))
	Furniture.put(kit, "bed_single_B", bed, 0.0, look)
	var rest := Bed.new(room)
	rest.position = bed + Vector3(0, 0.6, 0.3)
	body.add_child(rest)
	# Wardrobe
	if high:
		var closet := Vector3(-flip * (x - 0.35), up + 1.0, 0.35)
		_thing(body, kit, closet, Vector3(0.6, 1.9, 1.3), wood)
		kit.box(closet + Vector3(flip * 0.31, 0, 0), Vector3(0.02, 1.7, 0.02), Paints.plain(Color(0.15, 0.11, 0.08)))
		_spot(body, "wardrobe", closet + Vector3(flip * 0.25, 0, 0), house, room)
	else:
		_thing(body, kit, Vector3(-flip * (x - 0.7), 1.0, -z + 0.35), Vector3(1.3, 1.9, 0.6), wood)
		kit.box(Vector3(-flip * (x - 0.7), 1.0, -z + 0.66), Vector3(0.02, 1.7, 0.02), Paints.plain(Color(0.15, 0.11, 0.08)))
		_spot(body, "wardrobe", Vector3(-flip * (x - 0.7), 1.0, -z + 0.6), house, room)
	# Kitchen counter, stove and a box of wood beside it
	_spot(body, "kitchen", Vector3(-flip * (x - 0.6), 0.9, 0.2), house, room)
	_thing(body, kit, Vector3(-flip * (x - 0.35), 0.48, 0.4), Vector3(0.6, 0.86, 1.8), wood)
	kit.box(Vector3(-flip * (x - 0.35), 0.94, 0.4), Vector3(0.66, 0.06, 1.86), Paints.plain(Color(0.6, 0.6, 0.6), 0.5))
	_stove(body, flip, x, room)
	# A rug, lamps, pictures, and a cabinet at the back wall
	Furniture.put(kit, "rug_rectangle_stripes_" + ("A" if look == 1 else "B"), Vector3(flip * wide * 0.2, 0.05, z - 1.7), PI / 2, look, Vector3(0.8, 0.3, 1.15))
	kit.box(Vector3(flip * wide * 0.2, 2.62, z - 1.7), Vector3(0.02, 0.7, 0.02), Paints.plain(Color(0.1, 0.1, 0.1)))
	Figure._ball(kit, Vector3(flip * wide * 0.2, 2.24, z - 1.7), Vector3(0.44, 0.26, 0.44), Paints.plain(Color(0.7, 0.62, 0.44)))
	Furniture.put(kit, "lamp_standing", Vector3(-flip * (x - 0.32), 0.05, z - 0.32), 0.0, look, Vector3(0.6, 0.7, 0.6))
	_picture(kit, Vector3(-flip * x, 1.75, 0.0), flip, "pictureframe_medium", Color(0.42, 0.52, 0.56))
	_picture(kit, Vector3(-flip * x, 1.8, 0.8), flip, "pictureframe_small_B", Color(0.5, 0.5, 0.38))
	if not high:
		MeshKit.solid(body, Vector3(0, 0.4, -z + 0.27), Vector3(1.4, 0.7, 0.5))
		Furniture.put(kit, "cabinet_medium_decorated", Vector3(0, 0.05, -z + 0.27), 0.0, look, Vector3(0.7, 0.75, 0.5))
		Furniture.put(kit, "shelf_B_large_decorated", Vector3(0, 1.75, -z), 0.0, look, Vector3(0.65, 0.65, 0.6))
	var box := Vector3(flip * (x - 0.3), 0.25, 0.95)
	_thing(body, kit, box, Vector3(0.5, 0.4, 0.6), wood)
	for log_at: float in [-0.15, 0.0, 0.15]:
		kit.box(box + Vector3(0, 0.22, log_at), Vector3(0.44, 0.1, 0.1), Paints.plain(Color(0.5, 0.38, 0.26)))
	_spot(body, "woodbox", box + Vector3(-flip * 0.2, 0.3, 0), house, room)
	# Table and chairs, which can be taken apart
	var table := Breakable.new("table", Vector3(1.4, 0.8, 1.6))
	table.position = Vector3(flip * wide * 0.2, 0, z - 1.7)
	Furniture.put(table.kit, "table_medium_long", Vector3(0, 0.05, 0), 0.0, look, Vector3(0.47, 0.75, 0.43))
	MeshKit.solid(table, Vector3(0, 0.4, 0), Vector3(1.4, 0.8, 0.85))
	for side: float in [-1.0, 1.0]:
		var chair := Vector3(dice.randf_range(-0.3, 0.3), 0, side * 0.75)
		Furniture.put(table.kit, "chair_A" if look < 2 else "chair_B", chair + Vector3(0, 0.05, 0), PI if side > 0 else 0.0, look)
	table.finish()
	body.add_child(table)


## In a frame, on a side wall
static func _picture(kit: MeshKit, at: Vector3, flip: float, frame: String, color: Color) -> void:
	Furniture.put(kit, frame, at, flip * PI / 2)
	var size := Vector2(0.3, 0.42) if frame == "pictureframe_medium" else Vector2(0.34, 0.17)
	kit.box(at + Vector3(flip * 0.09, 0, 0), Vector3(0.05, size.y, size.x), Paints.plain(color))
	kit.box(at + Vector3(flip * 0.093, -size.y * 0.3, 0), Vector3(0.05, size.y * 0.4, size.x), Paints.plain(color.darkened(0.45))) # hills


static func _stove(body: StaticBody3D, flip: float, x: float, room: Rect2) -> void:
	var stove := Stove.new(room)
	stove.name = "Stove"
	stove.position = Vector3(flip * (x - 0.38), 0.05, 0.1)
	stove.rotation.y = -flip * PI / 2
	body.add_child(stove)
	MeshKit.solid(body, stove.position + Vector3(0, 0.5, 0), Vector3(0.62, 0.9, 0.7))


const SHOPS := {
	"market": {"sign": "MARKET", "color": Color(0.62, 0.44, 0.16), "back": ["shelf", "shelf", "shelf"], "side": "shelf", "counter": "shelf",
		"goods": [Color(0.7, 0.3, 0.22), Color(0.75, 0.62, 0.3), Color(0.35, 0.5, 0.35)]},
	"pharmacy": {"sign": "PHARMACY", "color": Color(0.16, 0.45, 0.3), "back": ["medicine", "medicine", "medicine"], "side": "medicine", "counter": "",
		"goods": [Color(0.85, 0.87, 0.88), Color(0.5, 0.7, 0.66), Color(0.8, 0.5, 0.45)]},
	"police": {"sign": "POLICE", "color": Color(0.16, 0.26, 0.46), "back": ["locker", "locker", "locker"], "side": "safe", "counter": "", "goods": []},
	"sawmill": {"sign": "SAWMILL", "color": Color(0.36, 0.26, 0.17), "back": ["timber", "timber", "timber"], "side": "", "counter": "tools",
		"goods": [Color(0.62, 0.47, 0.3), Color(0.55, 0.4, 0.25)]},
}


## A sign outside, and inside shelves instead of a home. There is no bed.
static func _shop(body: StaticBody3D, kit: MeshKit, wide: float, deep: float, dice: RandomNumberGenerator, house: Dictionary, flip: float) -> void:
	var what: Dictionary = SHOPS[house.use]
	var room := TownPlan.room_of(house)
	var x := wide / 2 - Config.WALL
	var z := deep / 2 - Config.WALL
	kit.box(Vector3(0, 2.46, deep / 2 + 0.06), Vector3(2.8, 0.42, 0.1), Paints.plain(what.color))
	var words := Label3D.new()
	words.text = what.sign
	words.font_size = 96
	words.pixel_size = 0.0034
	words.outline_size = 0
	words.shaded = true
	words.position = Vector3(0, 2.46, deep / 2 + 0.12)
	body.add_child(words)
	_stove(body, flip, x, room)
	for i in 3:
		var at := Vector3((i - 1) * 3.0, 0, -z + 0.3)
		_shelf(body, kit, at, Basis(), what, dice)
		_spot(body, what.back[i], at + Vector3(0, 1.0, 0.45), house, room, i)
	if what.side != "":
		var at := Vector3(-flip * (x - 0.3), 0, 0.2)
		if what.side == "safe":
			_thing(body, kit, at + Vector3(0, 0.6, 0), Vector3(0.6, 1.2, 0.8), Paints.plain(Color(0.2, 0.23, 0.25), 0.4))
			kit.box(at + Vector3(flip * 0.32, 0.7, 0.15), Vector3(0.05, 0.16, 0.16), Paints.plain(Color(0.6, 0.6, 0.62), 0.3))
		else:
			_shelf(body, kit, at, Basis(Vector3.UP, flip * PI / 2), what, dice)
		_spot(body, what.side, at + Vector3(flip * 0.45, 1.0, 0), house, room, 3)
	var counter := Vector3(-flip * 2.9, 0, z - 1.5)
	_thing(body, kit, counter + Vector3(0, 0.5, 0), Vector3(2.4, 1.0, 0.7), Paints.photo("planks", Color(0.4, 0.3, 0.21)))
	kit.box(counter + Vector3(0, 1.02, 0), Vector3(2.5, 0.05, 0.8), Paints.plain(Color(0.62, 0.62, 0.62), 0.5))
	if what.counter != "":
		_spot(body, what.counter, counter + Vector3(0, 1.1, -0.2), house, room, 4)


## Boards with goods on them, or lockers when there are none
static func _shelf(body: StaticBody3D, kit: MeshKit, at: Vector3, turn: Basis, what: Dictionary, dice: RandomNumberGenerator) -> void:
	MeshKit.solid(body, at + Vector3(0, 0.95, 0), Vector3(2.2, 1.9, 0.5), turn)
	if what.goods.is_empty():
		for i in 3:
			kit.box(at + turn * Vector3((i - 1) * 0.74, 0.97, 0), Vector3(0.7, 1.85, 0.5), Paints.plain(Color(0.33, 0.39, 0.45), 0.5), turn)
			kit.box(at + turn * Vector3((i - 1) * 0.74 + 0.22, 1.0, 0.26), Vector3(0.04, 0.16, 0.04), Paints.plain(Color(0.7, 0.7, 0.72), 0.3), turn)
		return
	var wood := Paints.photo("planks", Color(0.4, 0.3, 0.21))
	for side: float in [-1.08, 1.08]:
		kit.box(at + turn * Vector3(side, 0.97, 0), Vector3(0.05, 1.86, 0.5), wood, turn)
	for level in 4:
		var y := 0.2 + level * 0.52
		kit.box(at + turn * Vector3(0, y, 0), Vector3(2.12, 0.04, 0.48), wood, turn)
		for i in 7 if level < 3 else 0:
			if dice.randf() < 0.45: # others have been here before
				continue
			var tall := dice.randf_range(0.14, 0.32)
			kit.box(at + turn * Vector3((i - 3) * 0.29, y + 0.02 + tall / 2, 0.04), Vector3(0.2, tall, 0.26), Paints.plain(what.goods[dice.randi() % what.goods.size()]), turn)


## The bedroom above. Bed and wardrobe are with the other furniture.
static func _upstairs(body: StaticBody3D, kit: MeshKit, wide: float, deep: float, high: float, dice: RandomNumberGenerator, house: Dictionary, flip: float) -> void:
	var room := TownPlan.room_of(house)
	var x := wide / 2 - Config.WALL
	var z := deep / 2 - Config.WALL
	var up := Config.STOREY + 0.06
	var wood := Paints.photo("planks", Color(0.37, 0.27, 0.19))
	MeshKit.solid(body, Vector3(0, high + 0.05, 0), Vector3(wide, 0.1, deep))
	# What people keep up there
	dice.randf() # so that everything else stays where it was in older saves
	var drawers := Vector3(flip * (x - 0.3), up + 0.45, 0.2)
	MeshKit.solid(body, drawers, Vector3(0.6, 0.9, 1.4))
	var look: int = house.seed % 3
	Furniture.put(kit, "cabinet_medium_decorated", drawers - Vector3(0, 0.45, 0), -flip * PI / 2, look, Vector3(0.7, 0.88, 0.6))
	var corner := Vector3(flip * (x - 0.7), up, z - 0.7)
	MeshKit.solid(body, corner + Vector3(0, 0.4, 0), Vector3(1.0, 0.8, 1.0))
	Furniture.put(kit, "armchair_pillows", corner, PI + flip * PI / 4, look)
	_spot(body, "attic", drawers + Vector3(-flip * 0.2, 0.5, 0), house, room)
	for i in 3:
		var side := dice.randf_range(0.5, 0.75)
		var crate := Breakable.new("crate", Vector3.ONE * side)
		crate.position = Vector3(-flip * (x - 0.5 - i % 2 * 0.8), up, z - 0.5 - i / 2 * 0.85)
		crate.kit = null
		crate._model = Models.put(crate, "crate", Transform3D(Basis.from_scale(Vector3(1.6, 1.9, 0.86) * side), Vector3(0, 0.01, 0)))
		MeshKit.solid(crate, Vector3(0, side / 2, 0), Vector3.ONE * side)
		body.add_child(crate)
	Furniture.put(kit, "rug_oval_A", Vector3(0, up, 0.6), 0.0, look, Vector3(0.85, 0.3, 0.85))


static func _spot(body: StaticBody3D, kind: String, at: Vector3, house: Dictionary, room: Rect2, which := 0) -> void:
	var spot := SearchSpot.new(kind, house.seed + which, room)
	spot.position = at
	body.add_child(spot)


static func _thing(body: StaticBody3D, kit: MeshKit, middle: Vector3, size: Vector3, paint: Material) -> void:
	kit.box(middle, size, paint)
	MeshKit.solid(body, middle, size)
