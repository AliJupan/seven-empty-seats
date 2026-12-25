class_name Train
## The train at the station: an engine, two cars for people and one for
## freight. Each is made around its own middle, along x. The rails are at y 0.2.

const HALF := 3.62 # from the middle to an end
const SIDE := 1.2


static func _iron() -> Material:
	return Paints.plain(Color(0.11, 0.11, 0.12), 0.6)


static func _rust() -> Material:
	return Paints.photo("iron", Color(0.24, 0.17, 0.13))


static func _red() -> Material:
	return Paints.lacquer(Color(0.4, 0.1, 0.085))


## Wheels in their frame, and all below the floor
static func _below(kit: MeshKit, middle := true) -> void:
	var iron := _iron()
	var rust := _rust()
	var bright := Paints.plain(Color(0.21, 0.2, 0.19), 0.5)
	for bogie: float in [-1.95, 1.95]:
		for side: float in [-1.0, 1.0]:
			for wheel: float in [-0.56, 0.56]:
				var x := bogie + wheel
				Shapes.pole(kit, Vector3(x, 0.62, side * 0.7), Vector3(x, 0.62, side * 0.73), 0.45, iron)
				Shapes.pole(kit, Vector3(x, 0.62, side * 0.72), Vector3(x, 0.62, side * 0.84), 0.41, bright)
				Shapes.pole(kit, Vector3(x, 0.62, side * 0.835), Vector3(x, 0.62, side * 0.845), 0.35, rust)
				Shapes.pole(kit, Vector3(x, 0.62, side * 0.84), Vector3(x, 0.62, side * 0.9), 0.12, iron)
				kit.round_box(Vector3(x, 0.62, side * 0.98), Vector3(0.24, 0.24, 0.14), 0.03, iron)
				for spring: float in [-0.2, 0.2]:
					for ring in 3:
						Shapes.pole(kit, Vector3(x + spring, 0.62 + ring * 0.055, side * 0.98), Vector3(x + spring, 0.65 + ring * 0.055, side * 0.98), 0.055, iron)
			kit.round_box(Vector3(bogie, 0.82, side * 0.98), Vector3(1.75, 0.09, 0.1), 0.02, iron)
			kit.round_box(Vector3(bogie, 0.55, side * 0.98), Vector3(0.62, 0.09, 0.09), 0.02, iron)
			for post: float in [-0.24, 0.24]:
				kit.box(Vector3(bogie + post, 0.69, side * 0.98), Vector3(0.05, 0.26, 0.06), iron)
	kit.box(Vector3(0, 0.99, 0), Vector3(HALF * 2, 0.2, 2.1), iron)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0, 0.99, side * 1.1), Vector3(HALF * 2 + 0.06, 0.24, 0.07), iron)
		for end: float in [-1.0, 1.0]: # buffers
			Shapes.pole(kit, Vector3(end * HALF, 0.99, side * 0.78), Vector3(end * (HALF + 0.24), 0.99, side * 0.78), 0.075, iron)
			Shapes.pole(kit, Vector3(end * (HALF + 0.24), 0.99, side * 0.78), Vector3(end * (HALF + 0.28), 0.99, side * 0.78), 0.19, bright)
		if middle:
			kit.round_box(Vector3(-0.32, 0.66, side * 0.86), Vector3(0.85, 0.44, 0.42), 0.03, iron)
			kit.box(Vector3(-0.32, 0.66, side * 1.075), Vector3(0.7, 0.32, 0.015), rust)
			Shapes.pole(kit, Vector3(0.25, 0.7, side * 0.8), Vector3(0.9, 0.7, side * 0.8), 0.17, rust)
	for end: float in [-1.0, 1.0]:
		kit.round_box(Vector3(end * (HALF + 0.15), 0.98, 0), Vector3(0.36, 0.13, 0.16), 0.03, bright)
		Shapes.pole(kit, Vector3(end * HALF, 0.86, 0.3), Vector3(end * (HALF + 0.3), 0.55, 0.3), 0.025, iron) # hose


## Arched, closed at both ends, with snow on it
static func _roof(kit: MeshKit, from: float, to: float, wide: float, low: float, rise: float, paint: Material, seed_number: int) -> void:
	var at := func(u: float, v: float) -> Vector3:
		var z := lerpf(-1.0, 1.0, v)
		var end := 0.0 if u <= 0.0 or u >= 1.0 else 1.0
		return Vector3(lerpf(from, to, clampf((u - 0.06) / 0.88, 0.0, 1.0)), low + rise * end * pow(1.0 - pow(absf(z), 2.4), 0.8), z * wide)
	kit.skin(Shapes.grid(at, 16, 14), paint)
	kit.box(Vector3((from + to) / 2, low, 0), Vector3(to - from, 0.05, wide * 2 + 0.02), paint)
	Shapes.snow(kit, func(u: float, v: float) -> Vector3: return at.call(lerpf(0.07, 0.93, u), v), 26, 12, 0.15, seed_number)
	for side: float in [-1.0, 1.0]:
		Shapes.icicles(kit, Vector3(from, low, side * wide), Vector3(to, low, side * wide), int((to - from) * 2.2), seed_number + int(side))


