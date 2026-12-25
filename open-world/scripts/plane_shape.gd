class_name PlaneShape
## The supply plane, its nose at -z, and the parachute with the crate below it.
## They move, so no paint here may be fixed to the world.

const ENGINES: Array[Vector3] = [Vector3(-3.4, -0.55, 0), Vector3(3.4, -0.55, 0)]
const PROP := -6.55 # where they turn, along z
const GORES := 16 # strips of the parachute


static var _ready_parts := 0


## Works one shape out, long before the plane comes, or the game would stop
## for a moment. True as long as there was something to do
static func prepare() -> bool:
	var parts := [["supply plane", body], ["propeller", propeller], ["parachute", parachute], ["crate in the air", crate], ["fallen cloth", fallen], ["supplies", landed]]
	if _ready_parts >= parts.size():
		return false
	Shapes.ready(parts[_ready_parts][0], parts[_ready_parts][1])
	_ready_parts += 1
	return true


static func _olive() -> Material:
	return Paints.lacquer(Color(0.2, 0.225, 0.165))


static func _belly() -> Material:
	return Paints.lacquer(Color(0.36, 0.38, 0.39))


static func body(kit: MeshKit) -> void:
	var dark := Paints.plain(Color(0.05, 0.055, 0.06), 0.5)
	var glass := Paints.plain(Color(0.035, 0.05, 0.065), 0.1)
	var steel := Paints.plain(Color(0.42, 0.43, 0.44), 0.4)
	var hull := Hull.new([[-8.75, 0.06, -0.3, -0.12], [-8.5, 0.5, -0.78, 0.3], [-7.8, 0.92, -1.12, 0.66], [-7.0, 1.15, -1.28, 0.92], [-6.2, 1.28, -1.36, 1.48], [-5.0, 1.35, -1.4, 1.52], [1.6, 1.35, -1.4, 1.52], [4.6, 0.95, -0.72, 1.46], [7.4, 0.36, 0.25, 1.26], [8.7, 0.05, 0.75, 1.02]], 2.2)
	hull.patch(kit, Vector2(-8.75, deg_to_rad(-22)), Vector2(8.7, deg_to_rad(202)), 0.0, _olive(), 30, 22)
	hull.patch(kit, Vector2(-8.75, deg_to_rad(202)), Vector2(8.7, deg_to_rad(338)), 0.0, _belly(), 30, 14)
	for one: Array in [[-6.95, -6.3, 48, 88], [-6.95, -6.3, 92, 132], [-6.75, -6.1, 24, 45], [-6.75, -6.1, 135, 156]]:
		hull.patch(kit, Vector2(one[0] - 0.04, deg_to_rad(one[2] - 2.0)), Vector2(one[1] + 0.04, deg_to_rad(one[3] + 2.0)), 0.012, dark, 5, 5)
		hull.patch(kit, Vector2(one[0], deg_to_rad(one[2])), Vector2(one[1], deg_to_rad(one[3])), 0.02, glass, 5, 5)
	for i in 7:
		for from: float in [8.0, 156.0]:
			var z := -4.6 + i * 1.0
			hull.patch(kit, Vector2(z - 0.05, deg_to_rad(from - 2)), Vector2(z + 0.47, deg_to_rad(from + 18)), 0.01, dark, 2, 3)
			hull.patch(kit, Vector2(z, deg_to_rad(from)), Vector2(z + 0.42, deg_to_rad(from + 16)), 0.016, glass, 2, 3)
	hull.patch(kit, Vector2(2.6, deg_to_rad(158)), Vector2(3.9, deg_to_rad(212)), 0.012, dark, 4, 6) # the door is open
	hull.patch(kit, Vector2(5.0, deg_to_rad(-90)), Vector2(5.55, deg_to_rad(270)), 0.01, Paints.plain(Color(0.7, 0.33, 0.07), 0.6), 2, 24)
	for z: float in [-5.4, -3.0, 0.4, 2.2, 4.4, 6.4]: # seams
		hull.patch(kit, Vector2(z, deg_to_rad(-90)), Vector2(z + 0.03, deg_to_rad(270)), 0.006, dark, 1, 24)
	Shapes.pole(kit, Vector3(0, 1.45, -4.2), Vector3(0, 2.0, -3.9), 0.025, steel)
	Shapes.pole(kit, Vector3(0, 1.98, -3.9), Vector3(0, 3.55, 7.5), 0.012, dark)
	# Wings and tail: how far out, height, front edge, depth, thickness
	for side: float in [-1.0, 1.0]:
		_wing(kit, [[0.0, -0.95, -4.1, 4.7, 0.15], [3.8, -0.92, -4.1, 4.5, 0.14], [11.6, 0.1, -2.5, 2.3, 0.11], [12.6, 0.23, -2.1, 1.6, 0.09], [13.1, 0.29, -1.6, 0.7, 0.05]], Transform3D(Basis.from_scale(Vector3(side, 1, 1)), Vector3.ZERO), 20)
		_wing(kit, [[0.0, 1.0, 5.7, 2.2, 0.1], [3.5, 1.0, 6.4, 1.5, 0.09], [4.2, 1.0, 6.9, 0.8, 0.06]], Transform3D(Basis.from_scale(Vector3(side, 1, 1)), Vector3.ZERO), 8)
		for cut: Array in [[5.2, 1.0, -0.63], [8.6, 0.0, -0.18]]: # flaps
			BigPlaces._bar(kit, Vector3(side * cut[0], cut[2] - 0.02, cut[1] - 0.65), Vector3(side * cut[0], cut[2] - 0.02, cut[1] - 0.05), 0.03, dark)
		Shapes.pole(kit, Vector3(side * 12.95, 0.27, -1.75), Vector3(side * 12.95, 0.27, -1.55), 0.07, Paints.glow(Color(1.0, 0.1, 0.05) if side < 0 else Color(0.1, 1.0, 0.25), 2.0))
	_wing(kit, [[0.0, 0.0, 4.6, 4.0, 0.08], [0.9, 0.0, 5.9, 2.75, 0.09], [2.6, 0.0, 6.8, 1.75, 0.09], [3.1, 0.0, 7.3, 0.9, 0.06]], Transform3D(Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK), Vector3(0, 0.8, 0)), 8)
	for at in ENGINES:
		kit.piece("plane engine", Transform3D(Basis(), at), _engine)


