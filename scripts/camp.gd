class_name Camp
## Tents and what stands around them. A tent's front is +z.

const EAVE := 1.85 # half as wide as its roof
const TOP := 2.72
const LONG := 2.45 # half of it


## u along the ridge, v from the right edge over the ridge to the left one
static func _over(u: float, v: float) -> Vector3:
	var slope := absf(v - 0.5) * 2.0
	var free := pow(sin(u * PI * 3.0), 2.0) # between the poles
	var y := TOP - slope * 1.27 - sin(slope * PI) * (0.05 + 0.08 * free) - free * 0.03 + 0.008 * sin(u * 47.0 + v * 21.0)
	return Vector3(signf(0.5 - v) * slope * EAVE, y, lerpf(-LONG, LONG, u))


## u from the back to the front, h from the ground up
static func _side(side: float, u: float, h: float) -> Vector3:
	var free := pow(sin(u * PI * 3.0), 2.0)
	return Vector3(side * (1.64 + 0.09 * (1.0 - h) + 0.05 * free * sin(h * PI) + 0.012 * sin(u * 61.0 + h * 5.0)), h * 1.56, lerpf(-LONG + 0.06, LONG - 0.06, u))


static func tent(kit: MeshKit, cloth: Material, inside: Material, cross: Material) -> void:
	var wood := Paints.photo("planks", Color(0.34, 0.29, 0.22))
	var rope := Paints.plain(Color(0.5, 0.45, 0.35))
	Shapes.sheet(kit, Shapes.grid(_over, 18, 16), cloth, inside)
	for side: float in [-1.0, 1.0]:
		var wall := Shapes.grid(func(u: float, h: float) -> Vector3: return _side(side, u if side > 0 else 1.0 - u, 1.0 - h), 18, 5)
		kit.skin(wall, cloth, true)
		kit.skin(wall, inside)
		Shapes.sheet(kit, Shapes.grid(func(u: float, h: float) -> Vector3: # a flap hangs down from the roof
			return _over(u, 0.0 if side > 0 else 1.0) + Vector3(0.015 * sin(u * 50.0), -h * (0.13 + 0.02 * sin(u * 33.0)), 0), 18, 1), cloth)
		for i in 4:
			var from := _over(i / 3.0, 0.0 if side > 0 else 1.0)
			var to := Vector3(side * 2.75, 0.02, from.z * 1.04)
			Shapes.pole(kit, from, to, 0.008, rope)
			Shapes.pole(kit, to - Vector3(side * 0.03, 0.05, 0), to + Vector3(side * 0.05, 0.14, 0), 0.018, wood)
		_drift(kit, side)
		for end: float in [-1.0, 1.0]:
			Shapes.pole(kit, Vector3(side * 1.7, 0, end * (LONG - 0.03)), Vector3(side * 1.7, 1.58, end * (LONG - 0.03)), 0.03, wood)
	Shapes.pole(kit, Vector3(0, TOP - 0.05, -LONG - 0.12), Vector3(0, TOP - 0.05, LONG + 0.12), 0.035, wood)
	Shapes.pole(kit, Vector3(0, 0, -LONG + 0.12), Vector3(0, TOP, -LONG + 0.12), 0.035, wood)
	# Both ends. The front one is open in the middle
	for end: float in [-1.0, 1.0]:
		var parts := [[-1.66, 1.66, 0.0]] if end < 0 else [[-1.66, -0.5, 0.0], [0.5, 1.66, 0.0], [-0.5, 0.5, 1.95]]
		for part: Array in parts:
			var face := Shapes.grid(func(u: float, v: float) -> Vector3:
				var x := lerpf(part[0], part[1], u)
				var high := TOP - absf(x) / EAVE * 1.27 - 0.03
				return Vector3(x, lerpf(part[2], high, v), end * (LONG - 0.05 + 0.03 * sin(x * 13.0) * (1.0 - v))), 10, 5)
			kit.skin(face, cloth, end > 0)
			kit.skin(face, inside, end < 0)
	for side: float in [-1.0, 1.0]: # the flaps, tied back
		var rolls: Array[PackedVector3Array] = []
		for i in 9:
			var share := i / 8.0
			var wide := 0.09 - 0.045 * exp(-pow((share - 0.5) * 7.0, 2.0)) + 0.02 * share
			var ring := PackedVector3Array()
			for k in 11:
				var angle := k * TAU / 10
				ring.append(Vector3(side * 0.53 + cos(angle) * wide, 1.96 - share * 1.9, LONG + 0.02 + sin(angle) * wide * 0.8))
			rolls.append(ring)
		kit.skin(rolls, cloth)
		Shapes.pole(kit, Vector3(side * 0.53, 1.0, LONG + 0.02), Vector3(side * 0.53, 1.03, LONG + 0.02), 0.062, rope)
	# What is inside
	kit.box(Vector3(0, 0.03, 0), Vector3(3.3, 0.03, 4.75), Paints.cloth(Color(0.2, 0.2, 0.18)))
	for side: float in [-1.0, 1.0]:
		cot(kit, Vector3(side * 1.1, 0.03, 0.6), Paints.cloth(Color(0.24, 0.27, 0.2) if cross == null else Color(0.3, 0.38, 0.45)))
	kit.round_box(Vector3(0, 0.36, -1.9), Vector3(0.9, 0.66, 0.6), 0.02, wood)
	# Snow on it, and its crosses
	if cross == null:
		Shapes.snow(kit, func(u: float, v: float) -> Vector3: return _over(lerpf(0.01, 0.99, u), v), 24, 16, 0.12, 5)
	else:
		Shapes.snow(kit, func(u: float, v: float) -> Vector3: return _over(lerpf(0.01, 0.99, u), lerpf(0.36, 0.64, v)), 24, 8, 0.12, 5)
		for side: float in [-1.0, 1.0]:
			for size: Vector2 in [Vector2(0.36, 0.12), Vector2(0.12, 0.36)]:
				var on := Shapes.grid(func(u: float, v: float) -> Vector3:
					return _over(0.5 + (u - 0.5) * size.x, 0.5 - side * (0.33 + (v - 0.5) * size.y * 0.75)) + Vector3(side * 0.016, 0.024, 0), 6, 4)
				Shapes.sheet(kit, on, cross)
				var flat := Shapes.grid(func(u: float, v: float) -> Vector3:
					return _side(side, 0.5 + (u - 0.5) * size.x * 0.5, 0.48 + (v - 0.5) * size.y * 1.6) + Vector3(side * 0.014, 0, 0), 4, 4)
				Shapes.sheet(kit, flat, cross)