static func _window(kit: MeshKit, at: Vector3, size: Vector2, frame: Material, turn := Basis(), bar := true) -> void:
	kit.round_box(at, Vector3(size.x + 0.1, size.y + 0.1, 0.05), 0.018, frame, turn)
	kit.round_box(at + turn * Vector3(0, 0, 0.012), Vector3(size.x, size.y, 0.03), 0.012, Paints.plain(Color(0.035, 0.05, 0.065), 0.1), turn)
	if bar:
		kit.box(at + turn * Vector3(0, size.y * 0.22, 0.027), Vector3(size.x, 0.03, 0.015), frame, turn)
	Shapes.snow(kit, func(u: float, v: float) -> Vector3: return at + turn * Vector3((u - 0.5) * size.x, -size.y / 2 - 0.05, (v - 0.1) * 0.07), 5, 3, 0.05, int(at.x * 7.0))


static func passenger(kit: MeshKit) -> void:
	var red := _red()
	var cream := Paints.lacquer(Color(0.66, 0.59, 0.44))
	var iron := _iron()
	var gold := Paints.plain(Color(0.62, 0.47, 0.2), 0.5)
	var bright := Paints.plain(Color(0.6, 0.59, 0.56), 0.35)
	_below(kit)
	kit.round_box(Vector3(0, 1.72, 0), Vector3(HALF * 2, 1.26, SIDE * 2), 0.06, red)
	kit.round_box(Vector3(0, 2.84, 0), Vector3(HALF * 2 - 0.02, 1.1, SIDE * 2 - 0.02), 0.06, cream)
	_roof(kit, -HALF - 0.06, HALF + 0.06, SIDE + 0.07, 3.37, 0.4, Paints.plain(Color(0.2, 0.2, 0.21), 0.8), 3)
	for i in 3:
		Shapes.pole(kit, Vector3(-2.2 + i * 2.2, 3.7, 0), Vector3(-2.2 + i * 2.2, 3.98, 0), 0.13, iron)
		Shapes.pole(kit, Vector3(-2.2 + i * 2.2, 3.98, 0), Vector3(-2.2 + i * 2.2, 4.02, 0), 0.2, iron)
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.UP, 0.0 if side > 0 else PI)
		kit.box(Vector3(0, 2.3, side * (SIDE + 0.004)), Vector3(HALF * 2 - 0.1, 0.045, 0.02), gold)
		kit.box(Vector3(0, 1.2, side * (SIDE + 0.002)), Vector3(HALF * 2 - 0.1, 0.03, 0.015), gold)
		for i in 4:
			_window(kit, Vector3(-1.95 + i * 1.3, 2.83, side * (SIDE - 0.005)), Vector2(0.92, 0.7), red, turn)
		for i in 5: # seams
			kit.box(Vector3(-2.6 + i * 1.3, 1.72, side * SIDE), Vector3(0.014, 1.0, 0.008), iron)
		for end: float in [-1.0, 1.0]:
			var x := end * 3.12
			kit.round_box(Vector3(x, 2.22, side * (SIDE + 0.005)), Vector3(0.74, 2.1, 0.03), 0.012, iron)
			kit.round_box(Vector3(x, 2.22, side * (SIDE + 0.012)), Vector3(0.68, 2.04, 0.035), 0.015, red)
			_window(kit, Vector3(x, 2.76, side * (SIDE + 0.022)), Vector2(0.4, 0.62), red, turn, false)
			kit.round_box(Vector3(x - end * 0.24, 2.1, side * (SIDE + 0.05)), Vector3(0.14, 0.03, 0.03), 0.012, bright)
			for hand: float in [-0.42, 0.42]:
				Shapes.pole(kit, Vector3(x + hand, 1.5, side * (SIDE + 0.06)), Vector3(x + hand, 2.4, side * (SIDE + 0.06)), 0.016, bright)
			for step in 2:
				kit.round_box(Vector3(x, 0.86 - step * 0.28, side * (SIDE + 0.06)), Vector3(0.66, 0.04, 0.24), 0.012, _rust())
			for hang: float in [-0.31, 0.31]:
				kit.box(Vector3(x + hang, 0.75, side * (SIDE + 0.06)), Vector3(0.025, 0.42, 0.2), iron)
	for end: float in [-1.0, 1.0]: # where one goes from car to car
		for i in 3:
			kit.round_box(Vector3(end * (HALF + 0.03 + i * 0.075), 2.2, 0), Vector3(0.05, 2.05 - i % 2 * 0.1, 1.05 - i % 2 * 0.1), 0.02, iron)


