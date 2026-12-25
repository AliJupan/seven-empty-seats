class_name ItemShapes
## What each item looks like when it lies on the ground, and on its picture in
## the backpack (made by tools/bake_icons.gd). All stand on y = 0.

static var _made := {}


static func of(id: String) -> Mesh:
	if not _made.has(id):
		_made[id] = _make(id)
	return _made[id]


static func _make(id: String) -> Mesh:
	match id:
		"medkit": return Models.of("first_aid")
		"pistol", "axe", "crowbar": return Models.of(id)
		"hat", "shirt", "jeans", "boots": return Wear.mesh(id)
		"rucksack": return Figure._backpack(false)
		"chest", "spikes", "snare":
			var thing := Placing.make(id)
			var mesh: Mesh = thing.find_children("*", "MeshInstance3D", true, false)[0].mesh
			thing.free()
			return mesh
	var kit := MeshKit.new()
	_draw(kit, id)
	return kit.build()


## How it lies on the ground
static func lying(id: String) -> Transform3D:
	match id:
		"pistol": return Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.1, 0.02, 0.1))
		"axe", "crowbar", "pick", "spear", "torch", "hammer", "knife", "machete", "bat", "sledge": return Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.07, 0.03, 0.2))
		"bow": return Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.07, 0.03, 0))
		"rucksack": return Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.36, 1.2))
		"pack": return Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.36, 1.2))
		"hat": return Transform3D(Basis(), Vector3(0, -1.61, 0))
		"shirt": return Transform3D(Basis.from_scale(Vector3(1, 0.3, 1)) * Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.05, -1.2)) # flat on its back
		"jeans": return Transform3D(Basis.from_scale(Vector3(1, 0.3, 1)) * Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.05, -0.6))
	return Transform3D()


static func _can(kit: MeshKit, at: Vector3, color: Color, band: Color) -> void:
	var tin := Paints.plain(Color(0.62, 0.63, 0.65), 0.3)
	Shapes.pole(kit, at, at + Vector3(0, 0.115, 0), 0.04, tin)
	Shapes.pole(kit, at + Vector3(0, 0.012, 0), at + Vector3(0, 0.103, 0), 0.0412, Paints.plain(color, 0.55))
	Shapes.pole(kit, at + Vector3(0, 0.045, 0), at + Vector3(0, 0.074, 0), 0.0418, Paints.plain(band, 0.55))
	for y: float in [0.004, 0.112]:
		Shapes.pole(kit, at + Vector3(0, y - 0.004, 0), at + Vector3(0, y + 0.004, 0), 0.0428, tin)


static func _fish(kit: MeshKit, back: Color, belly: Color) -> void:
	var paint := Paints.plain(back, 0.35)
	Figure._ball(kit, Vector3(0, 0.03, 0), Vector3(0.075, 0.05, 0.27), paint)
	Figure._ball(kit, Vector3(0.018, 0.03, 0), Vector3(0.05, 0.045, 0.22), Paints.plain(belly, 0.35))
	for side: float in [-1.0, 1.0]:
		kit.round_box(Vector3(side * 0.028, 0.03, 0.155), Vector3(0.07, 0.012, 0.03), 0.005, paint, Basis(Vector3.UP, side * 0.9))
	kit.round_box(Vector3(-0.045, 0.03, 0.01), Vector3(0.03, 0.01, 0.09), 0.004, paint, Basis(Vector3.UP, 0.3))
	Figure._ball(kit, Vector3(-0.012, 0.05, -0.1), Vector3.ONE * 0.014, Paints.plain(Color(0.03, 0.03, 0.03), 0.2))


static func _folded(kit: MeshKit, color: Color, layers: int, size: Vector3) -> void:
	for i in layers:
		kit.round_box(Vector3(0.006 * sin(i * 3.0), (i + 0.5) * size.y, 0.004 * cos(i * 5.0)), Vector3(size.x - i * 0.008, size.y * 1.04, size.z), size.y * 0.48, Paints.cloth(color.darkened(0.12 * (i % 2))))


