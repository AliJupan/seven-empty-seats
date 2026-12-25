class_name Wreck
## The crashed helicopter. Its nose is at -z, and its open side at +x.

const LOW := -0.75
const DOOR := [Vector2(-0.2, deg_to_rad(-30)), Vector2(1.2, deg_to_rad(40))] # from and to, along z and around


static func _green() -> Material:
	return Paints.lacquer(Color(0.21, 0.26, 0.17))


static func _dark() -> Material:
	return Paints.plain(Color(0.06, 0.065, 0.07), 0.5)


static func build(body: Node3D, kit: MeshKit, up: Vector3, tilt: Basis) -> void:
	Shapes.put(body, "helicopter", Transform3D(tilt, up), hull)
	Shapes.put(body, "helicopter engine", Transform3D(tilt, up), engine)
	Shapes.put(body, "helicopter tail", Transform3D(tilt * Basis(Vector3.UP, 0.25), up), tail)
	kit.flat(Vector3(0.6, 0.05, 1.0), Vector2(10.5, 11.5), Paints.stain("scorch"))
	var green := _green()
	var dark := _dark()
	for i in 7: # torn off
		var turn := Basis(Vector3.UP, i * 1.3) * Basis(Vector3.RIGHT, 0.25 + i % 3 * 0.12)
		var at := Vector3(2.6 + i % 2 * 1.2, 0.16, -3.4 + i * 1.15)
		var bend := 0.25 + i % 3 * 0.2
		Shapes.sheet(kit, Shapes.grid(func(u: float, v: float) -> Vector3:
			return at + turn * Vector3((u - 0.5) * (0.6 + i % 2 * 0.5) + 0.06 * sin(v * 9.0 + i), bend * (u - 0.5) * (u - 0.5) + 0.05 * sin(v * 6.0 + i), (v - 0.5) * 0.55), 5, 5), dark if i % 3 == 1 else green, dark)
	# The piece of a rotor blade that stuck in the ground
	kit.round_box(Vector3(5.4, 1.0, -2.6), Vector3(0.34, 2.5, 0.05), 0.02, dark, Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, 0.25))
	kit.round_box(Vector3(5.13, 2.05, -2.38), Vector3(0.35, 0.4, 0.055), 0.02, Paints.plain(Color(0.72, 0.58, 0.16), 0.6), Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, 0.25))