static func freight(kit: MeshKit) -> void:
	var planks := Paints.photo("planks", Color(0.33, 0.17, 0.115))
	var door := Paints.photo("planks", Color(0.37, 0.2, 0.13))
	var iron := _iron()
	var rust := _rust()
	_below(kit, false)
	kit.box(Vector3(0, 2.27, 0), Vector3(HALF * 2 - 0.08, 2.34, SIDE * 2 - 0.06), planks)
	_roof(kit, -HALF - 0.05, HALF + 0.05, SIDE + 0.07, 3.46, 0.34, rust, 8)
	for side: float in [-1.0, 1.0]:
		var z := side * (SIDE - 0.02)
		for x: float in [-3.56, -2.3, -1.06, 1.06, 2.3, 3.56]:
			kit.round_box(Vector3(x, 2.27, z), Vector3(0.1, 2.36, 0.09), 0.015, rust)
			for i in 6:
				Shapes.pole(kit, Vector3(x, 1.3 + i * 0.39, z + side * 0.04), Vector3(x, 1.3 + i * 0.39, z + side * 0.055), 0.018, iron)
		for x: float in [-2.93, -1.68, 1.68, 2.93]:
			var lean := 0.52 * signf(x) * (1.0 if absf(x) > 2.0 else -1.0)
			Shapes.pole(kit, Vector3(x - lean, 1.2, z + side * 0.01), Vector3(x + lean, 3.35, z + side * 0.01), 0.032, rust)
		for y: float in [1.14, 3.4]:
			kit.round_box(Vector3(0, y, z), Vector3(HALF * 2, 0.11, 0.1), 0.015, rust)
		# The door on its rail
		kit.box(Vector3(0, 2.25, z + side * 0.05), Vector3(1.9, 2.1, 0.07), door)
		for y: float in [1.3, 2.25, 3.2]:
			kit.round_box(Vector3(0, y, z + side * 0.095), Vector3(1.9, 0.1, 0.03), 0.01, rust)
		for x: float in [-0.9, 0.9]:
			kit.round_box(Vector3(x, 2.25, z + side * 0.095), Vector3(0.1, 2.1, 0.03), 0.01, rust)
			Shapes.pole(kit, Vector3(x * 0.8, 3.38, z + side * 0.1), Vector3(x * 0.8, 3.38, z + side * 0.13), 0.06, iron)
		kit.round_box(Vector3(0.45, 3.42, z + side * 0.09), Vector3(3.0, 0.05, 0.08), 0.012, iron)
	var brass := Paints.plain(Color(0.66, 0.5, 0.18), 0.35) # its lock
	kit.round_box(Vector3(0.8, 1.9, 1.35), Vector3(0.2, 0.2, 0.08), 0.025, brass)
	for x: float in [0.74, 0.86]:
		Shapes.pole(kit, Vector3(x, 1.98, 1.35), Vector3(x, 2.1, 1.35), 0.016, Paints.plain(Color(0.6, 0.6, 0.62), 0.3))
	kit.round_box(Vector3(0.8, 2.11, 1.35), Vector3(0.155, 0.035, 0.035), 0.015, Paints.plain(Color(0.6, 0.6, 0.62), 0.3))
	kit.round_box(Vector3(0.88, 2.07, 1.31), Vector3(0.42, 0.07, 0.03), 0.01, iron)
	for i in 6: # a ladder at the end
		Shapes.pole(kit, Vector3(HALF + 0.03, 1.35 + i * 0.37, -0.9), Vector3(HALF + 0.03, 1.35 + i * 0.37, -0.45), 0.014, iron)
	for z: float in [-0.9, -0.45]:
		Shapes.pole(kit, Vector3(HALF + 0.03, 1.2, z), Vector3(HALF + 0.03, 3.4, z), 0.018, iron)


