class_name Mine
## The old mine: a hill of rock with a tunnel, a hall and a chamber in it.
## What one bumps into are the blocks in big_places.gd. The rock seen here
## lies a little behind them.

const ROOMS: Array[Rect2] = [Rect2(-1.7, -1.5, 3.4, 12), Rect2(-8, -5, 16, 5), Rect2(-3.5, -10.5, 7, 7)] # they overlap
const WALLS: Array[Vector2] = [Vector2(1.7, 8.35), Vector2(1.7, 0), Vector2(8, 0), Vector2(8, -5), Vector2(3.5, -5), Vector2(3.5, -10.5), Vector2(-3.5, -10.5), Vector2(-3.5, -5), Vector2(-8, -5), Vector2(-8, 0), Vector2(-1.7, 0), Vector2(-1.7, 8.35)]
const SLOPE := [[1.5, -0.08], [0.7, 0.22], [0.12, 0.6], [-0.1, 1.5], [-0.25, 2.6], [-0.6, 3.7], [-1.7, 4.5]] # outwards and up, from its foot
const DOME := [[0.76, 5.5], [0.58, 6.7], [0.4, 7.7], [0.2, 8.4], [0.0, 8.6]] # share of the way from the middle, and height
const MIDDLE := Vector2(0, -2)

static var _noise: FastNoiseLite


## Between about -1 and 1, in large lumps with smaller ones on them
static func _lump(at: Vector3) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 5
		_noise.frequency = 0.24
		_noise.fractal_octaves = 3
		_noise.fractal_gain = 0.55
	return _noise.get_noise_3dv(at) * 1.7


static func _rock() -> Material:
	return Paints.photo("cliff", Color(0.25, 0.235, 0.225), 1.0, 1.4)


static func _wood() -> Material:
	return Paints.photo("planks", Color(0.27, 0.2, 0.14))


static func walls(kit: MeshKit) -> void:
	var line := PackedVector2Array()
	for i in WALLS.size() - 1:
		var steps := ceili(WALLS[i].distance_to(WALLS[i + 1]) / 0.55)
		for k in steps:
			line.append(WALLS[i].lerp(WALLS[i + 1], float(k) / steps))
	line.append(WALLS[-1])
	var rows: Array[PackedVector3Array] = []
	for i in line.size():
		var along := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var back := Vector2(-along.y, along.x) # away from the room
		var row := PackedVector3Array()
		for k in 9:
			var y := k * 0.45 * (1.0 - 0.14 * smoothstep(6.0, 7.6, line[i].y)) - 0.05 # lower at the way in
			var deep := clampf(0.2 + _lump(Vector3(line[i].x, y * 1.4, line[i].y)) * 0.42, -0.06, 0.62)
			row.append(Vector3(line[i].x + back.x * deep, y, line[i].y + back.y * deep))
		rows.append(row)
	kit.skin(rows, _rock())


static func _ceiling_at(x: float, z: float) -> Vector3:
	var room := -1.0 # how far the next wall is
	for one in ROOMS:
		room = maxf(room, minf(minf(x - one.position.x, one.end.x - x), minf(z - one.position.y, one.end.y - z)))
	var y := 3.75 - 0.95 * pow(1.0 - clampf(room / 1.4, 0.0, 1.0), 2.0) + _lump(Vector3(x, 9.0, z)) * 0.32
	return Vector3(x, minf(y, lerpf(4.4, 3.08, smoothstep(5.8, 7.2, z))), z)


static func ceiling(kit: MeshKit) -> void:
	for one: Rect2 in [Rect2(-2.4, 0.6, 4.8, 7.75), Rect2(-8.7, -5.7, 17.4, 6.4), Rect2(-4.2, -11.2, 8.4, 5.6)]:
		kit.skin(Shapes.grid(func(u: float, v: float) -> Vector3: return _ceiling_at(one.position.x + u * one.size.x, one.position.y + v * one.size.y), ceili(one.size.x / 0.6), ceili(one.size.y / 0.6)), _rock(), true)
	for one: Rect2 in [Rect2(-8.8, -11.2, 17.6, 11.8), Rect2(-2.35, -0.4, 4.7, 8.8)]:
		kit.skin(Shapes.grid(func(u: float, v: float) -> Vector3:
			var at := Vector3(one.position.x + u * one.size.x, 0, one.position.y + v * one.size.y)
			return at + Vector3(0, 0.045 + 0.03 * _lump(at * 2.0), 0), ceili(one.size.x), ceili(one.size.y)), Paints.photo("cliff", Color(0.17, 0.135, 0.11), 1.7, 0.8))
	Shapes.snow(kit, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-1.8, 1.8, v), 0.05, lerpf(7.3, 10.6, u)), 10, 8, 0.07, 3)