static func _radio(kit: MeshKit, whole: bool) -> void:
	kit.round_box(Vector3(0, 0.09, 0), Vector3(0.27, 0.18, 0.09), 0.015, Paints.plain(Color(0.2, 0.23, 0.18), 0.6))
	kit.round_box(Vector3(-0.055, 0.085, 0.045), Vector3(0.12, 0.12, 0.008), 0.004, Paints.plain(Color(0.06, 0.06, 0.06)))
	for i in 5:
		kit.box(Vector3(-0.055, 0.045 + i * 0.02, 0.05), Vector3(0.105, 0.006, 0.004), Paints.plain(Color(0.3, 0.3, 0.29), 0.4))
	kit.box(Vector3(0.075, 0.13, 0.046), Vector3(0.09, 0.035, 0.004), Paints.plain(Color(0.85, 0.75, 0.45) if whole else Color(0.16, 0.16, 0.14), 0.4))
	for x: float in [0.05, 0.1]:
		Shapes.pole(kit, Vector3(x, 0.07, 0.045), Vector3(x, 0.07, 0.062), 0.016, Paints.plain(Color(0.7, 0.68, 0.6), 0.4))
	Shapes.pole(kit, Vector3(0.11, 0.17, -0.02), Vector3(0.2 if whole else 0.16, 0.42 if whole else 0.24, -0.02), 0.004, Paints.plain(Color(0.7, 0.71, 0.73), 0.25))
	if not whole:
		Shapes.pole(kit, Vector3(0.16, 0.24, -0.02), Vector3(0.25, 0.2, -0.01), 0.004, Paints.plain(Color(0.7, 0.71, 0.73), 0.25))


static func _ring(kit: MeshKit, at: Vector3, inner: float, outer: float, paint: Material, turn := Basis()) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = inner
	ring.outer_radius = outer
	ring.rings = 28
	ring.ring_segments = 10
	kit.add(ring, Transform3D(turn, at), paint)