## Its front is at -x
static func engine(kit: MeshKit) -> void:
	var red := _red()
	var iron := _iron()
	var gold := Paints.plain(Color(0.66, 0.5, 0.19), 0.55)
	var bright := Paints.plain(Color(0.6, 0.59, 0.56), 0.35)
	_below(kit, false)
	Shapes.pole(kit, Vector3(-0.85, 0.66, 0), Vector3(0.85, 0.66, 0), 0.4, _rust()) # fuel
	kit.box(Vector3(0, 1.12, 0), Vector3(HALF * 2 + 0.04, 0.06, SIDE * 2 + 0.1), _rust())
	# The hood over the engine
	kit.round_box(Vector3(-1.42, 1.96, 0), Vector3(4.0, 1.66, 1.62), 0.16, red)
	for side: float in [-1.0, 1.0]:
		var z := side * 0.81
		kit.box(Vector3(-1.42, 1.5, z), Vector3(3.62, 0.13, 0.02), gold)
		for i in 4: # doors with slits
			var x := -2.95 + i * 0.93
			kit.round_box(Vector3(x, 2.17, z), Vector3(0.84, 1.0, 0.035), 0.012, red)
			kit.box(Vector3(x, 2.3, z + side * 0.016), Vector3(0.62, 0.56, 0.006), iron)
			for k in 7:
				kit.box(Vector3(x, 2.07 + k * 0.077, z + side * 0.025), Vector3(0.62, 0.045, 0.012), red, Basis(Vector3.RIGHT, side * 0.6))
			kit.round_box(Vector3(x + 0.33, 1.83, z + side * 0.03), Vector3(0.03, 0.12, 0.03), 0.01, bright)
		# A rail along the walkway
		for i in 5:
			Shapes.pole(kit, Vector3(-3.45 + i * 0.95, 1.12, side * 1.2), Vector3(-3.45 + i * 0.95, 1.95, side * 1.2), 0.018, bright)
		Shapes.pole(kit, Vector3(-3.45, 1.95, side * 1.2), Vector3(0.6, 1.95, side * 1.2), 0.02, bright)
		for step in 3:
			kit.round_box(Vector3(-3.38, 0.9 - step * 0.24, side * 1.2), Vector3(0.44, 0.035, 0.2), 0.01, _rust())
		for x: float in [-3.6, -3.16]:
			kit.box(Vector3(x, 0.76, side * 1.2), Vector3(0.025, 0.7, 0.18), iron)
	kit.box(Vector3(-3.425, 1.95, 0), Vector3(0.02, 0.95, 0.9), iron)
	for i in 10:
		kit.box(Vector3(-3.44, 1.54 + i * 0.092, 0), Vector3(0.03, 0.045, 0.9), red, Basis(Vector3.BACK, 0.5))
	kit.box(Vector3(-3.424, 1.38, 0), Vector3(0.02, 0.13, 1.28), gold)
	for z: float in [-0.52, 0.52]:
		var on := 2.52
		Shapes.pole(kit, Vector3(-3.36, on, z), Vector3(-3.52, on, z), 0.13, iron)
		Shapes.pole(kit, Vector3(-3.51, on, z), Vector3(-3.53, on, z), 0.105, Paints.plain(Color(0.5, 0.49, 0.42), 0.12))
		Shapes.pole(kit, Vector3(-3.4, 1.42, z * 1.5), Vector3(-3.47, 1.42, z * 1.5), 0.07, Paints.plain(Color(0.45, 0.05, 0.04), 0.2))
	for side: float in [-1.0, 1.0]: # it pushes snow aside
		var turn := Basis(Vector3.UP, side * 0.5)
		kit.round_box(Vector3(-3.82, 0.6, side * 0.58), Vector3(0.05, 0.62, 1.32), 0.02, Paints.plain(Color(0.5, 0.36, 0.1), 0.65), turn)
		for i in 4:
			kit.box(Vector3(-3.85, 0.6, side * 0.58) + turn * Vector3(0, 0, (i - 1.5) * 0.32), Vector3(0.052, 0.6, 0.11), iron, turn * Basis(Vector3.RIGHT, 0.5))
	for x: float in [-2.6, -1.7]: # fans
		Shapes.pole(kit, Vector3(x, 2.76, 0), Vector3(x, 2.86, 0), 0.34, iron)
	Shapes.pole(kit, Vector3(-0.6, 2.75, 0), Vector3(-0.6, 3.15, 0), 0.12, _rust())
	Shapes.pole(kit, Vector3(-0.6, 3.14, 0), Vector3(-0.6, 3.155, 0), 0.095, iron)
	# The cab
	kit.round_box(Vector3(1.85, 2.3, 0), Vector3(2.55, 2.4, SIDE * 2), 0.07, red)
	_roof(kit, 0.45, 3.25, SIDE + 0.09, 3.48, 0.34, Paints.plain(Color(0.2, 0.2, 0.21), 0.8), 12)
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.UP, 0.0 if side > 0 else PI)
		kit.box(Vector3(1.85, 1.5, side * (SIDE + 0.004)), Vector3(2.4, 0.13, 0.02), gold)
		_window(kit, Vector3(1.3, 2.8, side * (SIDE - 0.005)), Vector2(1.0, 0.72), iron, turn, false)
		kit.round_box(Vector3(2.55, 2.2, side * (SIDE + 0.003)), Vector3(0.72, 2.02, 0.03), 0.012, iron)
		kit.round_box(Vector3(2.55, 2.2, side * (SIDE + 0.012)), Vector3(0.66, 1.96, 0.035), 0.015, red)
		_window(kit, Vector3(2.55, 2.8, side * (SIDE + 0.022)), Vector2(0.42, 0.6), iron, turn, false)
		kit.round_box(Vector3(2.3, 2.1, side * (SIDE + 0.05)), Vector3(0.13, 0.03, 0.03), 0.012, bright)
		for hand: float in [2.12, 2.98]:
			Shapes.pole(kit, Vector3(hand, 1.35, side * (SIDE + 0.06)), Vector3(hand, 2.6, side * (SIDE + 0.06)), 0.016, bright)
		_window(kit, Vector3(0.58, 3.12, side * 0.62), Vector2(0.86, 0.36), iron, Basis(Vector3.UP, -PI / 2), false)
		_window(kit, Vector3(3.12, 2.85, side * 0.6), Vector2(0.8, 0.6), iron, Basis(Vector3.UP, PI / 2), false)
	Shapes.snow(kit, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-1.5, 0.5, u), 2.79, lerpf(-0.78, 0.78, v)), 14, 9, 0.13, 6)
	Shapes.snow(kit, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-3.4, -2.9, u), 2.78, lerpf(-0.78, 0.78, v)), 6, 9, 0.1, 9)


