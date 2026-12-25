class_name RadioTower
## The radio tower, the hut with the transmitter and the fence around both.

const HIGH := 44.0
const PARTS := 11


static func _wide(y: float) -> float:
	return lerpf(2.4, 0.35, y / HIGH)


static func _steel() -> Material:
	return Paints.plain(Color(0.32, 0.33, 0.34), 0.45)


static func lower(kit: MeshKit) -> void:
	_mast(kit, 0, 5)
	_deck(kit, 20.0)
	for k in 4:
		var foot := Basis(Vector3.UP, k * PI / 2) * Vector3(2.4, 0, 2.4)
		kit.round_box(foot + Vector3(0, 0.2, 0), Vector3(1.0, 0.56, 1.0), 0.05, Paints.photo("concrete", Color(0.4, 0.4, 0.39)))
		kit.box(foot + Vector3(0, 0.5, 0), Vector3(0.5, 0.04, 0.5), _steel())
		for bolt in 4:
			var at := foot + Basis(Vector3.UP, bolt * PI / 2) * Vector3(0.18, 0.54, 0.18)
			Shapes.pole(kit, at, at + Vector3(0, 0.07, 0), 0.025, _steel())
		Shapes.snow(kit, func(u: float, v: float) -> Vector3: return foot + Vector3(lerpf(-1.1, 1.1, v), 0, lerpf(-1.1, 1.1, u)), 9, 9, 0.24, k)


static func upper(kit: MeshKit) -> void:
	_mast(kit, 5, PARTS)
	_deck(kit, 36.0)
	var steel := _steel()
	var white := Paints.plain(Color(0.66, 0.66, 0.63), 0.6)
	Shapes.pole(kit, Vector3(0, HIGH - 0.3, 0), Vector3(0, HIGH + 3.0, 0), 0.05, white)
	for i in 4: # antennas
		var at := Basis(Vector3.UP, i * PI / 2) * Vector3(0.75, HIGH - 1.0, 0)
		Shapes.pole(kit, Vector3(at.x * 0.4, at.y, at.z * 0.4), at, 0.03, steel)
		Shapes.pole(kit, at - Vector3(0, 0.6, 0), at + Vector3(0, 2.2, 0), 0.025, white)
	for one: Array in [[24.5, 0.5, 0.75], [29.0, 2.4, 0.6], [33.0, -1.2, 0.85], [38.5, 1.3, 0.5]]: # round ones that aim at other towers
		var turn := Basis(Vector3.UP, one[1])
		var near := _wide(one[0]) * 1.1
		var middle := Vector3(0, one[0], 0)
		Shapes.pole(kit, middle + turn * Vector3(0, 0, near - 0.2), middle + turn * Vector3(0, 0, near + 0.3), 0.06, steel)
		Shapes.pole(kit, middle + turn * Vector3(0, 0, near + 0.25), middle + turn * Vector3(0, 0, near + 0.7), one[2], white)


## Four legs, with crossed bars on each side. A ladder leads up inside.
static func _mast(kit: MeshKit, from: int, to: int) -> void:
	var red := Paints.plain(Color(0.42, 0.075, 0.055), 0.6)
	var white := Paints.plain(Color(0.68, 0.67, 0.64), 0.6)
	var steel := _steel()
	for i in range(from, to):
		var y := HIGH / PARTS * i
		var next := HIGH / PARTS * (i + 1)
		var wide := _wide(y)
		var above := _wide(next)
		var paint := red if i % 2 == 0 else white
		for k in 4:
			var turn := Basis(Vector3.UP, k * PI / 2)
			var legs := [turn * Vector3(wide, y, wide), turn * Vector3(above, next, above), turn * Vector3(wide, y, -wide), turn * Vector3(above, next, -above)]
			Shapes.pole(kit, legs[0], legs[1], lerpf(0.11, 0.05, float(i) / PARTS), paint)
			BigPlaces._bar(kit, legs[0], legs[3], 0.06, paint)
			BigPlaces._bar(kit, legs[2], legs[1], 0.06, paint)
			BigPlaces._bar(kit, legs[1], legs[3], 0.065, paint)
			var cross: Vector3 = (legs[0] * above + legs[3] * wide) / (above + wide)
			kit.round_box(cross, Vector3(0.05, 0.26, 0.26), 0.015, paint, turn) # where bars meet
			kit.round_box(legs[1], Vector3(0.24, 0.2, 0.24), 0.03, paint, turn)
			if i < 5: # shorter bars in the wide part
				BigPlaces._bar(kit, (legs[0] + legs[1]) / 2, cross, 0.045, paint)
				BigPlaces._bar(kit, (legs[2] + legs[3]) / 2, cross, 0.045, paint)
		for side: float in [-0.22, 0.22]:
			Shapes.pole(kit, Vector3(side, y + (0.3 if i == 0 else 0.0), 0.1), Vector3(side, next, 0.1), 0.022, steel)
		for k in 11:
			kit.box(Vector3(0, y + 0.45 + k * 0.36, 0.1), Vector3(0.44, 0.022, 0.022), steel)
		for k in 3: # cables
			Shapes.pole(kit, Vector3(0.34 + k * 0.05, y, 0.1), Vector3(0.34 + k * 0.05, next, 0.1), 0.02, Paints.plain(Color(0.03, 0.03, 0.03), 0.6))
		BigPlaces._bar(kit, Vector3(-above, next, 0.1), Vector3(above, next, 0.1), 0.05, steel)