## Where the hill is, for each step around it and up
static func _hill_at(foot: Vector2, out: Vector2, step: int) -> Vector3:
	var near := smoothstep(2.2, 4.5, absf(foot.x)) if foot.y > 7.0 else 1.0 # calm beside the way in
	var spot := Vector2()
	var y := 0.0
	if step < SLOPE.size():
		spot = foot + out * SLOPE[step][0]
		y = SLOPE[step][1]
		if absf(foot.x) < 2.02 and foot.y > 7.0 and step < 5: # the way in
			spot = foot + out * 0.1
			y = 3.12
			near = 0.0
	else:
		var part: Array = DOME[step - SLOPE.size()]
		spot = MIDDLE + (foot - MIDDLE) * part[0]
		y = part[1]
	var lump := _lump(Vector3(spot.x, y * 1.3, spot.y) * 0.8)
	if step > 1 and step < SLOPE.size():
		spot += out * lump * 0.55 * near
	if step > 4:
		y += lump * 0.6 * near
	return Vector3(spot.x, y, spot.y)


static func hill(kit: MeshKit) -> void:
	var feet: Array[Vector2] = []
	var outs: Array[Vector2] = []
	for x: float in [-2.12, -2.0, -1.0, 0.0, 1.0, 2.0, 2.12]:
		feet.append(Vector2(x, 8.2))
		outs.append(Vector2(0, 1))
	const TURN := 1.7
	var corners: Array[Vector2] = [Vector2(12.2 - TURN, 8.2 - TURN), Vector2(12.2 - TURN, -12.2 + TURN), Vector2(-12.2 + TURN, -12.2 + TURN), Vector2(-12.2 + TURN, 8.2 - TURN), Vector2(-2.12, 8.2 - TURN)]
	for i in 5: # a side, and the corner after it
		var out := Vector2(0, 1).rotated(-i * PI / 2)
		var from := feet[-1]
		var to := corners[i] + out * TURN
		var steps := ceili(from.distance_to(to) / 1.1)
		for k in range(1, steps + 1):
			feet.append(from.lerp(to, float(k) / steps))
			outs.append(out)
		if i < 4:
			for k in range(1, 4):
				var way := out.rotated(-k * PI / 6)
				feet.append(corners[i] + way * TURN)
				outs.append(way)
	var rows: Array[PackedVector3Array] = []
	for i in feet.size():
		var row := PackedVector3Array()
		for step in SLOPE.size() + DOME.size():
			row.append(_hill_at(feet[i], outs[i], step))
		rows.append(row)
	kit.skin(rows, Paints.hillside(), true)