## An old suitcase with straps
static func suitcase(kit: MeshKit, paint: Material) -> void:
	var strap := Paints.plain(Color(0.2, 0.13, 0.08), 0.7)
	var brass := Paints.plain(Color(0.6, 0.47, 0.22), 0.4)
	kit.round_box(Vector3(0, 0.22, 0), Vector3(0.64, 0.44, 0.2), 0.035, paint)
	kit.box(Vector3(0, 0.22, 0), Vector3(0.645, 0.445, 0.012), strap)
	for x: float in [-0.19, 0.19]:
		kit.round_box(Vector3(x, 0.22, 0), Vector3(0.045, 0.455, 0.215), 0.012, strap)
		kit.round_box(Vector3(x, 0.32, 0.11), Vector3(0.06, 0.05, 0.012), 0.005, brass)
		for y: float in [0.03, 0.41]:
			kit.round_box(Vector3(x * 1.6, y, 0), Vector3(0.06, 0.06, 0.21), 0.02, strap)
	for x: float in [-0.08, 0.08]:
		Shapes.pole(kit, Vector3(x, 0.43, 0), Vector3(x * 0.8, 0.5, 0), 0.012, strap)
	kit.round_box(Vector3(0, 0.505, 0), Vector3(0.16, 0.03, 0.035), 0.013, strap)


static func bench(kit: MeshKit) -> void:
	var wood := Paints.photo("planks", Color(0.36, 0.25, 0.16))
	var iron := _iron()
	for i in 4:
		kit.round_box(Vector3(0, 0.46, -0.2 + i * 0.12), Vector3(2.0, 0.035, 0.1), 0.012, wood)
	for i in 3:
		kit.round_box(Vector3(0, 0.62 + i * 0.13, 0.25 + i * 0.025), Vector3(2.0, 0.1, 0.03), 0.012, wood, Basis(Vector3.RIGHT, 0.18))
	for x: float in [-0.8, 0.8]:
		Shapes.pole(kit, Vector3(x, 0.05, -0.22), Vector3(x, 0.44, -0.18), 0.022, iron)
		Shapes.pole(kit, Vector3(x, 0.05, 0.26), Vector3(x, 0.44, 0.2), 0.022, iron)
		Shapes.pole(kit, Vector3(x, 0.44, 0.21), Vector3(x, 0.95, 0.32), 0.02, iron)
		Shapes.pole(kit, Vector3(x, 0.43, -0.22), Vector3(x, 0.43, 0.24), 0.02, iron)
		Shapes.pole(kit, Vector3(x, 0.66, -0.2), Vector3(x, 0.66, 0.26), 0.02, iron)
		Shapes.pole(kit, Vector3(x, 0.44, -0.2), Vector3(x, 0.66, -0.2), 0.018, iron)