static func _wing(kit: MeshKit, parts: Array, place: Transform3D, steps: int) -> void:
	var rows := Shapes.grid(func(u: float, v: float) -> Vector3:
		var out: float = u * parts[-1][0]
		var i := 0
		while i < parts.size() - 2 and out > parts[i + 1][0]:
			i += 1
		var share := inverse_lerp(parts[i][0], parts[i + 1][0], out)
		var deep: float = lerpf(parts[i][3], parts[i + 1][3], share)
		var angle := v * TAU
		var c := (cos(angle) + 1.0) / 2.0 # 0 in front, 1 behind
		var thick: float = 5.0 * lerpf(parts[i][4], parts[i + 1][4], share) * (0.2969 * sqrt(c) - 0.126 * c - 0.3516 * c * c + 0.2843 * c * c * c - 0.1036 * c * c * c * c)
		return place * Vector3(out, lerpf(parts[i][1], parts[i + 1][1], share) + thick * deep * (1.0 if v < 0.5 else -0.65), lerpf(parts[i][2], parts[i + 1][2], share) + c * deep), steps, 24)
	Shapes.sheet(kit, rows, _olive())


static func _engine(kit: MeshKit) -> void:
	var dark := Paints.plain(Color(0.05, 0.055, 0.06), 0.5)
	var steel := Paints.plain(Color(0.42, 0.43, 0.44), 0.4)
	var hull := Hull.new([[-6.3, 0.62, -0.62, 0.62], [-6.15, 0.74, -0.74, 0.74], [-5.2, 0.78, -0.78, 0.78], [-4.0, 0.66, -0.72, 0.62], [-2.0, 0.45, -0.6, 0.35], [-0.2, 0.06, -0.3, -0.1]], 2.0)
	hull.patch(kit, Vector2(-6.3, -PI / 2), Vector2(-0.2, PI * 1.5), 0.0, _olive(), 14, 24)
	hull.patch(kit, Vector2(-5.18, -PI / 2), Vector2(-5.1, PI * 1.5), 0.012, dark, 1, 24)
	Shapes.pole(kit, Vector3(0, 0, -6.22), Vector3(0, 0, -6.1), 0.62, dark)
	for i in 9: # its cylinders
		var way := Vector3(cos(i * TAU / 9), sin(i * TAU / 9), 0)
		Shapes.pole(kit, way * 0.2 + Vector3(0, 0, -6.25), way * 0.56 + Vector3(0, 0, -6.25), 0.085, steel)
	Shapes.pole(kit, Vector3(0, 0, -6.6), Vector3(0, 0, -6.2), 0.16, steel)
	Shapes.pole(kit, Vector3(0.55, -0.5, -4.9), Vector3(0.7, -0.62, -3.9), 0.1, Paints.photo("iron", Color(0.2, 0.15, 0.13)))