static func timber(kit: MeshKit) -> void:
	var wood := Paints.photo("bark", Color(0.24, 0.185, 0.14), 1.2)
	var pale := Paints.photo("planks", Color(0.34, 0.27, 0.2))
	var iron := Paints.plain(Color(0.15, 0.14, 0.14), 0.5)
	for z: float in [8.3, 6.0, 3.5, 0.9]: # frames that hold the tunnel
		for side: float in [-1.0, 1.0]:
			Shapes.pole(kit, Vector3(side * 1.62, 0, z), Vector3(side * 1.5, 2.95, z), 0.13, wood)
			Shapes.pole(kit, Vector3(side * 1.52, 2.35, z), Vector3(side * 0.95, 2.95, z), 0.07, wood)
			kit.round_box(Vector3(side * 1.51, 2.86, z), Vector3(0.34, 0.05, 0.3), 0.015, pale)
			kit.box(Vector3(side * 1.5, 2.8, z + 0.13), Vector3(0.06, 0.3, 0.015), iron)
		Shapes.pole(kit, Vector3(-1.85, 3.0, z), Vector3(1.85, 3.0, z), 0.14, wood)
	for i in 9: # boards over them, and some beside them
		if i != 6:
			kit.round_box(Vector3(-1.45 + i * 0.36, 3.17 + 0.012 * sin(i * 4.0), 4.6 + 0.2 * sin(i * 2.0)), Vector3(0.27, 0.04, 7.9), 0.012, pale, Basis(Vector3.UP, 0.012 * sin(i * 3.0)))
	for side: float in [-1.0, 1.0]:
		for i in 6:
			if i % 4 != 2:
				kit.round_box(Vector3(side * (1.75 - i * 0.02), 0.45 + i * 0.44, 7.15), Vector3(0.04, 0.3, 2.6), 0.012, pale, Basis(Vector3.RIGHT, 0.03 * sin(i * 5.0 + side)))
		for x: float in [4.3, 6.8]: # beams in the hall
			for z: float in [-0.25, -4.75]:
				Shapes.pole(kit, Vector3(side * x, 0, z), Vector3(side * x, 3.0, z), 0.12, wood)
			Shapes.pole(kit, Vector3(side * x, 3.05, 0.1), Vector3(side * x, 3.05, -5.1), 0.14, wood)
		Shapes.pole(kit, Vector3(side * 3.25, 0, -6.1), Vector3(side * 3.2, 3.0, -6.1), 0.12, wood)
	Shapes.pole(kit, Vector3(-3.6, 3.05, -6.1), Vector3(3.6, 3.05, -6.1), 0.14, wood)
	# The way in: boards against the rock, and a small roof
	for side: float in [-1.0, 1.0]:
		for i in 3:
			kit.round_box(Vector3(side * (1.88 + i * 0.24), 1.55 - i * 0.12, 8.42 + i * 0.03), Vector3(0.23, 3.1 - i * 0.24, 0.05), 0.015, pale, Basis(Vector3.BACK, 0.015 * sin(i * 3.0 + side)))
		Shapes.pole(kit, Vector3(side * 1.85, 0, 9.6), Vector3(side * 1.85, 2.95, 9.6), 0.12, wood)
		Shapes.pole(kit, Vector3(side * 1.85, 2.95, 9.85), Vector3(side * 1.85, 3.5, 8.1), 0.1, wood)
		Shapes.pole(kit, Vector3(side * 1.85, 2.3, 9.6), Vector3(side * 1.85, 3.2, 8.95), 0.06, wood)
	Shapes.pole(kit, Vector3(-2.2, 2.98, 9.6), Vector3(2.2, 2.98, 9.6), 0.11, wood)
	var lean := Basis(Vector3.RIGHT, atan2(0.55, 1.75))
	for i in 14:
		kit.round_box(Vector3(-2.15 + i * 0.33, 3.36, 9.0), Vector3(0.31, 0.04, 2.05), 0.012, pale, Basis(Vector3.UP, 0.01 * sin(i * 7.0)) * lean)
	Shapes.snow(kit, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-2.35, 2.35, u), lerpf(3.7, 3.06, v), lerpf(8.05, 9.98, v)), 18, 8, 0.17, 2, true)
	Shapes.icicles(kit, Vector3(-2.2, 3.03, 9.97), Vector3(2.2, 3.03, 9.97), 13, 4)
	for i in 2: # its name
		kit.round_box(Vector3(0, 2.7 - i * 0.2, 9.74 + i * 0.004), Vector3(1.5 - i * 0.12, 0.19, 0.035), 0.01, pale, Basis(Vector3.BACK, 0.02 - i * 0.03))
	for x: float in [-0.55, 0.55]:
		kit.box(Vector3(x, 2.86, 9.73), Vector3(0.03, 0.3, 0.012), iron)
	# A warning beside it
	Shapes.pole(kit, Vector3(2.9, 0, 9.36), Vector3(2.93, 1.95, 9.36), 0.055, wood)
	for i in 3:
		kit.round_box(Vector3(2.92, 1.75 - i * 0.2, 9.44), Vector3(1.1 - i % 2 * 0.08, 0.18, 0.03), 0.01, pale, Basis(Vector3.BACK, 0.05 + 0.02 * i))
	pickaxe(kit, Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(3.1, 0.04, -0.5)))
	pickaxe(kit, Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, -0.22), Vector3(3.6, 0.04, -0.52)))
	_shovel(kit, Transform3D(Basis(Vector3.BACK, -0.16), Vector3(-2.9, 0.04, -9.6)))


