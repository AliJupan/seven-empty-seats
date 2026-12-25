class_name BigPlaces
## Places there is only one of in a world: an old mine, a train station and a
## radio tower. Each has a danger of its own and something one finds nowhere
## else. The front of all of them is +z.

const NAMES := {"mine": "an old mine", "station": "a train station", "tower": "a radio tower"}
const SIGNS := {"mine": "Mine", "station": "Station", "tower": "Radio tower"}
const COLORS := {"mine": Color(0.95, 0.62, 0.3), "station": Color(0.75, 0.7, 1.0), "tower": Color(1.0, 0.45, 0.4)}
const HALL := Rect2(-8, -12, 16, 20) # of the mine, seen from above


static func build(place: TownBuilder, body: Node3D, kit: MeshKit, what: Dictionary) -> void:
	match what.kind:
		"mine": _mine(place, body, kit, what)
		"station": _station(place, body, kit, what)
		"tower": _tower(place, body, kit, what)


static func _block(body: Node3D, kit: MeshKit, from: Vector3, to: Vector3, paint: Material) -> void:
	kit.box((from + to) / 2, to - from, paint)
	MeshKit.solid(body, (from + to) / 2, to - from)


# A tunnel that leads to a hall with iron, and a chamber behind it

static func _mine(place: TownBuilder, body: Node3D, kit: MeshKit, what: Dictionary) -> void:
	var rock := Paints.photo("cliff", Color(0.34, 0.34, 0.36))
	var dark := Paints.photo("cliff", Color(0.27, 0.255, 0.25))
	var wood := Paints.photo("planks", Color(0.4, 0.29, 0.19))
	var iron := Paints.plain(Color(0.3, 0.29, 0.3), 0.45)
	const TOP := 3.2
	_block(body, kit, Vector3(-12, 0, 0), Vector3(-1.7, TOP, 8), dark)
	_block(body, kit, Vector3(1.7, 0, 0), Vector3(12, TOP, 8), dark)
	_block(body, kit, Vector3(-12, 0, -5), Vector3(-8, TOP, 0), dark)
	_block(body, kit, Vector3(8, 0, -5), Vector3(12, TOP, 0), dark)
	_block(body, kit, Vector3(-12, 0, -12), Vector3(-3.5, TOP, -5), dark)
	_block(body, kit, Vector3(3.5, 0, -12), Vector3(12, TOP, -5), dark)
	_block(body, kit, Vector3(-3.5, 0, -12), Vector3(3.5, TOP, -10.5), dark)
	_block(body, kit, Vector3(-12, TOP, -12), Vector3(12, TOP + 0.6, 8), rock)
	kit.box(Vector3(0, 0.0, -2), Vector3(23.6, 0.05, 19.6), Paints.rough(Color(0.27, 0.24, 0.22), 0.9))
	# The hill above and around it
	var hill := SphereMesh.new()
	hill.radius = 1.0
	hill.height = 1.0
	hill.is_hemisphere = true
	hill.radial_segments = 48
	hill.rings = 18
	var mound := MeshInstance3D.new()
	mound.mesh = TownBuilder._lumpy(hill, 0.07, Paints.snow())
	mound.transform = Transform3D(Basis.from_scale(Vector3(13.6, 5.6, 11.6)), Vector3(0, 3.7, -2))
	body.add_child(mound)
	for i in 15: # boulders along three sides, and beside the way in
		var at: Vector3 = [Vector3(-12.8, 0, -12 + i * 4.6), Vector3(12.8, 0, -12 + (i - 5) * 4.6), Vector3(-11 + (i - 10) * 5.5, 0, -14.4)][i / 5]
		_boulder(body, at, Vector3(4.6 + i % 3, 4.4 + i % 2 * 0.9, 5.2), i)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			_boulder(body, Vector3(side * (4.4 + i * 3.2), 0, 7.9), Vector3(4.0, 4.1 + i * 0.5, 3.0), i + int(side))
	kit.box(Vector3(0, TOP + 0.45, 7.9), Vector3(6.5, 1.0, 1.0), rock)
	kit.box(Vector3(0, TOP + 1.0, 7.9), Vector3(6.3, 0.25, 1.3), Paints.snow())
	# Timber that holds it up, rails and a cart
	for z: float in [8.2, 4.4, 0.6]:
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(side * 1.55, 1.5, z), Vector3(0.24, 3.0, 0.24), wood)
		kit.box(Vector3(0, 3.0, z), Vector3(3.7, 0.28, 0.3), wood)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * 0.42, 0.07, 3.6), Vector3(0.07, 0.09, 12.6), iron)
	for i in 11:
		kit.box(Vector3(0, 0.035, 9.4 - i * 1.15), Vector3(1.3, 0.05, 0.2), wood)
	kit.box(Vector3(-5.6, 0.65, -4.2), Vector3(1.0, 0.75, 1.5), iron)
	kit.box(Vector3(-5.6, 1.04, -4.2), Vector3(0.8, 0.1, 1.3), Paints.plain(Color(0.45, 0.27, 0.18)))
	MeshKit.solid(body, Vector3(-5.6, 0.55, -4.2), Vector3(1.0, 1.1, 1.5))
	kit.box(Vector3(2.9, 1.7, 9.4), Vector3(1.5, 0.6, 0.06), wood, Basis(Vector3.BACK, 0.07))
	kit.box(Vector3(2.9, 0.8, 9.36), Vector3(0.1, 1.6, 0.1), wood)
	# Iron in the walls
	var number := 0
	for at: Vector3 in [Vector3(-7.6, 0, -1.2), Vector3(-7.6, 0, -3.4), Vector3(7.6, 0, -1.0), Vector3(7.6, 0, -3.6), Vector3(5.0, 0, -4.7), Vector3(-3.1, 0, -8.0), Vector3(3.1, 0, -7.4), Vector3(-1.9, 0, -10.1)]:
		_vein(place, body, at, number)
		number += 1
	Landmarks._crate(body, kit, Vector3(1.6, 0, -9.7), Vector3(1.2, 0.65, 0.7), wood, 0.0)
	Landmarks._spot(place, body, "miner", Vector3(1.6, 0.75, -9.5), what)