static func hull(kit: MeshKit) -> void:
	var green := _green()
	var dark := _dark()
	var steel := Paints.plain(Color(0.42, 0.43, 0.44), 0.45)
	var glass := Paints.plain(Color(0.035, 0.05, 0.06), 0.12)
	var inner := Paints.plain(Color(0.13, 0.14, 0.13), 0.85)
	var body := Hull.new([[-2.75, 0.06, -0.3, -0.15], [-2.62, 0.5, -0.55, 0.05], [-2.25, 0.82, -0.72, 0.32], [-1.75, 1.0, LOW, 0.62], [-1.2, 1.08, LOW, 1.08], [-0.6, 1.1, LOW, 1.16], [1.3, 1.1, LOW, 1.16], [1.8, 0.95, -0.6, 1.14], [2.3, 0.55, -0.2, 1.02], [2.5, 0.36, 0.05, 0.92]])
	var around := PI * 1.5
	body.patch(kit, Vector2(-2.75, -PI / 2), Vector2(DOOR[0].x, around), 0.0, green, 16, 36, inner)
	body.patch(kit, Vector2(DOOR[1].x, -PI / 2), Vector2(2.5, around), 0.0, green, 8, 36, inner)
	body.patch(kit, Vector2(DOOR[0].x, DOOR[1].y), Vector2(DOOR[1].x, around), 0.0, green, 4, 25, inner)
	body.patch(kit, Vector2(DOOR[0].x, -PI / 2), Vector2(DOOR[1].x, DOOR[0].y), 0.0, green, 4, 6, inner)
	# Its cabin
	kit.box(Vector3(0, LOW + 0.1, 0.4), Vector3(1.9, 0.05, 2.4), Paints.photo("iron", Color(0.2, 0.2, 0.2)))
	kit.box(Vector3(0, 0.2, -0.35), Vector3(1.95, 1.8, 0.04), inner)
	kit.box(Vector3(0, 0.2, 1.3), Vector3(1.95, 1.75, 0.04), inner)
	var seat := Paints.cloth(Color(0.32, 0.27, 0.2))
	kit.round_box(Vector3(0.0, -0.28, 1.0), Vector3(1.7, 0.09, 0.45), 0.03, seat)
	kit.round_box(Vector3(0.0, 0.1, 1.24), Vector3(1.7, 0.62, 0.07), 0.03, seat)
	for x: float in [-0.78, -0.1, 0.72]:
		Shapes.pole(kit, Vector3(x, LOW, 0.82), Vector3(x, -0.3, 0.82), 0.02, steel)
		kit.box(Vector3(x + 0.1, 0.12, 1.19), Vector3(0.05, 0.6, 0.03), dark)
	# The door has slid back, and hangs on its rail
	body.patch(kit, Vector2(1.02, DOOR[0].y), Vector2(2.1, DOOR[1].y), 0.07, green, 6, 7, inner)
	body.patch(kit, Vector2(1.2, deg_to_rad(5)), Vector2(1.75, deg_to_rad(33)), 0.078, dark, 4, 5)
	body.patch(kit, Vector2(1.24, deg_to_rad(7)), Vector2(1.71, deg_to_rad(31)), 0.084, glass, 4, 5)
	body.patch(kit, Vector2(-0.25, deg_to_rad(41)), Vector2(1.9, deg_to_rad(45)), 0.03, dark, 6, 2)
	# Windows with a rubber frame
	for one: Array in [[-2.12, -1.22, 36, 86], [-2.12, -1.22, 94, 144], [-1.12, -0.4, 4, 40], [-1.12, -0.4, 140, 176], [-0.2, 0.42, 142, 175], [0.55, 1.15, 142, 175], [-2.42, -1.95, -48, -14], [-2.42, -1.95, 194, 228]]:
		var from := Vector2(one[0], deg_to_rad(one[2]))
		var to := Vector2(one[1], deg_to_rad(one[3]))
		body.patch(kit, from, to, 0.012, dark, 7, 6)
		var edge := Vector2(0.045, deg_to_rad(2.2))
		body.patch(kit, from + edge, to - edge, 0.02, glass, 7, 6)
	# Seams between the plates of its skin, and the doors in front
	for z: float in [-1.17, -0.33, 1.26, 1.8]:
		body.patch(kit, Vector2(z, deg_to_rad(41)), Vector2(z + 0.012, deg_to_rad(329)), 0.004, dark, 1, 26)
	for side: float in [0.0, 1.0]:
		var low := deg_to_rad(-35) if side == 0.0 else deg_to_rad(214)
		body.patch(kit, Vector2(-1.17, low), Vector2(-0.33, low + 0.02), 0.004, dark, 3, 1)
		var grip := body.point(-0.5, 0.0 if side == 0.0 else PI, 0.02)
		kit.round_box(grip - Vector3(0, 0.08, 0), Vector3(0.03, 0.035, 0.14), 0.012, steel)
	body.snow(kit, Vector2(-1.15, deg_to_rad(50)), Vector2(0.0, deg_to_rad(132)), 0.09, 1)