static func _deck(kit: MeshKit, y: float) -> void:
	var steel := _steel()
	var half := _wide(y) + 0.75
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * (half - 0.4), y, 0), Vector3(0.8, 0.05, half * 2), steel)
		kit.box(Vector3(0, y, side * (half - 0.4)), Vector3(half * 2, 0.05, 0.8), steel)
	for k in 4:
		var turn := Basis(Vector3.UP, k * PI / 2)
		for high: float in [0.5, 1.05]:
			Shapes.pole(kit, turn * Vector3(-half, y + high, half), turn * Vector3(half, y + high, half), 0.022, steel)
		for i in 4:
			var x := lerpf(-half, half, i / 4.0)
			Shapes.pole(kit, turn * Vector3(x, y, half), turn * Vector3(x, y + 1.05, half), 0.022, steel)


static func hut(kit: MeshKit) -> void:
	var stone := Paints.photo("plaster", Color(0.45, 0.45, 0.43))
	var concrete := Paints.photo("concrete", Color(0.33, 0.33, 0.33))
	var steel := _steel()
	var dark := Paints.plain(Color(0.05, 0.055, 0.06), 0.5)
	var middle := Vector3(-5.1, 0, -0.3)
	kit.box(middle + Vector3(0, 1.32, 0), Vector3(3.4, 2.76, 3.4), stone)
	kit.box(middle + Vector3(0, 0.12, 0), Vector3(3.5, 0.28, 3.5), concrete)
	for side: float in [-1.0, 1.0]: # corners
		for deep: float in [-1.0, 1.0]:
			kit.box(middle + Vector3(side * 1.66, 1.35, deep * 1.66), Vector3(0.16, 2.7, 0.16), concrete)
	kit.round_box(middle + Vector3(0, 2.76, 0.05), Vector3(3.9, 0.14, 3.95), 0.02, concrete)
	kit.box(middle + Vector3(0, 2.72, 2.03), Vector3(3.9, 0.1, 0.06), steel)
	Shapes.snow(kit, func(u: float, v: float) -> Vector3: return middle + Vector3(lerpf(-1.98, 1.98, v), 2.82, lerpf(-1.95, 2.05, u)), 16, 14, 0.24, 6)
	Shapes.icicles(kit, middle + Vector3(-1.85, 2.68, 2.03), middle + Vector3(1.85, 2.68, 2.03), 11, 3)
	for side: float in [-1.0, 1.0]: # snow against its walls
		Shapes.snow(kit, func(u: float, v: float) -> Vector3: return middle + Vector3(side * lerpf(1.5, 2.5, v if side < 0 else 1.0 - v), 0, lerpf(-1.9, 1.9, u)), 12, 7, 0.38, 2 + int(side))
	# A steel door
	var door := Paints.lacquer(Color(0.15, 0.2, 0.22))
	kit.round_box(Vector3(-6.0, 1.1, 1.41), Vector3(1.02, 2.2, 0.08), 0.015, steel)
	kit.round_box(Vector3(-6.0, 1.08, 1.44), Vector3(0.9, 2.08, 0.06), 0.015, door)
	for i in 5:
		kit.box(Vector3(-6.0, 0.4 + i * 0.06, 1.475), Vector3(0.5, 0.025, 0.012), dark)
	kit.round_box(Vector3(-5.66, 1.05, 1.5), Vector3(0.05, 0.16, 0.05), 0.015, steel)
	for y: float in [0.4, 1.8]:
		Shapes.pole(kit, Vector3(-6.46, y - 0.07, 1.47), Vector3(-6.46, y + 0.07, 1.47), 0.022, steel)
	kit.round_box(Vector3(-6.0, 1.62, 1.475), Vector3(0.3, 0.26, 0.012), 0.005, Paints.plain(Color(0.65, 0.5, 0.08), 0.6))
	BigPlaces._bar(kit, Vector3(-5.97, 1.72, 1.485), Vector3(-6.03, 1.62, 1.485), 0.02, dark) # a flash
	BigPlaces._bar(kit, Vector3(-6.03, 1.625, 1.485), Vector3(-5.97, 1.615, 1.485), 0.02, dark)
	BigPlaces._bar(kit, Vector3(-5.97, 1.62, 1.485), Vector3(-6.03, 1.52, 1.485), 0.02, dark)
	Shapes.pole(kit, Vector3(-6.0, 2.45, 1.4), Vector3(-6.0, 2.45, 1.56), 0.09, steel) # a lamp over it
	kit.round_box(Vector3(-6.0, 2.42, 1.62), Vector3(0.2, 0.16, 0.14), 0.05, Paints.plain(Color(0.6, 0.6, 0.55), 0.15))
	Train._window(kit, Vector3(-3.385, 1.75, -0.6), Vector2(0.8, 0.6), steel, Basis(Vector3.UP, PI / 2))
	kit.round_box(Vector3(-3.3, 0.75, 0.75), Vector3(0.32, 0.7, 0.8), 0.03, steel) # cools the room
	for i in 6:
		kit.box(Vector3(-3.135, 0.55 + i * 0.075, 0.75), Vector3(0.012, 0.03, 0.62), dark)
	# Cables on a tray, from the hut to the tower
	for z: float in [-0.15, 0.15]:
		kit.box(Vector3(-1.85, 2.45, z), Vector3(3.2, 0.06, 0.03), steel)
	for i in 9:
		kit.box(Vector3(-3.3 + i * 0.36, 2.44, 0), Vector3(0.03, 0.03, 0.3), steel)
	for i in 3:
		Shapes.pole(kit, Vector3(-3.45, 2.49, -0.08 + i * 0.08), Vector3(0.36, 2.49, -0.08 + i * 0.08), 0.025, dark)
	_transmitter(kit)