## Three blades, and the haze they make when they turn fast
static func propeller(kit: MeshKit) -> void:
	var dark := Paints.plain(Color(0.06, 0.06, 0.065), 0.5)
	var tip := Paints.plain(Color(0.7, 0.5, 0.08), 0.6)
	Figure._ball(kit, Vector3(0, 0, -0.05), Vector3(0.36, 0.36, 0.5), Paints.plain(Color(0.42, 0.43, 0.44), 0.4))
	for i in 3:
		var turn := Basis(Vector3.BACK, i * TAU / 3)
		for part in 5:
			kit.round_box(turn * Vector3(0, 0.3 + part * 0.33, 0), Vector3([0.16, 0.24, 0.27, 0.24, 0.17][part], 0.36, 0.045), 0.02, tip if part == 4 else dark, turn * Basis(Vector3.UP, 0.75 - part * 0.12))
	Shapes.pole(kit, Vector3(0, 0, -0.01), Vector3(0, 0, 0.01), 1.78, Paints.haze())


## The crate hangs below it, at y 0
static func parachute(kit: MeshKit) -> void:
	var rope := Paints.plain(Color(0.55, 0.52, 0.45))
	for gore in GORES:
		var rows := Shapes.grid(func(u: float, v: float) -> Vector3: return _canopy((gore + 1.0 - v) / GORES, lerpf(0.05, 1.0, u)), 10, 4)
		var color := cloth_color(gore)
		Shapes.sheet(kit, rows, Paints.canopy(color), Paints.canopy(color.darkened(0.2)))
		var from := _canopy(float(gore) / GORES, 1.0)
		var hook := Vector3(signf(from.x + 0.01) * 0.12, 2.3, signf(from.z + 0.01) * 0.12)
		Shapes.pole(kit, from, hook, 0.014, rope)
		Shapes.pole(kit, _canopy(float(gore) / GORES, 0.05), _canopy(float(gore) / GORES, 0.4) + Vector3(0, 0.02, 0), 0.012, rope)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			Shapes.pole(kit, Vector3(x * 0.12, 2.3, z * 0.12), Vector3(x * 0.55, 1.04, z * 0.55), 0.022, Paints.plain(Color(0.55, 0.27, 0.06)))


static func cloth_color(number: int) -> Color:
	return Color(0.76, 0.75, 0.7) if number % 2 else Color(0.72, 0.29, 0.07)


## around: 0 to 1, down: from the hole in the middle to the edge
static func _canopy(around: float, down: float) -> Vector3:
	var angle := around * TAU
	var full := absf(sin(around * GORES * PI)) # bulges between the lines
	var bend := down * 1.82
	var wide := 4.3 * sin(bend) * (1.0 + 0.05 * full * down)
	return Vector3(cos(angle) * wide, 8.6 + 2.9 * cos(bend) + 0.16 * full * down * down, sin(angle) * wide)


static func crate(kit: MeshKit) -> void:
	var wood := Paints.photo("planks", Color(0.42, 0.33, 0.21))
	var frame := Paints.photo("planks", Color(0.33, 0.25, 0.16))
	var strap := Paints.plain(Color(0.55, 0.27, 0.06), 0.75)
	var steel := Paints.plain(Color(0.42, 0.43, 0.44), 0.4)
	kit.box(Vector3(0, 0.54, 0), Vector3(1.08, 0.84, 1.08), Paints.plain(Color(0.08, 0.06, 0.04)))
	for turn_ in 4:
		var turn := Basis(Vector3.UP, turn_ * PI / 2)
		for i in 5: # boards
			kit.round_box(turn * Vector3(0, 0.2 + i * 0.172, 0.55), Vector3(1.12, 0.162, 0.03), 0.008, wood, turn * Basis(Vector3.BACK, 0.006 * sin(i * 5.0 + turn_)))
		for x: float in [-0.52, 0.52]:
			kit.round_box(turn * Vector3(x, 0.54, 0.58), Vector3(0.13, 0.88, 0.035), 0.01, frame, turn)
			for y: float in [0.2, 0.37, 0.72, 0.89]:
				Shapes.pole(kit, turn * Vector3(x, y, 0.595), turn * Vector3(x, y, 0.602), 0.012, steel)
		for y: float in [0.16, 0.92]:
			kit.round_box(turn * Vector3(0, y, 0.58), Vector3(0.93, 0.11, 0.035), 0.01, frame, turn)
		for x: float in [-0.27, 0.27]: # straps
			kit.box(turn * Vector3(x, 0.53, 0.603), Vector3(0.07, 0.98, 0.008), strap, turn)
			kit.round_box(turn * Vector3(x, 0.78, 0.612), Vector3(0.1, 0.07, 0.02), 0.008, steel, turn)
	for i in 6: # lid
		kit.round_box(Vector3(-0.5 + i * 0.2, 0.985, 0), Vector3(0.19, 0.035, 1.2), 0.01, wood)
	for x: float in [-0.27, 0.27]:
		kit.box(Vector3(x, 1.012, 0), Vector3(0.07, 0.01, 1.21), strap)
		kit.box(Vector3(0, 1.02, x), Vector3(1.21, 0.01, 0.07), strap)
	for x: float in [-0.45, 0.0, 0.45]: # runners
		kit.box(Vector3(x, 0.05, 0), Vector3(0.12, 0.1, 1.2), frame)