static func _drift(kit: MeshKit, side: float) -> void:
	Shapes.snow(kit, func(u: float, v: float) -> Vector3: return Vector3(side * lerpf(1.5, 2.35, v if side < 0 else 1.0 - v), 0.0, lerpf(-LONG - 0.2, LONG + 0.1, u)), 18, 7, 0.3, 3 + int(side))


## A bed of canvas between two poles
static func cot(kit: MeshKit, at: Vector3, blanket: Material) -> void:
	var steel := Paints.plain(Color(0.45, 0.46, 0.47), 0.4)
	for side: float in [-1.0, 1.0]:
		Shapes.pole(kit, at + Vector3(side * 0.32, 0.45, -1.02), at + Vector3(side * 0.32, 0.45, 1.02), 0.022, steel)
		for z: float in [-0.75, 0.75]:
			Shapes.pole(kit, at + Vector3(side * 0.32, 0.0, z - 0.12), at + Vector3(-side * 0.32, 0.45, z + 0.12), 0.014, steel)
	Shapes.sheet(kit, Shapes.grid(func(u: float, v: float) -> Vector3:
		return at + Vector3(lerpf(0.33, -0.33, v), 0.46 - 0.05 * sin(v * PI), lerpf(-0.93, 0.93, u)), 2, 6), Paints.cloth(Color(0.6, 0.57, 0.48)))
	kit.skin(Shapes.grid(func(u: float, v: float) -> Vector3:
		var over := absf(v - 0.5) * 2.0
		return at + Vector3(lerpf(0.37, -0.37, v), 0.51 - pow(over, 4.0) * 0.17 + 0.018 * sin(u * 14.0 + v * 9.0), lerpf(-0.35, 0.95, u) + 0.05 * sin(v * 6.0)), 12, 10), blanket)
	kit.round_box(at + Vector3(0, 0.49, -0.72), Vector3(0.46, 0.1, 0.3), 0.048, Paints.cloth(Color(0.72, 0.71, 0.67)))