static func _transmitter(kit: MeshKit) -> void:
	var grey := Paints.lacquer(Color(0.3, 0.34, 0.33))
	var steel := _steel()
	var dark := Paints.plain(Color(0.045, 0.05, 0.055), 0.5)
	var at := Vector3(-4.3, 1.2, 1.55)
	kit.round_box(at, Vector3(1.2, 1.5, 0.35), 0.03, grey)
	kit.round_box(at + Vector3(0, 0.82, 0.05), Vector3(1.3, 0.06, 0.52), 0.02, steel, Basis(Vector3.RIGHT, 0.12))
	kit.round_box(at + Vector3(0, 0.05, 0.17), Vector3(1.08, 1.32, 0.03), 0.012, Paints.plain(Color(0.2, 0.23, 0.23), 0.6))
	for x: float in [-0.32, 0.06]: # dials
		Shapes.pole(kit, at + Vector3(x, 0.45, 0.17), at + Vector3(x, 0.45, 0.205), 0.15, dark)
		Shapes.pole(kit, at + Vector3(x, 0.45, 0.2), at + Vector3(x, 0.45, 0.209), 0.125, Paints.plain(Color(0.68, 0.66, 0.56), 0.3))
		BigPlaces._bar(kit, at + Vector3(x, 0.4, 0.213), at + Vector3(x - 0.07, 0.49, 0.213), 0.008, dark)
		for i in 7:
			var angle := deg_to_rad(30 + i * 20)
			kit.box(at + Vector3(x + cos(angle) * 0.1, 0.42 + sin(angle) * 0.1, 0.211), Vector3(0.018, 0.005, 0.003), dark, Basis(Vector3.BACK, angle))
	kit.round_box(at + Vector3(0.37, 0.45, 0.19), Vector3(0.2, 0.26, 0.02), 0.008, dark)
	for i in 6: # lamps, switches and knobs
		var x := -0.42 + i * 0.165
		var color: Color = [Color(0.5, 0.05, 0.03), Color(0.55, 0.38, 0.05), Color(0.06, 0.32, 0.1)][i % 3]
		Shapes.pole(kit, at + Vector3(x, 0.18, 0.18), at + Vector3(x, 0.18, 0.21), 0.028, steel)
		Shapes.pole(kit, at + Vector3(x, 0.18, 0.2), at + Vector3(x, 0.18, 0.222), 0.02, Paints.plain(color, 0.2))
		Shapes.pole(kit, at + Vector3(x, 0.03, 0.18), at + Vector3(x, 0.03, 0.2), 0.025, steel)
		Shapes.pole(kit, at + Vector3(x, 0.03, 0.19), at + Vector3(x, 0.03 + (0.03 if i % 2 else -0.03), 0.24), 0.008, steel)
	for x: float in [-0.35, -0.1]:
		Shapes.pole(kit, at + Vector3(x, -0.17, 0.18), at + Vector3(x, -0.17, 0.235), 0.055, dark)
		kit.box(at + Vector3(x, -0.145, 0.237), Vector3(0.008, 0.04, 0.004), Paints.plain(Color(0.7, 0.7, 0.68)))
	kit.round_box(at + Vector3(0.28, -0.2, 0.2), Vector3(0.28, 0.3, 0.05), 0.012, dark) # where the battery goes
	for x: float in [0.2, 0.36]:
		Shapes.pole(kit, at + Vector3(x, -0.15, 0.22), at + Vector3(x, -0.15, 0.25), 0.025, Paints.plain(Color(0.5, 0.05, 0.03) if x < 0.3 else Color(0.02, 0.02, 0.02), 0.4))
	for i in 6:
		kit.box(at + Vector3(-0.2, -0.42 - i * 0.035, 0.187), Vector3(0.55, 0.014, 0.006), dark)
	Shapes.pole(kit, at + Vector3(0.4, -0.72, 0), at + Vector3(0.4, -1.2, 0), 0.035, steel)
	Shapes.pole(kit, at + Vector3(0.4, 0.8, -0.05), at + Vector3(0.4, 1.45, -0.05), 0.035, steel)