static func _draw(kit: MeshKit, id: String) -> void:
	var wood := Paints.photo("planks", Color(0.5, 0.37, 0.23), 2.0)
	var steel := Paints.plain(Color(0.5, 0.51, 0.53), 0.35)
	var iron := Paints.photo("iron", Color(0.3, 0.31, 0.33), 6.0, 0.3)
	var white := Paints.plain(Color(0.86, 0.85, 0.8))
	var black := Paints.plain(Color(0.06, 0.06, 0.065), 0.6)
	match id:
		"beans": _can(kit, Vector3.ZERO, Color(0.66, 0.3, 0.08), Color(0.9, 0.82, 0.6))
		"soup": _can(kit, Vector3.ZERO, Color(0.6, 0.07, 0.06), Color(0.92, 0.9, 0.85))
		"bread":
			Figure._ball(kit, Vector3(0, 0.055, 0), Vector3(0.14, 0.12, 0.27), Paints.rough(Color(0.52, 0.31, 0.14), 6.0))
			for i in 4:
				kit.round_box(Vector3(0, 0.112 - absf(i - 1.5) * 0.008, -0.08 + i * 0.053), Vector3(0.09, 0.008, 0.012), 0.003, Paints.plain(Color(0.82, 0.64, 0.4)), Basis(Vector3.UP, 0.5))
		"chocolate":
			kit.round_box(Vector3(0, 0.012, 0), Vector3(0.085, 0.022, 0.17), 0.005, Paints.plain(Color(0.35, 0.05, 0.08), 0.45))
			kit.box(Vector3(0, 0.0235, 0.02), Vector3(0.086, 0.002, 0.05), Paints.plain(Color(0.85, 0.7, 0.3), 0.3))
			kit.round_box(Vector3(0, 0.012, -0.1), Vector3(0.075, 0.016, 0.04), 0.003, Paints.plain(Color(0.2, 0.1, 0.05), 0.4))
		"roast", "meat":
			var done := id == "roast"
			Figure._ball(kit, Vector3(0, 0.035, 0), Vector3(0.17, 0.07, 0.22), Paints.rough(Color(0.3, 0.13, 0.06) if done else Color(0.55, 0.08, 0.08), 5.0))
			Figure._ball(kit, Vector3(0.05, 0.036, 0.0), Vector3(0.09, 0.068, 0.19), Paints.plain(Color(0.48, 0.27, 0.13) if done else Color(0.85, 0.7, 0.64), 0.5))
			Shapes.pole(kit, Vector3(0, 0.04, 0.08), Vector3(0, 0.05, 0.17), 0.012, white)
			Figure._ball(kit, Vector3(0, 0.05, 0.175), Vector3(0.04, 0.03, 0.03), white)
		"fish": _fish(kit, Color(0.3, 0.38, 0.42), Color(0.75, 0.77, 0.76))
		"fried_fish": _fish(kit, Color(0.4, 0.2, 0.07), Color(0.68, 0.42, 0.16))
		"potato", "baked":
			var skin := Paints.rough(Color(0.62, 0.47, 0.27) if id == "potato" else Color(0.36, 0.23, 0.12), 6.0)
			for one: Array in [[Vector3(-0.045, 0.035, 0.02), Vector3(0.075, 0.068, 0.1)], [Vector3(0.045, 0.033, 0.035), Vector3(0.07, 0.064, 0.085)], [Vector3(0.01, 0.036, -0.055), Vector3(0.1, 0.07, 0.07)]]:
				Figure._ball(kit, one[0], one[1], skin)
				if id == "baked":
					Figure._ball(kit, one[0] + Vector3(0, one[1].y * 0.36, 0), one[1] * Vector3(0.6, 0.4, 0.3), Paints.plain(Color(0.92, 0.82, 0.5)))
		"bandage":
			Shapes.pole(kit, Vector3(-0.05, 0.045, 0), Vector3(0.05, 0.045, 0), 0.045, white)
			for x: float in [-0.0505, 0.0505]:
				Shapes.pole(kit, Vector3(x - 0.0005, 0.045, 0), Vector3(x + 0.0005, 0.045, 0), 0.012, Paints.plain(Color(0.6, 0.58, 0.53)))
			kit.round_box(Vector3(0, 0.005, 0.06), Vector3(0.1, 0.006, 0.12), 0.002, white)
			kit.box(Vector3(0, 0.0895, 0), Vector3(0.012, 0.002, 0.04), Paints.plain(Color(0.7, 0.06, 0.05)))
			kit.box(Vector3(0, 0.0895, 0), Vector3(0.04, 0.002, 0.012), Paints.plain(Color(0.7, 0.06, 0.05)))
		"medicine":
			Shapes.pole(kit, Vector3.ZERO, Vector3(0, 0.085, 0), 0.03, Paints.plain(Color(0.75, 0.3, 0.05), 0.2))
			Shapes.pole(kit, Vector3(0, 0.02, 0), Vector3(0, 0.068, 0), 0.0305, white)
			Shapes.pole(kit, Vector3(0, 0.085, 0), Vector3(0, 0.108, 0), 0.032, white)
			for one: Vector3 in [Vector3(0.06, 0.006, 0.03), Vector3(0.075, 0.006, -0.01), Vector3(0.045, 0.006, 0.055)]:
				Figure._ball(kit, one, Vector3(0.02, 0.012, 0.012), Paints.plain(Color(0.8, 0.15, 0.12), 0.3))
		"splint":
			for x: float in [-0.045, 0.045]:
				kit.round_box(Vector3(x, 0.012, 0), Vector3(0.05, 0.02, 0.42), 0.004, wood)
			for z: float in [-0.13, 0.0, 0.13]:
				kit.round_box(Vector3(0, 0.014, z), Vector3(0.16, 0.034, 0.045), 0.012, white)
		"clothes":
			_folded(kit, Color(0.17, 0.24, 0.33), 3, Vector3(0.34, 0.035, 0.26))
			kit.box(Vector3(0, 0.106, 0.0), Vector3(0.008, 0.004, 0.25), steel)
			kit.round_box(Vector3(0, 0.115, -0.1), Vector3(0.18, 0.03, 0.06), 0.014, Paints.cloth(Color(0.5, 0.42, 0.32)))
		"coat":
			_folded(kit, Color(0.07, 0.09, 0.18), 4, Vector3(0.36, 0.034, 0.28))
			for z: float in [-0.08, 0.0, 0.08]:
				for x: float in [-0.05, 0.05]:
					Figure._ball(kit, Vector3(x, 0.138, z), Vector3(0.022, 0.01, 0.022), Paints.plain(Color(0.8, 0.62, 0.2), 0.3))
		"armor":
			var vest := Paints.cloth(Color(0.16, 0.18, 0.13))
			kit.round_box(Vector3(0, 0.05, 0.03), Vector3(0.38, 0.09, 0.34), 0.03, vest)
			for x: float in [-0.12, 0.12]:
				kit.round_box(Vector3(x, 0.05, -0.18), Vector3(0.09, 0.07, 0.14), 0.02, vest)
			for i in 3:
				kit.round_box(Vector3(-0.115 + i * 0.115, 0.105, 0.11), Vector3(0.1, 0.04, 0.13), 0.012, Paints.cloth(Color(0.21, 0.23, 0.16)))
			for z: float in [-0.07, -0.03, 0.01]:
				kit.box(Vector3(0, 0.096, z), Vector3(0.34, 0.004, 0.018), Paints.cloth(Color(0.1, 0.11, 0.08)))
		"pack": kit.piece("army pack", Transform3D(), Wear.army_pack)
		"hammer": hammer(kit)
		"arrow":
			for i in 3:
				var turn := Basis(Vector3.UP, (i - 1) * 0.09)
				kit.box(Vector3((i - 1) * 0.03, 0.012, 0), Vector3(0.012, 0.012, 0.72), wood, turn)
				kit.box(Vector3((i - 1) * 0.03, 0.012, 0) + turn * Vector3(0, 0, -0.38), Vector3(0.026, 0.008, 0.06), steel, turn)
				kit.box(Vector3((i - 1) * 0.03, 0.02, 0) + turn * Vector3(0, 0, 0.3), Vector3(0.006, 0.045, 0.12), white, turn)
		"rounds":
			kit.round_box(Vector3(-0.03, 0.03, -0.02), Vector3(0.12, 0.06, 0.08), 0.004, Paints.plain(Color(0.5, 0.42, 0.26)))
			kit.box(Vector3(-0.03, 0.061, -0.02), Vector3(0.09, 0.002, 0.03), Paints.plain(Color(0.55, 0.1, 0.06)))
			for i in 5:
				var at := Vector3(-0.06 + i * 0.032, 0.0, 0.05 + 0.012 * sin(i * 4.0))
				Shapes.pole(kit, at, at + Vector3(0, 0.03, 0), 0.0085, Paints.plain(Color(0.78, 0.56, 0.2), 0.25))
				Figure._ball(kit, at + Vector3(0, 0.03, 0), Vector3(0.016, 0.026, 0.016), Paints.plain(Color(0.55, 0.3, 0.17), 0.3))
		"wood":
			for i in 3:
				var at: Vector3 = [Vector3(0, 0.07, -0.08), Vector3(0, 0.07, 0.08), Vector3(0.02, 0.2, 0)][i]
				Shapes.pole(kit, at - Vector3(0.22, 0, 0), at + Vector3(0.22, 0, 0), 0.07, Paints.photo("bark", Color(0.3, 0.23, 0.17)))
				Shapes.pole(kit, at - Vector3(0.223, 0, 0), at + Vector3(0.223, 0, 0), 0.06, Paints.photo("planks", Color(0.72, 0.56, 0.36), 3.0))
		"cloth": _folded(kit, Color(0.56, 0.52, 0.44), 4, Vector3(0.24, 0.022, 0.2))
		"hide":
			for one: Array in [[Vector3(0, 0.012, 0), Vector3(0.3, 0.024, 0.4)], [Vector3(-0.13, 0.01, -0.15), Vector3(0.14, 0.018, 0.1)], [Vector3(0.13, 0.01, -0.15), Vector3(0.14, 0.018, 0.1)], [Vector3(-0.13, 0.01, 0.15), Vector3(0.14, 0.018, 0.1)], [Vector3(0.13, 0.01, 0.15), Vector3(0.14, 0.018, 0.1)]]:
				Figure._ball(kit, one[0], one[1], Paints.rough(Color(0.4, 0.27, 0.16), 8.0))
			Figure._ball(kit, Vector3(0, 0.02, 0), Vector3(0.09, 0.02, 0.34), Paints.plain(Color(0.24, 0.16, 0.1)))
		"nails":
			for i in 9:
				var turn := Basis(Vector3.UP, i * 2.1) * Basis(Vector3.RIGHT, 0.12)
				var at := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.008 * i + Vector3(0, 0.008 + 0.003 * (i % 3), 0)
				Shapes.pole(kit, at - turn.z * 0.045, at + turn.z * 0.045, 0.0032, steel)
				Shapes.pole(kit, at + turn.z * 0.045, at + turn.z * 0.049, 0.009, steel)
		"planks":
			for i in 4:
				kit.round_box(Vector3([-0.06, 0.06, -0.05, 0.055][i], 0.018 + 0.034 * (i / 2), 0), Vector3(0.11, 0.03, 0.72), 0.004, wood, Basis(Vector3.UP, [0.0, 0.03, -0.04, 0.05][i]))
		"stone", "iron":
			for one: Array in [[Vector3(-0.05, 0.05, 0.02), Vector3(0.13, 0.1, 0.12), 0.4], [Vector3(0.07, 0.04, 0.04), Vector3(0.1, 0.08, 0.1), 1.1], [Vector3(0.02, 0.045, -0.07), Vector3(0.12, 0.09, 0.09), 2.0]]:
				kit.round_box(one[0], one[1], 0.028, Paints.photo("cliff", Color(0.4, 0.39, 0.38) if id == "stone" else Color(0.34, 0.24, 0.19), 7.0), Basis(Vector3(0.4, 1, 0.2).normalized(), one[2]))
				if id == "iron":
					kit.round_box(one[0] + Vector3(0.01, 0.028, 0.02), Vector3(0.05, 0.045, 0.04), 0.012, Paints.plain(Color(0.55, 0.27, 0.12), 0.4), Basis(Vector3.UP, one[2] * 2.0))
		"plate":
			kit.round_box(Vector3(0, 0.012, 0), Vector3(0.4, 0.02, 0.3), 0.004, iron)
			for x: float in [-0.17, 0.0, 0.17]:
				for z: float in [-0.12, 0.12]:
					Figure._ball(kit, Vector3(x, 0.022, z), Vector3(0.026, 0.014, 0.026), steel)
		"radio": _radio(kit, true)
		"old_radio": _radio(kit, false)
		"battery":
			kit.round_box(Vector3(0, 0.08, 0), Vector3(0.24, 0.16, 0.16), 0.012, black)
			kit.round_box(Vector3(0, 0.165, 0), Vector3(0.245, 0.02, 0.165), 0.006, Paints.plain(Color(0.14, 0.15, 0.16), 0.5))
			kit.box(Vector3(0, 0.08, 0.081), Vector3(0.18, 0.08, 0.002), Paints.plain(Color(0.75, 0.6, 0.1), 0.5))
			Shapes.pole(kit, Vector3(-0.085, 0.175, 0.04), Vector3(-0.085, 0.2, 0.04), 0.013, Paints.plain(Color(0.65, 0.08, 0.06), 0.4))
			Shapes.pole(kit, Vector3(0.085, 0.175, 0.04), Vector3(0.085, 0.2, 0.04), 0.013, steel)
		"wheel":
			_ring(kit, Vector3(0, 0.1, 0), 0.17, 0.34, Paints.plain(Color(0.055, 0.055, 0.06), 0.85), Basis.from_scale(Vector3(1, 1.15, 1)))
			Shapes.pole(kit, Vector3(0, 0.05, 0), Vector3(0, 0.13, 0), 0.185, steel)
			Shapes.pole(kit, Vector3(0, 0.12, 0), Vector3(0, 0.155, 0), 0.055, iron)
			for i in 5:
				var at := Vector3(cos(i * TAU / 5), 0, sin(i * TAU / 5)) * 0.1
				Shapes.pole(kit, at + Vector3(0, 0.12, 0), at + Vector3(0, 0.145, 0), 0.013, black)
		"fuel":
			var red := Paints.plain(Color(0.5, 0.07, 0.05), 0.45)
			kit.round_box(Vector3(0, 0.17, 0), Vector3(0.3, 0.34, 0.14), 0.03, red)
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(0, 0.17, 0.071), Vector3(0.26, 0.03, 0.006), Paints.plain(Color(0.4, 0.05, 0.04), 0.45), Basis(Vector3.BACK, side * 0.8))
			for x: float in [-0.05, 0.03]:
				kit.round_box(Vector3(x, 0.37, 0), Vector3(0.02, 0.05, 0.03), 0.006, red)
			kit.round_box(Vector3(-0.01, 0.395, 0), Vector3(0.13, 0.02, 0.03), 0.006, red)
			Shapes.pole(kit, Vector3(0.1, 0.33, 0), Vector3(0.135, 0.385, 0), 0.026, black)
		"ram":
			for y: float in [0.06, 0.2]:
				Shapes.pole(kit, Vector3(-0.38, y, 0), Vector3(0.38, y, 0), 0.03, iron)
			for x: float in [-0.28, 0.0, 0.28]:
				Shapes.pole(kit, Vector3(x, 0.02, 0), Vector3(x, 0.25, 0), 0.024, iron)
				kit.round_box(Vector3(x, 0.13, 0.08), Vector3(0.05, 0.05, 0.14), 0.01, steel, Basis(Vector3.BACK, PI / 4))
		"big_tank":
			Shapes.pole(kit, Vector3(-0.26, 0.15, 0), Vector3(0.26, 0.15, 0), 0.15, Paints.plain(Color(0.3, 0.33, 0.28), 0.45))
			for x: float in [-0.15, 0.15]:
				Shapes.pole(kit, Vector3(x - 0.015, 0.15, 0), Vector3(x + 0.015, 0.15, 0), 0.154, steel)
			Shapes.pole(kit, Vector3(0, 0.28, 0), Vector3(0, 0.34, 0), 0.035, black)
		"chains":
			for i in 14:
				var angle := i * TAU / 14
				_ring(kit, Vector3(cos(angle) * 0.17, 0.02 + 0.012 * (i % 2), sin(angle) * 0.14), 0.014, 0.026, steel, Basis(Vector3.UP, -angle) * Basis(Vector3.BACK, 0.7 * (1 if i % 2 else -1)) * Basis.from_scale(Vector3(1, 1, 1.6)))
			for i in 6:
				_ring(kit, Vector3(0.02 * sin(i * 2.0), 0.03, -0.1 + i * 0.04), 0.012, 0.024, steel, Basis(Vector3.BACK, 0.7 * (1 if i % 2 else -1)) * Basis.from_scale(Vector3(1, 1, 1.6)))
		"muffler":
			Shapes.pole(kit, Vector3(-0.2, 0.08, 0), Vector3(0.2, 0.08, 0), 0.075, Paints.photo("iron", Color(0.36, 0.3, 0.27), 5.0, 0.3))
			for x: float in [-0.2, 0.2]:
				Shapes.pole(kit, Vector3(x, 0.08, 0), Vector3(x * 1.7, 0.08, 0), 0.026, steel)
				Shapes.pole(kit, Vector3(x * 0.96, 0.08, 0), Vector3(x * 1.02, 0.08, 0), 0.08, steel)
		"rod":
			Shapes.pole(kit, Vector3(0, 0.02, 0.45), Vector3(0, 0.03, -0.55), 0.009, wood)
			Shapes.pole(kit, Vector3(0, 0.02, 0.46), Vector3(0, 0.02, 0.2), 0.016, Paints.plain(Color(0.3, 0.2, 0.12)))
			Shapes.pole(kit, Vector3(-0.02, 0.03, 0.16), Vector3(0.04, 0.03, 0.16), 0.03, steel)
			Shapes.pole(kit, Vector3(0, 0.03, -0.55), Vector3(0.12, 0.02, -0.3), 0.0025, white)
			_ring(kit, Vector3(0.12, 0.02, -0.28), 0.012, 0.018, steel)
		"pick", "spear", "torch", "bow", "knife", "machete", "bat", "sledge": Figure.tool_shape(kit, id)
		_: _thing(kit, id)