## The parachute in the snow beside the crate, still full of folds
static func fallen(kit: MeshKit) -> void:
	var middle := Vector3(-2.7, 0, 0.9)
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.55
	noise.fractal_octaves = 3
	var at := func(around: float, out: float) -> Vector3:
		var angle := around * TAU
		var far := out * (1.75 + 0.55 * sin(angle * 2.0 + 0.6) + 0.3 * sin(angle * 3.0 + 2.0) + 0.13 * sin(angle * 11.0))
		var twist := angle + 0.5 * sin(out * 3.0) + 0.16 * noise.get_noise_2d(angle * 3.0, out * 4.0) # nothing lies straight
		var spot := Vector2(cos(twist) * far * 1.25 + 0.55 * (1.0 - out), sin(twist) * far - 0.4 * (1.0 - out))
		var ridge := 1.0 - absf(noise.get_noise_2d(spot.x * 1.5, spot.y * 1.5)) * 3.4 # sharp creases
		var small := 1.0 - absf(noise.get_noise_2d(spot.x * 4.2 + 30.0, spot.y * 4.2)) * 3.0
		var folds := maxf(ridge, 0.0) * 0.24 + maxf(small, 0.0) * 0.07 + 0.1 * pow(absf(sin(angle * 8.0 + out * 3.0)), 3.0) * out
		return middle + Vector3(spot.x, 0.03 + folds * (1.0 - pow(out, 5.0)), spot.y)
	for gore in GORES:
		var color := cloth_color(gore)
		Shapes.sheet(kit, Shapes.grid(func(u: float, v: float) -> Vector3: return at.call((gore + 1.0 - v) / GORES, u), 22, 6), Paints.plain(color.darkened(0.12)))
	var rope := Paints.plain(Color(0.55, 0.52, 0.45))
	for i in 7: # its lines
		var last := Vector3(-0.5, 1.02, 0.1 * (i - 3))
		var to: Vector3 = at.call(0.9 + i * 0.045, 0.97)
		for k in 6:
			var share := (k + 1) / 6.0
			var next := last.lerp(to, 0.35) if k == 0 else Vector3(lerpf(-0.95, to.x, share), 0.045, lerpf(0.1 * (i - 3), to.z, share) + 0.12 * sin(k * 2.1 + i))
			if k == 0:
				next = Vector3(-0.68, 0.5, 0.1 * (i - 3))
			Shapes.pole(kit, last, next, 0.009, rope)
			last = next


## The crate where it came down
static func landed(kit: MeshKit) -> void:
	crate(kit)
	for turn_ in 4: # snow it has pushed up
		var turn := Basis(Vector3.UP, turn_ * PI / 2)
		Shapes.snow(kit, func(u: float, v: float) -> Vector3: return turn * Vector3(lerpf(-0.95, 0.95, u), 0, lerpf(0.5, 1.15, v)), 12, 7, 0.13 + 0.04 * (turn_ % 3), turn_)
	# What smokes
	var red := Paints.plain(Color(0.5, 0.06, 0.04), 0.5)
	Shapes.pole(kit, Vector3(0.9, 0.0, 0.6), Vector3(0.9, 0.24, 0.6), 0.055, red)
	Shapes.pole(kit, Vector3(0.9, 0.24, 0.6), Vector3(0.9, 0.3, 0.6), 0.04, Paints.plain(Color(0.42, 0.43, 0.44), 0.4))
	Shapes.pole(kit, Vector3(0.9, 0.1, 0.6), Vector3(0.9, 0.15, 0.6), 0.057, Paints.plain(Color(0.7, 0.68, 0.6)))