## A box with a lid, fittings and handles. Its bottom is at y 0
static func crate(kit: MeshKit, size: Vector3, paint: Material) -> void:
	var steel := Paints.plain(Color(0.33, 0.34, 0.35), 0.5)
	var dark := Paints.plain(Color(0.05, 0.05, 0.05))
	kit.round_box(Vector3(0, size.y * 0.38, 0), Vector3(size.x, size.y * 0.74, size.z), 0.018, paint)
	kit.box(Vector3(0, size.y * 0.75, 0), Vector3(size.x - 0.03, size.y * 0.04, size.z - 0.03), dark)
	kit.round_box(Vector3(0, size.y * 0.88, 0), Vector3(size.x + 0.02, size.y * 0.23, size.z + 0.02), 0.018, paint)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			for y: float in [0.05, size.y - 0.045]:
				kit.round_box(Vector3(x * (size.x / 2 - 0.045), y, z * (size.z / 2 - 0.045)), Vector3(0.12, 0.11, 0.12), 0.015, steel)
			kit.round_box(Vector3(x * size.x * 0.28, size.y * 0.74, z * (size.z / 2 + 0.012)), Vector3(0.07, 0.15, 0.025), 0.008, steel) # latches
			Shapes.pole(kit, Vector3(x * (size.x / 2 + 0.04), size.y * 0.5, z * 0.11), Vector3(x * size.x / 2, size.y * 0.5, z * 0.11), 0.012, steel)
		Shapes.pole(kit, Vector3(x * (size.x / 2 + 0.045), size.y * 0.5, -0.12), Vector3(x * (size.x / 2 + 0.045), size.y * 0.5, 0.12), 0.016, dark)
		for z: float in [-1.0, 1.0]:
			kit.round_box(Vector3(x * size.x * 0.28, size.y * 0.37, z * (size.z / 2 + 0.006)), Vector3(0.08, size.y * 0.66, 0.02), 0.006, paint)


static func sandbags(kit: MeshKit) -> void:
	for i in 8:
		for row in 3:
			if row == 2 and i > 6:
				continue
			var turn := Basis(Vector3.UP, 0.13 * sin(i * 5.1 + row * 2.0)) * Basis(Vector3.BACK, 0.06 * sin(i * 3.3 + row))
			var tint := [Color(0.47, 0.41, 0.3), Color(0.42, 0.37, 0.28), Color(0.5, 0.45, 0.34)][(i + row * 2) % 3] as Color
			kit.round_box(Vector3(-2.66 + i * 0.74 + row % 2 * 0.37, 0.13 + row * 0.215, 0.02 * sin(i * 2.0 + row)), Vector3(0.77, 0.25, 0.46 - row * 0.02), 0.105, Paints.cloth(tint), turn)
	Shapes.snow(kit, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-2.95, 2.3, u), 0.66 + 0.025 * cos(u * 5.25 / 0.74 * TAU), lerpf(-0.21, 0.21, v)), 40, 6, 0.09, 2)
	Shapes.snow(kit, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-3.2, 3.2, u), 0, lerpf(-0.75, 0.0, v)), 20, 6, 0.24, 7)
	Shapes.snow(kit, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-3.1, 3.1, u), 0, lerpf(0.0, 0.7, v)), 20, 6, 0.2, 11)


static func flag_at(body: Node3D, at: Vector3, color: Color) -> void:
	Shapes.put(body, "flag %s" % color.to_html(), Transform3D(Basis(), at), _flag.bind(Paints.cloth(color)))


static func _flag(kit: MeshKit, paint: Material) -> void:
	var steel := Paints.plain(Color(0.5, 0.5, 0.52), 0.4)
	Shapes.pole(kit, Vector3.ZERO, Vector3(0, 4.5, 0), 0.04, steel)
	Shapes.pole(kit, Vector3.ZERO, Vector3(0, 0.12, 0), 0.14, steel)
	Figure._ball(kit, Vector3(0, 4.54, 0), Vector3.ONE * 0.13, Paints.plain(Color(0.6, 0.47, 0.22), 0.4))
	Shapes.sheet(kit, Shapes.grid(func(u: float, v: float) -> Vector3:
		return Vector3(-0.04 - u * 1.2, 4.35 - v * 0.8 - u * u * 0.22, sin(u * 8.0 + v * 1.5) * 0.11 * u), 16, 5), paint)
	Shapes.pole(kit, Vector3(-0.05, 0.9, 0.03), Vector3(-0.05, 4.4, 0.03), 0.006, Paints.plain(Color(0.7, 0.68, 0.6)))