static func _boulder(body: Node3D, at: Vector3, size: Vector3, turn: int) -> void:
	var flat := turn % 2 == 0
	var unit := Vector3(0.32, 0.144, 0.169) if flat else Vector3(0.145, 0.033, 0.074)
	Models.put(body, "rock_a" if flat else "rock_b", Transform3D(Basis(Vector3.UP, turn * PI) * Basis.from_scale(size / unit), at - Vector3(0, 0.4, 0)), {"snow": 1.0, "color_left": 0.25})


static func _vein(place: TownBuilder, body: Node3D, at: Vector3, number: int) -> void:
	var vein := Breakable.new("vein", Vector3(1.1, 1.4, 1.1))
	vein.transform = body.transform * Transform3D(Basis(Vector3.UP, number * 0.9), at)
	vein.kit = null
	vein._model = Models.put(vein, "rock_a", Transform3D(Basis.from_scale(Vector3(4.2, 12.5, 7.2)), Vector3(0, -0.1, 0)), {"color_left": 0.25, "rust": 1.0})
	MeshKit.solid(vein, Vector3(0, 0.7, 0), Vector3(1.0, 1.4, 1.0))
	place.add_child(vein)
	place._know(vein)


# A train that never left. One of its cars is locked

static func _station(place: TownBuilder, body: Node3D, kit: MeshKit, what: Dictionary) -> void:
	var iron := Paints.plain(Color(0.13, 0.14, 0.15), 0.55)
	# The engine, two cars for people, and one for freight
	for car in 4:
		var x := -12.0 + car * 7.9
		MeshKit.solid(body, Vector3(x, 1.9, -4.0), Vector3(7.3, 3.8, 2.5))
		var kind := ["train engine", "train passenger", "train passenger", "train freight"][car] as String
		Shapes.put(body, kind, Transform3D(Basis(), Vector3(x, 0, -4.0)), [Train.engine, Train.passenger, Train.passenger, Train.freight][car])
	for part: Array in Landmarks.parts_of("station").slice(3):
		Shapes.put(body, part[0], Transform3D(), part[1])
	for i in 5:
		MeshKit.solid(body, Vector3(-10.0 + i * 5.0, 1.6, 0.6), Vector3(0.2, 3.2, 0.2))
	for x: float in [-7.5, 2.5]:
		kit.piece("station bench", Transform3D(Basis(), Vector3(x, 0.03, 0.7)), Train.bench)
		MeshKit.solid(body, Vector3(x, 0.5, 0.75), Vector3(2.0, 1.0, 0.5))
	# Its sign and a clock, which hang from the roof
	kit.round_box(Vector3(0, 2.7, 0.6), Vector3(2.5, 0.56, 0.08), 0.02, Paints.plain(Color(0.75, 0.75, 0.72), 0.6))
	kit.round_box(Vector3(0, 2.7, 0.6), Vector3(2.4, 0.46, 0.09), 0.02, Paints.plain(Color(0.06, 0.13, 0.27), 0.5))
	for x: float in [-1.0, 1.0]:
		Shapes.pole(kit, Vector3(x, 2.95, 0.6), Vector3(x, 3.15, 0.6), 0.015, iron)
	Shapes.pole(kit, Vector3(5.0, 2.7, 0.5), Vector3(5.0, 2.7, 0.7), 0.33, iron)
	Shapes.pole(kit, Vector3(5.0, 3.0, 0.6), Vector3(5.0, 3.15, 0.6), 0.03, iron)
	for turn: float in [0.0, PI]:
		var front := Basis(Vector3.UP, turn)
		Models.furnish(body, "clock", Vector3(5.0, 2.7, 0.6) + front * Vector3(0, 0, 0.09), turn, {}, 1.75)
		var words := Label3D.new()
		words.text = "Station"
		words.font_size = 96
		words.pixel_size = 0.0034
		words.outline_size = 0
		words.shaded = true
		words.transform = Transform3D(front, Vector3(0, 2.7, 0.6) + front * Vector3(0, 0, 0.055))
		body.add_child(words)
	for x: float in [-5.0, 7.5]:
		Models.furnish(body, "ceiling_lamp", Vector3(x, 3.3, -0.6))
	# Luggage nobody came back for
	for i in 7:
		var color: Color = [Color(0.27, 0.11, 0.08), Color(0.3, 0.19, 0.1), Color(0.13, 0.19, 0.22), Color(0.42, 0.33, 0.21)][i % 4]
		var place_ := Transform3D(Basis(Vector3.UP, i * 0.8), Vector3(-4.6 + i % 4 * 0.75 + (8.6 if i > 3 else 0.0), 0.08, -0.7 + i % 2 * 0.5))
		if i % 3 == 2: # has fallen over
			place_ = place_ * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.1, -0.2))
		kit.piece("suitcase %d" % (i % 4), place_, Train.suitcase.bind(Paints.cloth(color)))
	for i in 2:
		Landmarks._spot(place, body, "luggage", Vector3([-3.5, 5.0][i], 0.6, -0.4), what, i + 1)
	Landmarks._spot(place, body, "freight", Vector3(10.0, 0.9, -2.2), what)
	var car_door := Secret.new("freight")
	car_door.position = Vector3(11.7, 1.3, -2.5)
	body.add_child(car_door)
	car_door.out = body.transform * Vector3(11.7, 0.05, -1.6)
	place.add_secret(car_door, place.spots[-1])


