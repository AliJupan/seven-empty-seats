class_name Station
## The rails, the platform and the roof over it. The train is in train.gd.


static func rails(kit: MeshKit) -> void:
	var wood := Paints.photo("planks", Color(0.33, 0.24, 0.16))
	var rust := Paints.photo("iron", Color(0.26, 0.17, 0.12))
	var stones := Shapes.grid(func(u: float, v: float) -> Vector3: # below the rails
		var out := lerpf(-1.0, 1.0, v)
		return Vector3(lerpf(-17, 17, u), 0.1 - 0.12 * pow(absf(out), 5.0), -4.0 + out * 2.0), 8, 8)
	kit.skin(stones, Paints.photo("stones", Color(0.27, 0.26, 0.26), 2.5))
	for i in 31:
		kit.round_box(Vector3(-16.5 + i * 1.1, 0.1, -4.0), Vector3(0.25, 0.09, 2.4), 0.015, wood, Basis(Vector3.UP, 0.02 * sin(i * 3.0)))
	for z: float in [-4.77, -3.23]:
		kit.box(Vector3(0, 0.15, z), Vector3(33.5, 0.015, 0.13), rust)
		kit.box(Vector3(0, 0.17, z), Vector3(33.5, 0.05, 0.03), rust)
		kit.round_box(Vector3(0, 0.2, z), Vector3(33.5, 0.035, 0.07), 0.012, Paints.plain(Color(0.42, 0.4, 0.38), 0.35))
	Shapes.snow(kit, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-17, 17, u), 0.02, lerpf(-7.0, -5.3, v)), 40, 6, 0.3, 4)
	Shapes.snow(kit, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-17, -12.2 + 28, u), 0.07, lerpf(-4.6, -3.4, v)), 50, 5, 0.08, 9)


static func platform(kit: MeshKit) -> void:
	var stone := Paints.photo("concrete", Color(0.42, 0.42, 0.41))
	# The platform under its roof
	kit.box(Vector3(0, 0.02, -0.3), Vector3(30, 0.12, 4.0), stone)
	for i in 20:
		kit.round_box(Vector3(-14.25 + i * 1.5, 0.03, -2.35), Vector3(1.48, 0.13, 0.42), 0.015, stone)
		if i % 7 != 3:
			kit.box(Vector3(-14.25 + i * 1.5, 0.096, -2.24), Vector3(1.46 - i % 3 * 0.12, 0.004, 0.09), Paints.plain(Color(0.6, 0.48, 0.17)))
	for side: float in [-1.0, 1.0]:
		Shapes.snow(kit, func(u: float, v: float) -> Vector3: return Vector3(side * 13.4 + lerpf(-2.4, 2.4, u), 0.06, lerpf(-2.3, 1.9, v)), 16, 14, 0.09, 6 + int(side))
	Shapes.snow(kit, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-15.3, 15.3, u), 0.0, lerpf(1.5, 2.5, v)), 40, 6, 0.2, 8)


static func roof(kit: MeshKit) -> void:
	var stone := Paints.photo("concrete", Color(0.42, 0.42, 0.41))
	var wood := Paints.photo("planks", Color(0.33, 0.24, 0.16))
	var iron := Paints.plain(Color(0.13, 0.14, 0.15), 0.55)
	for i in 5:
		var x := -10.0 + i * 5.0
		kit.round_box(Vector3(x, 1.6, 0.6), Vector3(0.17, 3.2, 0.17), 0.02, iron)
		kit.round_box(Vector3(x, 0.16, 0.6), Vector3(0.36, 0.18, 0.36), 0.02, stone)
		for side: float in [-1.0, 1.0]:
			Shapes.pole(kit, Vector3(x, 2.5, 0.6), Vector3(x + side * 0.75, 3.15, 0.6), 0.035, iron)
			Shapes.pole(kit, Vector3(x, 2.5, 0.6), Vector3(x, 3.15, 0.6 - 0.2 + side * 0.95), 0.035, iron)
	kit.box(Vector3(0, 3.17, 0.6), Vector3(22, 0.12, 0.14), iron)
	for i in 12:
		kit.box(Vector3(-10.9 + i * 1.98, 3.24, -0.1), Vector3(0.1, 0.11, 3.5), wood)
	kit.box(Vector3(0, 3.33, -0.1), Vector3(22.2, 0.05, 3.7), wood)
	for z: float in [-1.96, 1.76]:
		kit.box(Vector3(0, 3.28, z), Vector3(22.3, 0.2, 0.04), iron)
		Shapes.icicles(kit, Vector3(-11, 3.18, z), Vector3(11, 3.18, z), 38, int(z * 3.0))
	Shapes.snow(kit, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-11.3, 11.3, u), 3.36, lerpf(-2.1, 1.9, v)), 50, 12, 0.24, 5)