static func pickaxe(kit: MeshKit, place: Transform3D) -> void:
	var steel := Paints.plain(Color(0.2, 0.19, 0.19), 0.45)
	Shapes.pole(kit, place * Vector3.ZERO, place * Vector3(0, 0.95, 0), 0.02, _wood())
	kit.round_box(place * Vector3(0, 0.92, 0), Vector3(0.09, 0.08, 0.06), 0.015, steel, place.basis)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			kit.round_box(place * Vector3(side * (0.1 + i * 0.1), 0.915 - i * i * 0.014, 0), Vector3(0.12, 0.05 - i * 0.012, 0.04 - i * 0.008), 0.01, steel, place.basis * Basis(Vector3.BACK, -side * (0.05 + i * 0.13)))


static func _shovel(kit: MeshKit, place: Transform3D) -> void:
	var steel := Paints.plain(Color(0.23, 0.22, 0.22), 0.45)
	Shapes.pole(kit, place * Vector3(0, 0.3, 0), place * Vector3(0, 1.15, 0), 0.018, _wood())
	Shapes.pole(kit, place * Vector3(-0.07, 1.16, 0), place * Vector3(0.07, 1.16, 0), 0.017, _wood())
	var blade := Shapes.grid(func(u: float, v: float) -> Vector3: return place * Vector3((v - 0.5) * 0.24 * (1.0 - pow(1.0 - u, 4.0) * 0.8), u * 0.34, 0.04 * pow(absf(v - 0.5) * 2.0, 2.0)), 5, 4)
	Shapes.sheet(kit, blade, steel)


static func _rail_at(u: float) -> Vector2:
	if u < 0.62: # straight out, then around to where the cart stands
		return Vector2(0, lerpf(10.6, 0.7, u / 0.62))
	var share := (u - 0.62) / 0.38
	return Vector2(-5.6 * smoothstep(0.0, 1.0, share), lerpf(0.7, -4.9, share))


static func rails(kit: MeshKit) -> void:
	var iron := Paints.plain(Color(0.2, 0.15, 0.12), 0.5)
	var wood := _wood()
	var last := [Vector3.ZERO, Vector3.ZERO]
	for i in 45:
		var u := i / 44.0
		var here := _rail_at(u)
		var way := (_rail_at(minf(u + 0.01, 1.0)) - _rail_at(maxf(u - 0.01, 0.0))).normalized()
		var aside := Vector2(-way.y, way.x) * 0.36
		for side in 2:
			var spot := here + aside * (1.0 if side == 0 else -1.0)
			var at := Vector3(spot.x, 0.15, spot.y)
			if i > 0:
				Shapes.pole(kit, last[side], at, 0.03, iron)
				Shapes.pole(kit, last[side] - Vector3(0, 0.045, 0), at - Vector3(0, 0.045, 0), 0.022, iron)
			last[side] = at
		if i % 2 == 0:
			kit.round_box(Vector3(here.x, 0.06, here.y), Vector3(1.15, 0.09, 0.17), 0.015, wood, Basis(Vector3.UP, atan2(way.x, way.y) + 0.04 * sin(i * 3.0)))
	# The cart, full of ore
	var steel := Paints.photo("iron", Color(0.2, 0.15, 0.12))
	var at := Vector3(-5.6, 0, -4.2)
	for part: Array in [[false, 0.0], [true, 0.025]]:
		var rings: Array[PackedVector3Array] = []
		for ring: Array in [[0.0, 0.0, 0.36], [0.3, 0.52, 0.36], [0.36, 0.6, 0.45], [0.47, 0.76, 1.08]]:
			var row := PackedVector3Array()
			for k in 25:
				var angle := k * TAU / 24
				var x: float = signf(cos(angle)) * pow(absf(cos(angle)), 0.35) * ring[0]
				var z: float = signf(sin(angle)) * pow(absf(sin(angle)), 0.35) * ring[1]
				row.append(at + Vector3(x, ring[2], z) * Vector3(1.0 - part[1], 1, 1.0 - part[1]))
			rings.append(row)
		kit.skin(rings, steel, not part[0])
	for side: float in [-1.0, 1.0]:
		Shapes.pole(kit, at + Vector3(side * 0.44, 1.08, -0.7), at + Vector3(side * 0.44, 1.08, 0.7), 0.028, iron)
		Shapes.pole(kit, at + Vector3(-0.42, 1.08, side * 0.75), at + Vector3(0.42, 1.08, side * 0.75), 0.028, iron)
		kit.round_box(at + Vector3(side * 0.24, 0.36, 0), Vector3(0.08, 0.1, 1.5), 0.02, iron)
		for z: float in [-0.42, 0.42]:
			Shapes.pole(kit, at + Vector3(side * 0.3, 0.3, z), at + Vector3(side * 0.38, 0.3, z), 0.15, iron)
			Shapes.pole(kit, at + Vector3(side * 0.38, 0.3, z), at + Vector3(side * 0.41, 0.3, z), 0.05, steel)
		for z: float in [-0.35, 0.35]:
			kit.box(at + Vector3(side * 0.435, 0.78, z), Vector3(0.02, 0.62, 0.05), iron, Basis(Vector3.BACK, -side * 0.17))
	for z: float in [-0.42, 0.42]:
		Shapes.pole(kit, at + Vector3(-0.38, 0.3, z), at + Vector3(0.38, 0.3, z), 0.025, iron)