# Seen from far away. What it sends is heard from far away too

static func _tower(place: TownBuilder, body: Node3D, kit: MeshKit, what: Dictionary) -> void:
	var red := Paints.plain(Color(0.68, 0.15, 0.12), 0.5)
	var white := Paints.plain(Color(0.88, 0.88, 0.86), 0.5)
	var iron := Paints.plain(Color(0.35, 0.37, 0.4), 0.4)
	var stone := Paints.rough(Color(0.5, 0.51, 0.54), 0.7)
	const HIGH := 44.0
	const PARTS := 11
	for i in PARTS:
		var y := HIGH / PARTS * i
		var next := HIGH / PARTS * (i + 1)
		var wide := lerpf(2.4, 0.35, float(i) / PARTS)
		var above := lerpf(2.4, 0.35, float(i + 1) / PARTS)
		var paint := red if i % 2 == 0 else white
		for k in 4:
			var turn := Basis(Vector3.UP, k * PI / 2)
			_bar(kit, turn * Vector3(wide, y, wide), turn * Vector3(above, next, above), 0.17, paint)
			_bar(kit, turn * Vector3(wide, y, wide), turn * Vector3(above, next, -above), 0.08, paint)
			_bar(kit, turn * Vector3(above, next, above), turn * Vector3(above, next, -above), 0.08, paint)
	for k in 4:
		var foot := Basis(Vector3.UP, k * PI / 2) * Vector3(2.4, 0.2, 2.4)
		kit.box(foot, Vector3(0.9, 0.5, 0.9), stone)
		MeshKit.solid(body, foot + Vector3(0, 0.8, 0), Vector3(0.6, 2.0, 0.6))
	kit.box(Vector3(0, HIGH + 1.5, 0), Vector3(0.1, 3.4, 0.1), white)
	for y: float in [22.0, HIGH + 3.2]:
		var light := MeshInstance3D.new()
		var glow := MeshKit.new()
		Figure._ball(glow, Vector3.ZERO, Vector3(0.7, 0.7, 0.7), Paints.glow(Color(1.0, 0.12, 0.08), 4.0))
		light.mesh = glow.build()
		light.position = Vector3(0, y, 0)
		body.add_child(light)
		var blink := light.create_tween().set_loops() if light.is_inside_tree() else null
		if blink:
			blink.tween_property(light, "visible", true, 0.0)
			blink.tween_interval(1.1)
			blink.tween_property(light, "visible", false, 0.0)
			blink.tween_interval(0.9)
	# The hut with the transmitter in front of it
	_block(body, kit, Vector3(-6.8, 0, -2.0), Vector3(-3.4, 2.7, 1.4), stone)
	kit.box(Vector3(-5.1, 2.8, -0.3), Vector3(3.8, 0.24, 3.8), Paints.snow())
	kit.box(Vector3(-6.0, 1.05, 1.42), Vector3(0.9, 2.1, 0.06), Paints.plain(Color(0.2, 0.26, 0.3)))
	kit.box(Vector3(-4.3, 1.2, 1.55), Vector3(1.2, 1.5, 0.35), iron)
	for i in 6:
		Figure._ball(kit, Vector3(-4.65 + i % 3 * 0.35, 1.45 - i / 3 * 0.3, 1.74), Vector3(0.14, 0.14, 0.06), [red, white, Paints.plain(Color(0.25, 0.6, 0.3))][i % 3])
	kit.box(Vector3(-4.3, 1.78, 1.74), Vector3(0.9, 0.2, 0.04), Paints.plain(Color(0.1, 0.12, 0.12), 0.3))
	Landmarks._crate(body, kit, Vector3(-2.2, 0, 3.6), Vector3(1.0, 0.6, 0.7), Paints.rough(Color(0.3, 0.36, 0.42), 0.7), 0.3)
	Landmarks._spot(place, body, "engineer", Vector3(-2.2, 0.7, 3.6), what)
	var panel := Secret.new("transmitter")
	panel.position = Vector3(-4.3, 1.2, 1.9)
	body.add_child(panel)
	place.add_secret(panel, null)
	# A fence with a gap in front
	for side: float in [-1.0, 1.0]:
		_fence(body, kit, Vector3(side * 9, 0, -7), Vector3(side * 9, 0, 8))
		_fence(body, kit, Vector3(side * 9, 0, 8), Vector3(side * 2, 0, 8))
	_fence(body, kit, Vector3(-9, 0, -7), Vector3(9, 0, -7))


static func _bar(kit: MeshKit, from: Vector3, to: Vector3, thick: float, paint: Material) -> void:
	var way := to - from
	var side := way.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	kit.box((from + to) / 2, Vector3(thick, way.length(), thick), paint, Basis(side, way.normalized(), side.cross(way.normalized())))


static func _fence(body: Node3D, kit: MeshKit, from: Vector3, to: Vector3) -> void:
	var long := from.distance_to(to)
	var turn := Basis(Vector3.UP, atan2(-(to - from).z, (to - from).x))
	var iron := Paints.plain(Color(0.5, 0.52, 0.55), 0.45)
	for y: float in [0.35, 1.0, 1.65]:
		kit.box((from + to) / 2 + Vector3(0, y, 0), Vector3(long, 0.05, 0.05), iron, turn)
	for i in int(long / 0.5) + 1:
		var post := i % 5 == 0
		kit.box(from.move_toward(to, i * 0.5) + Vector3(0, 0.95 if post else 0.85, 0), Vector3(0.1 if post else 0.035, 1.9 if post else 1.65, 0.1 if post else 0.035), iron)
	MeshKit.solid(body, (from + to) / 2 + Vector3(0, 0.95, 0), Vector3(long, 1.9, 0.12), turn)