static func engine(kit: MeshKit) -> void:
	var green := _green()
	var dark := _dark()
	var steel := Paints.plain(Color(0.42, 0.43, 0.44), 0.45)
	# Its engine on top, with the exhaust behind it
	var body := Hull.new([[-0.55, 0.12, 1.1, 1.2], [-0.35, 0.4, 1.0, 1.45], [0.1, 0.52, 1.0, 1.62], [1.4, 0.5, 0.95, 1.6], [2.2, 0.3, 0.85, 1.36]], 3.0)
	body.whole(kit, 14, 24, green)
	for side: float in [-1.0, 1.0]:
		for i in 6:
			kit.box(body.point(0.35 + i * 0.09, PI / 2 - side * deg_to_rad(66), 0.0), Vector3(0.05, 0.2, 0.025), dark)
	Shapes.pole(kit, Vector3(0, 1.2, 2.0), Vector3(0, 1.3, 2.75), 0.19, Paints.photo("iron", Color(0.2, 0.16, 0.14)))
	Shapes.pole(kit, Vector3(0, 1.3, 2.74), Vector3(0, 1.301, 2.758), 0.165, dark)
	# Mast and rotor: one blade droops, the other one is broken off
	Shapes.pole(kit, Vector3(0, 1.5, 0.35), Vector3(0, 2.2, 0.35), 0.07, steel)
	kit.round_box(Vector3(0, 2.16, 0.35), Vector3(0.3, 0.14, 0.9), 0.05, steel, Basis(Vector3.UP, 0.9))
	for side: float in [-1.0, 1.0]:
		Shapes.pole(kit, Vector3(side * 0.16, 1.55, 0.35), Vector3(side * 0.13, 2.12, 0.35), 0.018, steel)
	for blade in 2:
		var turn := Basis(Vector3.UP, 0.9 + blade * PI)
		var at := Vector3(0, 2.16, 0.35) + turn * Vector3(0, 0, 0.4)
		for i in 7 if blade == 0 else 2:
			var bend := turn * Basis(Vector3.RIGHT, -0.02 + i * 0.028 + blade * i * 0.35)
			var next := at + bend * Vector3(0, 0, 0.78)
			kit.round_box((at + next) / 2, Vector3(0.34, 0.045, 0.8), 0.02, dark, bend)
			at = next
	# Skids. One is bent under it
	for side: float in [-1.0, 1.0]:
		var x := side * 1.18
		var y := -1.12 if side > 0 else -0.92
		Shapes.pole(kit, Vector3(x, y, -1.5), Vector3(x, y, 1.7), 0.045, steel)
		Shapes.pole(kit, Vector3(x, y, -1.5), Vector3(x, y + 0.24, -1.95), 0.045, steel)
		for z: float in [-0.85, 1.05]:
			Shapes.pole(kit, Vector3(side * 0.6, LOW + 0.03, z), Vector3(x, y, z), 0.04, steel)
	kit.round_box(Vector3(1.17, -1.08, 0.4), Vector3(0.2, 0.03, 0.9), 0.012, dark)
	Shapes.pole(kit, Vector3(0.3, -0.05, -2.68), Vector3(0.3, -0.05, -3.2), 0.015, steel)
	body.snow(kit, Vector2(0.45, deg_to_rad(35)), Vector2(1.9, deg_to_rad(145)), 0.09, 2)


static func tail(kit: MeshKit) -> void:
	var green := _green()
	var dark := _dark()
	var steel := Paints.plain(Color(0.42, 0.43, 0.44), 0.45)
	var white := Paints.plain(Color(0.7, 0.7, 0.66), 0.7)
	var body := Hull.new([[1.7, 0.4, -0.05, 0.92], [2.6, 0.34, 0.12, 0.8], [6.0, 0.16, 0.38, 0.74], [6.2, 0.06, 0.5, 0.65]], 2.6)
	body.whole(kit, 14, 20, green)
	for z: float in [2.9, 3.8, 4.7]:
		body.patch(kit, Vector2(z, -PI / 2), Vector2(z + 0.012, PI * 1.5), 0.004, dark, 1, 18)
	body.patch(kit, Vector2(4.95, -PI / 2), Vector2(5.2, PI * 1.5), 0.005, white, 1, 18)
	Shapes.plate(kit, PackedVector2Array([Vector2(5.45, 0.55), Vector2(6.05, 0.5), Vector2(6.75, 1.95), Vector2(6.35, 1.98)]), 0.0, 0.07, green)
	Shapes.plate(kit, PackedVector2Array([Vector2(5.6, 0.5), Vector2(5.65, -0.05), Vector2(5.95, -0.05), Vector2(6.05, 0.5)]), 0.0, 0.05, green)
	kit.round_box(Vector3(0, 0.6, 4.55), Vector3(1.9, 0.05, 0.42), 0.02, green, Basis(Vector3.BACK, 0.05))
	Shapes.pole(kit, Vector3(0.0, 1.75, 6.45), Vector3(0.2, 1.75, 6.45), 0.05, steel)
	for i in 2:
		var turn := Basis(Vector3.RIGHT, 0.6 + i * PI)
		kit.round_box(Vector3(0.2, 1.75, 6.45) + turn * Vector3(0, 0.45, 0), Vector3(0.03, 0.8, 0.14), 0.012, dark, turn * Basis(Vector3.BACK, 0.12 if i == 0 else -0.35))
		kit.round_box(Vector3(0.2, 1.75, 6.45) + turn * Vector3(-0.09 if i == 0 else 0.25, 0.9, 0), Vector3(0.033, 0.16, 0.142), 0.012, white, turn * Basis(Vector3.BACK, 0.12 if i == 0 else -0.35))
	body.snow(kit, Vector2(2.4, deg_to_rad(48)), Vector2(5.5, deg_to_rad(132)), 0.07, 4)