## Loose stones, ore in the cart, lamps and firs, once the rest stands
static func dress(place: TownBuilder, body: Node3D) -> void:
	for i in 26:
		var side := 1.0 if i % 2 else -1.0
		var at: Vector3 = [Vector3(side * 1.6, 0, 1.6 + i * 0.25), Vector3(side * (2.6 + i * 0.2), 0, -0.2), Vector3(side * (3.9 + i * 0.15), 0, -4.8), Vector3(side * 3.35, 0, -5.4 - i * 0.18)][i / 2 % 4]
		_stone(body, at, 0.24 + 0.07 * (i * 5 % 7), i, false)
	for i in 9:
		_stone(body, Vector3(-5.6 + (i % 3 - 1) * 0.24, 0.86 + 0.06 * (i % 2), -4.2 + (i / 3 - 1) * 0.42), 0.42, i, true)
	for i in 7:
		_stone(body, Vector3(-3.4 - i % 3 * 0.55, 0, 9.3 + i / 3 * 0.5), 0.5 + 0.12 * (i % 4), i, i == 3)
	for at: Vector3 in [Vector3(0, 3.05, 9.3), Vector3(0, 3.0, 3.5), Vector3(4.3, 2.95, -2.5), Vector3(-4.3, 2.95, -2.5)]:
		Models.furnish(body, "ceiling_lamp", at, at.z, {}, 0.7)
	for spot: Array in [[Vector2(-7.5, -8), 5.5], [Vector2(-3.8, -10.2), 4.6], [Vector2(5.4, -8.8), 6.2], [Vector2(8.4, -4.2), 4.4], [Vector2(-8.8, 0.4), 5.0], [Vector2(3.0, -5.6), 3.6], [Vector2(6.6, 2.4), 3.4], [Vector2(-5.2, 3.4), 3.0]]:
		var fir := MeshInstance3D.new()
		fir.mesh = place._tree_mesh()
		fir.transform = Transform3D(Basis(Vector3.UP, spot[1] * 3.0).scaled(Vector3.ONE * spot[1]), Vector3(spot[0].x, _height(spot[0]) - 0.25, spot[0].y))
		body.add_child(fir)
	for words: Array in [["Mine", Vector3(0, 2.61, 9.775), 0.0036, 0.0], ["Danger\nKeep out", Vector3(2.92, 1.56, 9.465), 0.0019, 0.05]]:
		Shapes.words(body, words[0], Transform3D(Basis(Vector3.BACK, words[3]), words[1]), words[2])


static func _height(at: Vector2) -> float: # of the hill, about
	var far := maxf(absf(at.x - MIDDLE.x) / 12.2, absf(at.y - MIDDLE.y) / 10.2)
	for i in DOME.size() - 1:
		if far > DOME[i + 1][0]:
			return lerpf(DOME[i + 1][1], DOME[i][1], clampf((far - DOME[i + 1][0]) / (DOME[i][0] - DOME[i + 1][0]), 0.0, 1.3))
	return DOME[-1][1]


static func _stone(body: Node3D, at: Vector3, size: float, turn: int, ore: bool) -> void:
	var one := Models.put(body, "rock_a" if turn % 2 else "rock_b", Transform3D(Basis(Vector3.UP, turn * 2.1) * Basis.from_scale(Vector3(1.0, 0.75, 0.85) * size / (Vector3(0.32, 0.144, 0.169) if turn % 2 else Vector3(0.145, 0.033, 0.074))), at - Vector3(0, 0.05, 0)), {"color_left": 0.25, "rust": 1.0} if ore else {"color_left": 0.25, "tint": Color(0.75, 0.7, 0.66)})
	one.visibility_range_end = 45.0