## One handed: a head of steel on a handle of ash. Held at the origin, it
## points along -z.
static func hammer(kit: MeshKit) -> void:
	var steel := Paints.plain(Color(0.36, 0.37, 0.39), 0.35)
	kit.round_box(Vector3(0, -0.07, -0.1), Vector3(0.032, 0.042, 0.36), 0.012, Paints.photo("planks", Color(0.56, 0.4, 0.23), 3.0))
	kit.round_box(Vector3(0, -0.07, 0.03), Vector3(0.036, 0.046, 0.1), 0.014, Paints.plain(Color(0.14, 0.12, 0.1)))
	kit.round_box(Vector3(0, -0.075, -0.29), Vector3(0.036, 0.09, 0.038), 0.006, steel)
	Shapes.pole(kit, Vector3(0, -0.115, -0.29), Vector3(0, -0.15, -0.29), 0.022, steel)
	for side: float in [-1.0, 1.0]: # the claw
		kit.round_box(Vector3(side * 0.01, -0.005, -0.283), Vector3(0.013, 0.09, 0.022), 0.003, steel, Basis(Vector3.RIGHT, 0.35))


## What is built stands there as it is, only smaller
static func _thing(kit: MeshKit, id: String) -> void:
	var wood := Paints.photo("planks", Color(0.5, 0.37, 0.23), 1.0)
	match id:
		"door":
			kit.round_box(Vector3(0, 0.5, 0), Vector3(0.48, 1.0, 0.04), 0.008, wood)
			for y: float in [0.28, 0.72]:
				kit.round_box(Vector3(0, y, 0.022), Vector3(0.34, 0.32, 0.012), 0.004, Paints.photo("planks", Color(0.4, 0.28, 0.17)))
			Figure._ball(kit, Vector3(0.18, 0.5, 0.04), Vector3.ONE * 0.04, Paints.plain(Color(0.75, 0.6, 0.25), 0.3))