## Wire mesh between posts, with barbed wire on top
static func fence(kit: MeshKit) -> void:
	var steel := Paints.plain(Color(0.4, 0.41, 0.42), 0.45)
	for line: Array in [[Vector3(-9, 0, -7), Vector3(-9, 0, 8)], [Vector3(9, 0, -7), Vector3(9, 0, 8)], [Vector3(-9, 0, 8), Vector3(-2, 0, 8)], [Vector3(9, 0, 8), Vector3(2, 0, 8)], [Vector3(-9, 0, -7), Vector3(9, 0, -7)]]:
		var from: Vector3 = line[0]
		var to: Vector3 = line[1]
		var up := Vector3.UP
		var parts := roundi(from.distance_to(to) / 2.5)
		kit.skin(Shapes.grid(func(u: float, v: float) -> Vector3: return from.lerp(to, u) + up * (0.03 + v * 1.82), 1, 1), Paints.wire())
		Shapes.pole(kit, from + up * 1.86, to + up * 1.86, 0.025, steel)
		Shapes.pole(kit, from + up * 0.08, to + up * 0.08, 0.012, steel)
		var out := (from - to).cross(up).normalized() * 0.2
		if ((from + to) / 2 + out - Vector3(0, 0, 0.5)).length() < ((from + to) / 2 - out - Vector3(0, 0, 0.5)).length():
			out = -out
		for i in parts + 1:
			var at := from.lerp(to, float(i) / parts)
			Shapes.pole(kit, at, at + up * 1.92, 0.04, steel)
			Shapes.pole(kit, at + up * 1.9, at + up * 2.15 + out, 0.02, steel)
		for k in 3:
			var high := up * (1.98 + k * 0.08) + out * (0.33 + k * 0.33)
			Shapes.pole(kit, from + high, to + high, 0.006, steel)
			for i in int(from.distance_to(to) / 0.35):
				kit.box(from.move_toward(to, i * 0.35 + k * 0.1) + high, Vector3(0.012, 0.06, 0.012), steel, Basis(Vector3(1, 0, 1).normalized(), i * 1.1))
		Shapes.snow(kit, func(u: float, v: float) -> Vector3: return from.lerp(to, u) + (out * 5.0).normalized() * lerpf(-0.45, 0.45, v), 24, 6, 0.2, int(from.x + to.z), signf((to - from).cross(out).y) > 0)
	# The gate stands open, folded back against the fence
	for side: float in [-1.0, 1.0]:
		var a := Vector3(side * 2.1, 0.1, 7.86)
		var b := Vector3(side * 3.95, 0.1, 7.78)
		for y: float in [0.0, 1.7]:
			Shapes.pole(kit, a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.028, steel)
		for end: Vector3 in [a, b]:
			Shapes.pole(kit, end, end + Vector3(0, 1.7, 0), 0.028, steel)
		Shapes.pole(kit, a, b + Vector3(0, 1.7, 0), 0.015, steel)
	for at: Vector3 in [Vector3(-4.5, 1.25, 8.05), Vector3(4.5, 1.25, 8.05)]:
		kit.round_box(at, Vector3(0.6, 0.42, 0.015), 0.006, Paints.plain(Color(0.65, 0.5, 0.08), 0.6))
