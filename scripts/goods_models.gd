class_name GoodsModels
## Food, bandages, clothes and materials, made in code. All stand on y = 0.


## Says whether it knows this thing
static func draw(kit: MeshKit, id: String) -> bool:
	match id:
		"beans": _can(kit, "BEANS", Color(0.55, 0.2, 0.05), Color(0.88, 0.78, 0.55), Color(0.42, 0.13, 0.06))
		"soup": _can(kit, "SOUP", Color(0.48, 0.05, 0.05), Color(0.88, 0.85, 0.78), Color(0.72, 0.3, 0.06))
		"bread": _bread(kit)
		"chocolate": _chocolate(kit)
		"roast": _meat(kit, true)
		"meat": _meat(kit, false)
		"fish": _fish(kit, false)
		"fried_fish": _fish(kit, true)
		"potato": _potatoes(kit, false)
		"baked": _potatoes(kit, true)
		"bandage": _bandage(kit)
		"medicine": _medicine(kit)
		"splint": _splint(kit)
		"clothes": _clothes(kit)
		"coat": _coat(kit)
		"armor": _armor(kit)
		"cloth": _cloth(kit)
		"rounds": _rounds(kit)
		"wood": _firewood(kit)
		"planks": _planks(kit)
		"nails": _nails(kit)
		"stone": _stones(kit, false)
		"iron": _stones(kit, true)
		"hide": _hide(kit)
		"plate": _plate(kit)
		_: return false
	return true


static func _white() -> Material:
	return Paints.plain(Color(0.84, 0.82, 0.76))


static func _ball(kit: MeshKit, at: Vector3, size: Vector3, paint: Material) -> void:
	Solids.lump(kit, at, size, 0.0, 0, paint, 0, 7)


static func _can(kit: MeshKit, name: String, color: Color, band: Color, food: Color) -> void:
	var tin := Paints.metal(Color(0.66, 0.67, 0.69), 0.3)
	var line := PackedVector2Array([Vector2(0.004, 0.0), Vector2(0.004, 0.0375), Vector2(0.0, 0.039), Vector2(0.0005, 0.0418), Vector2(0.004, 0.0422), Vector2(0.006, 0.0402), Vector2(0.01, 0.0395), Vector2(0.106, 0.0395), Vector2(0.11, 0.0402), Vector2(0.112, 0.0422), Vector2(0.1155, 0.0418), Vector2(0.116, 0.039), Vector2(0.1125, 0.0375), Vector2(0.112, 0.034), Vector2(0.1132, 0.0325), Vector2(0.112, 0.031), Vector2(0.112, 0.022), Vector2(0.1128, 0.021), Vector2(0.112, 0.02), Vector2(0.112, 0.0)])
	Solids.turned(kit, Transform3D(), line, tin, 32, 50.0)
	Solids.bar(kit, Solids.curve([Vector3(0, 0.1138, 0.03), Vector3(0.008, 0.1142, 0.022), Vector3(0.0085, 0.1142, 0.012), Vector3(0, 0.1142, 0.006), Vector3(-0.0085, 0.1142, 0.012), Vector3(-0.008, 0.1142, 0.022), Vector3(0, 0.1138, 0.03)], 4), PackedVector2Array([Vector2(0.0022, 0.0009)]), tin, Vector3.UP, 2.0, 6)
	for part: Array in [[0.0125, 0.034, color], [0.034, 0.037, Color(0.75, 0.58, 0.25)], [0.037, 0.079, band], [0.079, 0.082, Color(0.75, 0.58, 0.25)], [0.082, 0.1035, color]]:
		Solids.turned(kit, Transform3D(), PackedVector2Array([Vector2(part[0], 0.039), Vector2(part[0], 0.0402), Vector2(part[1], 0.0402), Vector2(part[1], 0.039)]), Paints.plain(part[2], 0.5), 32)
	var bend := Solids.around(Vector3(0, 0.064, 0), 0.0405, 0.62)
	Solids.words(kit, name, 0.013, Paints.plain(color.darkened(0.3), 0.5), bend)
	var plate := Solids.around(Vector3(0, 0.046, 0), 0.04045, 0.62)
	for i in 7: # what is in it
		Solids.patch(kit, Solids.oval(Vector2((i - 3) * 0.0062, 0.0022 * (i % 2)), 0.0038, 0.0026, i * 0.9, 10), Paints.plain(food.lightened(0.06 * (i % 3)), 0.5), plate)
	Solids.words(kit, "400 g", 0.005, Paints.plain(band, 0.5), Solids.around(Vector3(0, 0.022, 0), 0.0405, 0.62))
	for i in 11: # the code of stripes on its back
		Solids.patch(kit, Solids.rectangle(Vector2(i * 0.0022, 0), 0.0008 + 0.0008 * (i % 3 % 2), 0.014), Paints.plain(Color(0.08, 0.08, 0.08), 0.5), Solids.around(Vector3(0, 0.057, 0), 0.0405, -1.6))


static func _bread(kit: MeshKit) -> void:
	var cut := func(at: Vector3) -> float: # 1 in the middle of a slash
		var way := fposmod((at.z + at.x * 0.55 + 0.026) / 0.052, 1.0)
		return clampf(1.0 - absf(way - 0.5) * 5.0, 0.0, 1.0) * clampf((at.y - 0.075) * 40.0, 0.0, 1.0) * clampf((0.105 - absf(at.z)) * 60.0, 0.0, 1.0)
	Solids.form(kit, func(u: float, v: float) -> Vector3:
		var angle := v * TAU
		var fat := pow(maxf(sin(u * PI), 0.0), 0.42)
		var at := Vector3(cos(angle) * 0.069 * fat, 0.05 + sin(angle) * (0.062 if sin(angle) > 0 else 0.05) * fat, -cos(u * PI) * 0.138)
		at.y = maxf(at.y, 0.004 * (1.0 - fat) + 0.002)
		var slash: float = cut.call(at)
		at.y -= 0.007 * slash * (1.0 - slash) * 4.0 * 0.6 - 0.004 * slash
		return at + Vector3(at.x, at.y - 0.05, 0).normalized() * 0.0014 * Solids.noise(at, 22.0) * fat, 64, 40, null, func(at: Vector3) -> Color:
		var crust := Color(0.72, 0.47, 0.22).lerp(Color(0.42, 0.2, 0.075), clampf((at.y - 0.02) * 11.0 + 0.22 * Solids.noise(at, 16.0), 0.0, 1.0))
		crust = crust.lerp(Color(0.87, 0.71, 0.46), pow(cut.call(at), 0.6) * 0.95)
		return crust.lerp(Color(0.9, 0.85, 0.75), 0.2 * clampf(Solids.noise(at, 34.0, 3) * 1.6, 0.0, 1.0)), 0.85)


static func _chocolate(kit: MeshKit) -> void:
	var dark := Paints.plain(Color(0.17, 0.075, 0.035), 0.35)
	Solids.block(kit, Vector3(0, 0.009, -0.075), Vector3(0.078, 0.01, 0.09), 0.0015, dark)
	for x in 3:
		for z in 3:
			Solids.block(kit, Vector3((x - 1) * 0.0255, 0.0145, -0.106 + z * 0.0262), Vector3(0.0235, 0.007, 0.0242), 0.0034, dark)
	var foil := Paints.metal(Color(0.8, 0.8, 0.82), 0.22, 14.0)
	Solids.form(kit, func(u: float, v: float) -> Vector3: # torn and crumpled
		var angle := v * TAU
		var round_ := Vector2(cos(angle), sin(angle))
		round_ /= pow(pow(absf(round_.x), 7.0) + pow(absf(round_.y), 7.0), 1.0 / 7.0)
		var loose := clampf(1.0 - u * 3.5, 0.0, 1.0)
		var z := lerpf(-0.052 + 0.012 * Solids.noise(Vector3(round_.x, round_.y, 0), 3.0, 2) * loose, 0.093, u)
		var wide := 1.0 + loose * (0.05 + 0.05 * Solids.noise(Vector3(round_.x, round_.y, u), 4.0))
		if u == 0.0:
			wide = 0.9
			z += 0.012
		return Vector3(round_.x * 0.0405 * wide, 0.0118 + round_.y * 0.0098 * wide * (1.0 + loose * 0.25), z), 18, 44, foil, Callable(), 0.8, 25.0)
	Solids.block(kit, Vector3(0, 0.012, 0.03), Vector3(0.085, 0.0222, 0.112), 0.0035, Paints.plain(Color(0.33, 0.035, 0.06), 0.4))
	for z: float in [-0.02, 0.08]:
		Solids.block(kit, Vector3(0, 0.012, z), Vector3(0.0856, 0.0228, 0.0035), 0.0008, Paints.metal(Color(0.8, 0.6, 0.28), 0.3))
	var top := Solids.on(Transform3D(Basis(Vector3.UP, PI / 2) * Basis(Vector3.RIGHT, -PI / 2), Vector3(0.008, 0.0235, 0.03)))
	Solids.words(kit, "ALPINE", 0.018, Paints.plain(Color(0.86, 0.68, 0.36), 0.35), top)
	Solids.words(kit, "milk chocolate", 0.0065, Paints.plain(Color(0.9, 0.85, 0.75), 0.4), func(at: Vector2) -> Transform3D: return top.call(at + Vector2(0, -0.022)))


## A leg with its bone, raw or roast
static func _meat(kit: MeshKit, done: bool) -> void:
	var fat := func(at: Vector3) -> float: # where the white side is
		return clampf((at.x * 14.0 + 0.4 * Solids.noise(at, 11.0) - 0.35) * 2.6, 0.0, 1.0)
	Solids.form(kit, func(u: float, v: float) -> Vector3:
		var angle := v * TAU
		var wide := 0.088 * pow(maxf(sin(pow(u, 0.72) * PI), 0.0), 0.6) * lerpf(1.08, 0.72, u) + 0.013 * u * (1.0 if u < 0.97 else 0.4)
		if u in [0.0, 1.0]:
			wide = 0.0
		var at := Vector3(cos(angle) * wide, 0.047 + sin(angle) * wide * 0.66, lerpf(-0.125, 0.105, u))
		at.y = maxf(at.y, 0.003)
		return at + Vector3(cos(angle), sin(angle), 0) * 0.0042 * Solids.noise(at, 13.0, 5) * minf(1.0, wide * 30.0), 44, 40, null, func(at: Vector3) -> Color:
		var white: float = fat.call(at)
		var streak := clampf(Solids.noise(at * Vector3(1, 1, 0.28), 60.0, 2) * 2.2 - 0.9, 0.0, 1.0)
		if done:
			var skin := Color(0.5, 0.23, 0.075).lerp(Color(0.2, 0.075, 0.03), clampf(0.5 + 0.7 * Solids.noise(at, 18.0, 7), 0.0, 1.0))
			return skin.lerp(Color(0.66, 0.38, 0.14), white * 0.6)
		return Color(0.5, 0.055, 0.06).lerp(Color(0.34, 0.03, 0.045), clampf(0.5 + Solids.noise(at, 14.0), 0.0, 1.0)).lerp(Color(0.86, 0.66, 0.6), maxf(streak * 0.6, white * 0.95)), 0.36 if done else 0.3)
	var bone := Paints.plain(Color(0.8, 0.7, 0.55) if done else Color(0.86, 0.79, 0.7), 0.5)
	Solids.turned(kit, Transform3D(Basis(Vector3.RIGHT, PI / 2 - 0.05), Vector3(0, 0.047, 0.08)), PackedVector2Array([Vector2(0, 0.012), Vector2(0.05, 0.0098), Vector2(0.07, 0.0105), Vector2(0.085, 0.013)]), bone, 14)
	for side: float in [-1.0, 1.0]:
		_ball(kit, Vector3(side * 0.0095, 0.052, 0.17), Vector3(0.026, 0.028, 0.032), bone)


## Lies on its side: its back towards -x, its head towards -z
static func _fish(kit: MeshKit, done: bool) -> void:
	var rows := [[0.0, 0.0, 0.0], [0.03, 0.0085, 0.006], [0.1, 0.0195, 0.0125], [0.2, 0.033, 0.0185], [0.35, 0.039, 0.021], [0.52, 0.036, 0.0185], [0.7, 0.025, 0.012], [0.85, 0.0145, 0.0065], [0.95, 0.0125, 0.004], [1.0, 0.0, 0.0]]
	var width := func(u: float, k: int) -> float:
		for i in rows.size() - 1:
			if u <= rows[i + 1][0]:
				return lerpf(rows[i][k], rows[i + 1][k], smoothstep(0.0, 1.0, (u - rows[i][0]) / (rows[i + 1][0] - rows[i][0])) if i > 0 else sqrt((u - rows[i][0]) / rows[i + 1][0]))
		return 0.0
	Solids.form(kit, func(u: float, v: float) -> Vector3:
		var angle := v * TAU
		var way := Vector2(cos(angle), sin(angle))
		var gill := 0.0012 * clampf(1.0 - absf(u - 0.215 - 0.03 * way.x * way.x) * 70.0, 0.0, 1.0) # behind the head
		return Vector3(way.x * width.call(u, 1), 0.0225 + way.y * (width.call(u, 2) - gill), -0.14 + u * 0.24), 52, 36, null, func(at: Vector3) -> Color:
		var u := (at.z + 0.14) / 0.24
		var across: float = at.x / maxf(width.call(u, 1), 0.001)
		var scale := 0.5 + 0.5 * sin(at.z * 1500.0 + sin(at.x * 900.0) * 1.6)
		var side := Color(0.27, 0.33, 0.33).lerp(Color(0.62, 0.66, 0.66), smoothstep(-0.65, 0.05, across)).lerp(Color(0.86, 0.85, 0.8), smoothstep(0.1, 0.7, across))
		if done:
			side = Color(0.38, 0.17, 0.05).lerp(Color(0.68, 0.4, 0.13), smoothstep(-0.6, 0.7, across)).lerp(Color(0.13, 0.055, 0.025), clampf(Solids.noise(at, 38.0) * 1.4 - 0.25, 0.0, 1.0))
			for bar in 4: # from the grill
				side = side.lerp(Color(0.09, 0.04, 0.02), 0.8 * clampf(1.6 - absf(at.z + 0.055 - bar * 0.035 + at.x * 0.6) * 480.0, 0.0, 1.0))
			return side
		side = side.darkened(0.16 * scale * (1.0 if u > 0.24 else 0.0))
		side = side.lerp(Color(0.12, 0.14, 0.14), 0.6 * clampf(Solids.noise(at, 170.0, 4) * 3.0 - 1.7, 0.0, 1.0) * float(across < 0.0))
		return side.lerp(Color(0.72, 0.36, 0.33), 0.35 * clampf(1.0 - absf(across) * 4.0, 0.0, 1.0) * float(u > 0.24)), 0.45 if done else 0.22)
	var fin := func(at: Vector3) -> Color:
		var ray := 0.5 + 0.5 * sin(at.x * 1100.0 + at.z * 500.0)
		return (Color(0.3, 0.13, 0.05) if done else Color(0.36, 0.4, 0.38)).darkened(0.3 * ray)
	for line: PackedVector2Array in [
		PackedVector2Array([Vector2(-0.009, 0.082), Vector2(-0.024, 0.115), Vector2(-0.038, 0.142), Vector2(-0.018, 0.134), Vector2(0.0, 0.122), Vector2(0.018, 0.134), Vector2(0.038, 0.142), Vector2(0.024, 0.115), Vector2(0.009, 0.082)]),
		PackedVector2Array([Vector2(-0.034, -0.06), Vector2(-0.055, -0.045), Vector2(-0.053, -0.03), Vector2(-0.044, 0.0), Vector2(-0.03, 0.005)]),
		PackedVector2Array([Vector2(0.03, -0.015), Vector2(0.049, 0.004), Vector2(0.043, 0.014), Vector2(0.024, 0.018)])]:
		Solids.cut(kit, Transform3D(Basis(), Vector3(0, 0.0225, 0)), line, 0.0034, 0.001, null, fin, 0.5)
	Solids.cut(kit, Transform3D(Basis(Vector3.BACK, 0.2) * Basis(Vector3.RIGHT, 0.12), Vector3(0.008, 0.0425, -0.078)), PackedVector2Array([Vector2(0, 0), Vector2(0.013, 0.018), Vector2(0.018, 0.035), Vector2(0.006, 0.036), Vector2(-0.003, 0.014)]), 0.002, 0.0006, null, fin, 0.5)
	_ball(kit, Vector3(-0.0045, 0.0335, -0.117), Vector3(0.0115, 0.0045, 0.0115), Paints.plain(Color(0.78, 0.75, 0.62) if not done else Color(0.85, 0.82, 0.75), 0.3))
	_ball(kit, Vector3(-0.0045, 0.0346, -0.117), Vector3(0.007, 0.004, 0.007), Paints.plain(Color(0.015, 0.015, 0.015), 0.1))


static func _potatoes(kit: MeshKit, done: bool) -> void:
	for one: Array in [[Vector3(-0.048, 0.034, 0.018), Vector3(0.075, 0.066, 0.108), 1, 0.3], [Vector3(0.042, 0.032, 0.036), Vector3(0.07, 0.062, 0.088), 5, -0.5], [Vector3(0.022, 0.034, -0.052), Vector3(0.105, 0.068, 0.074), 9, 0.2]]:
		var middle: Vector3 = one[0]
		var size: Vector3 = one[1]
		var turn := Basis(Vector3.UP, one[3])
		var eyes: Array[Vector3] = []
		for i in 7:
			var high := 0.95 - i * 0.26
			var angle: float = i * 2.4 + one[2]
			eyes.append(Vector3(cos(angle) * sqrt(1 - high * high), high, sin(angle) * sqrt(1 - high * high)))
		var near := func(way: Vector3) -> float: # to one of its eyes
			var most := 0.0
			for eye in eyes:
				most = maxf(most, clampf(1.0 - way.distance_to(eye) / 0.24, 0.0, 1.0))
			return most
		var split := func(way: Vector3) -> float: # where it burst open
			var line := way.x + 0.12 * Solids.noise(way, 3.0, one[2]) if size.z > size.x else way.z + 0.12 * Solids.noise(way, 3.0, one[2])
			var along := way.z if size.z > size.x else way.x
			return clampf(1.0 - absf(line) / (0.36 * sqrt(maxf(0.0, 1.0 - along * along * 1.5))), 0.0, 1.0) if way.y > 0.0 and absf(along) < 0.8 else 0.0
		var color := func(at: Vector3) -> Color:
			var way := (turn.inverse() * (at - middle) / size).normalized()
			var spot := clampf(Solids.noise(at, 32.0, one[2]) * 0.9, 0.0, 1.0)
			if done:
				var skin := Color(0.4, 0.23, 0.1).lerp(Color(0.13, 0.065, 0.03), clampf(0.4 + Solids.noise(at, 20.0, one[2]), 0.0, 1.0))
				return skin.lerp(Color(0.93, 0.8, 0.44).lerp(Color(0.85, 0.62, 0.25), spot), smoothstep(0.12, 0.32, split.call(way)))
			return Color(0.68, 0.5, 0.28).lerp(Color(0.47, 0.32, 0.17), spot).lerp(Color(0.24, 0.15, 0.08), 0.75 * pow(near.call(way), 1.4))
		Solids.lump(kit, middle, size, 0.07, one[2], null, 0, 22, turn, color, 0.85, func(way: Vector3) -> float:
			if done:
				var open: float = split.call(way)
				return 0.035 * open * (1.0 - open) * 4.0 - 0.02 * open + 0.02 * open * Solids.noise(way, 9.0)
			return -0.022 * pow(near.call(way), 1.5))


static func _bandage(kit: MeshKit) -> void:
	var gauze := Paints.rough(Color(0.86, 0.84, 0.78), 9.0)
	var line := PackedVector2Array([Vector2(-0.046, 0.0), Vector2(-0.046, 0.006)])
	for i in 9: # layers one sees from the side
		line.append(Vector2(-0.049 - 0.0012 * (i % 2), 0.0075 + i * 0.0042))
		line.append(Vector2(-0.0475, 0.0095 + i * 0.0042))
	line.append(Vector2(-0.047, 0.0452))
	for i in line.size():
		line.append(line[line.size() - 1 - i * 2] * Vector2(-1, 1))
	var lying := Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, 0.046, 0))
	Solids.turned(kit, lying, line, gauze, 32, 30.0)
	var path := PackedVector3Array()
	for i in 13:
		var share := i / 12.0
		path.append(Vector3(0.002 * sin(share * 5.0), 0.0028 + 0.0025 * absf(sin(share * 7.0)) * share, 0.012 + share * 0.125))
	Solids.bar(kit, path, PackedVector2Array([Vector2(0.0475, 0.0013)]), gauze, Vector3.UP, 8.0, 16)
	for i in 9: # loose threads
		var x := -0.042 + i * 0.0105
		Solids.bar(kit, PackedVector3Array([Vector3(x, 0.004, 0.136), Vector3(x + 0.002 * sin(i * 3.0), 0.0018, 0.143 + 0.003 * sin(i * 5.0))]), PackedVector2Array([Vector2.ONE * 0.0005]), _white(), Vector3.UP, 2.0, 4)
	Solids.turned(kit, lying, PackedVector2Array([Vector2(-0.024, 0.0445), Vector2(-0.024, 0.0466), Vector2(0.024, 0.0466), Vector2(0.024, 0.0445)]), Paints.plain(Color(0.87, 0.88, 0.88), 0.55), 32) # paper
	var red := Paints.plain(Color(0.65, 0.04, 0.04), 0.55)
	var bend := func(at: Vector2) -> Transform3D: # over the top
		var angle := 0.72 - at.y / 0.0469
		var way := Vector3(0, cos(angle), sin(angle))
		return Transform3D(Basis(Vector3.RIGHT, way.cross(Vector3.RIGHT), way), Vector3(at.x, 0.046, 0) + way * 0.0469)
	Solids.patch(kit, Solids.rectangle(Vector2.ZERO, 0.0095, 0.029), red, bend)
	for side: float in [-1.0, 1.0]:
		Solids.patch(kit, Solids.rectangle(Vector2(side * 0.0097, 0), 0.0098, 0.0095), red, bend)


static func _medicine(kit: MeshKit) -> void:
	Solids.turned(kit, Transform3D(), PackedVector2Array([Vector2(0.002, 0.0), Vector2(0.0, 0.026), Vector2(0.0015, 0.0292), Vector2(0.004, 0.03), Vector2(0.077, 0.03), Vector2(0.082, 0.027), Vector2(0.086, 0.0255), Vector2(0.089, 0.0255)]), Paints.plain(Color(0.62, 0.22, 0.025), 0.12), 32, 50.0)
	Solids.turned(kit, Transform3D(), PackedVector2Array([Vector2(0.014, 0.0295), Vector2(0.014, 0.0304), Vector2(0.066, 0.0304), Vector2(0.066, 0.0295)]), Paints.plain(Color(0.87, 0.86, 0.82), 0.6), 32)
	var cap := Paints.plain(Color(0.86, 0.86, 0.84), 0.45)
	Solids.form(kit, func(u: float, v: float) -> Vector3: # with ribs for the fingers
		var row: Vector2 = [Vector2(0.086, 0.0), Vector2(0.086, 0.0285), Vector2(0.088, 0.0305), Vector2(0.106, 0.0302), Vector2(0.109, 0.0285), Vector2(0.109, 0.024), Vector2(0.108, 0.023), Vector2(0.108, 0.0)][roundi(u * 7)]
		var rib := 0.0008 * signf(sin(v * TAU * 32.0 + 0.1)) if roundi(u * 7) in [2, 3] else 0.0
		return Vector3(sin(v * TAU) * (row.y + rib), row.x, cos(v * TAU) * (row.y + rib)), 7, 128, cap, Callable(), 0.8, 30.0)
	var ink := Paints.plain(Color(0.1, 0.12, 0.2), 0.6)
	Solids.patch(kit, Solids.rectangle(Vector2(0, 0.02), 0.046, 0.009), Paints.plain(Color(0.08, 0.28, 0.42), 0.6), Solids.around(Vector3(0, 0.039, 0), 0.0306, 0.62))
	Solids.words(kit, "ANTIBIOTIC", 0.0054, _white(), Solids.around(Vector3(0, 0.059, 0), 0.0308, 0.62))
	Solids.words(kit, "500 mg", 0.0085, ink, Solids.around(Vector3(0, 0.044, 0), 0.0307, 0.62))
	for i in 3:
		for k in 4:
			Solids.patch(kit, Solids.rectangle(Vector2((k - 1.5) * 0.011, 0), 0.009 - 0.003 * ((i + k) % 2), 0.0013), ink, Solids.around(Vector3(0, 0.033 - i * 0.0055, 0), 0.0307, 0.62))
	for one: Array in [[Vector3(0.056, 0.0058, 0.032), 0.4], [Vector3(0.07, 0.0058, 0.002), 2.0], [Vector3(0.034, 0.0058, 0.058), 1.2]]:
		var lying := Transform3D(Basis(Vector3.UP, one[1]) * Basis(Vector3.BACK, PI / 2), one[0])
		for half: Array in [[0.0, Color(0.62, 0.05, 0.05), 0.0059], [PI, Color(0.88, 0.85, 0.72), 0.0056]]:
			Solids.turned(kit, lying * Transform3D(Basis(Vector3.RIGHT, half[0])), PackedVector2Array([Vector2(-0.001, half[2]), Vector2(0.005, half[2]), Vector2(0.0082, half[2] * 0.8), Vector2(0.0102, half[2] * 0.45), Vector2(0.0107, 0.0)]), Paints.plain(half[1], 0.2), 12, 60.0)


static func _splint(kit: MeshKit) -> void:
	for x: float in [-0.047, 0.047]:
		var line := PackedVector2Array()
		for end: float in [-1.0, 1.0]:
			for k in 7:
				var angle := k * PI / 6
				line.append(Vector2(-cos(angle) * 0.022 * -end, end * (0.198 + sin(angle) * 0.014)))
		Solids.cut(kit, Transform3D(Basis(Vector3.UP, x * 0.5), Vector3(x, 0.012, 0)), line, 0.013, 0.003, Paints.grain(Color(0.62, 0.46, 0.28), Vector3.BACK, 5.0))
	var gauze := Paints.rough(Color(0.82, 0.79, 0.71), 9.0)
	for i in 3:
		var z := -0.13 + i * 0.13
		var path := PackedVector3Array()
		var sizes := PackedVector2Array()
		for k in 13:
			var wave := 0.0016 * (k % 2)
			path.append(Vector3(0.0, 0.0125, z - 0.026 + k * 0.0043))
			sizes.append(Vector2(0.076 + wave, 0.0095 + wave) if k > 0 and k < 12 else Vector2(0.073, 0.0075))
		Solids.bar(kit, path, sizes, gauze, Vector3.UP, 5.0, 24, 60.0)
		_ball(kit, Vector3(0.012, 0.0245, z), Vector3(0.022, 0.012, 0.018), gauze) # knot
		for side: float in [-1.0, 1.0]:
			Solids.bar(kit, Solids.curve([Vector3(0.012, 0.025, z), Vector3(0.012 + side * 0.016, 0.029, z + 0.008), Vector3(0.012 + side * 0.032, 0.0245, z + 0.018 + side * 0.004)], 4), PackedVector2Array([Vector2(0.004, 0.0012), Vector2(0.006, 0.0012)]), gauze, Vector3.UP, 4.0, 8)


## A pile of cloth that is folded a few times, its rounded folds towards +z
static func _folded(kit: MeshKit, colors: Array[Color], size: Vector3, seed_number: int) -> void:
	for i in colors.size():
		var paint := Paints.cloth(colors[i])
		var wide := size.x * (1.0 + 0.03 * sin(i * 4.0 + seed_number))
		var deep := size.z * (1.0 + 0.03 * cos(i * 3.0 + seed_number))
		for leaf in 2: # each piece is folded over itself
			Solids.form(kit, func(u: float, v: float) -> Vector3:
				var angle := v * TAU
				var way := Vector2(cos(angle), sin(angle))
				way /= pow(pow(absf(way.x), 9.0) + pow(absf(way.y), 9.0), 1.0 / 9.0)
				var x := (u - 0.5) * wide
				var corner := pow(maxf(1.0 - pow(absf(u - 0.5) * 2.0, 14.0), 0.0), 0.5)
				var thick := size.y * 0.26 * (0.35 + 0.65 * corner) * (1.0 - 0.35 * maxf(0.0, -way.x) * float(absf(way.x) > 0.98))
				var z := way.x * (deep * 0.5 - (0.012 * (1.0 - corner)) - 0.004 * leaf)
				var sag := size.y * 0.13 * Solids.noise(Vector3(x, i * 3.0, z), 11.0, seed_number)
				if u in [0.0, 1.0]:
					thick *= 0.4
				return Vector3(x, (i + 0.27 + leaf * 0.48) * size.y + way.y * thick + sag, z), 16, 28, paint, Callable(), 0.8, 70.0)


static func _clothes(kit: MeshKit) -> void:
	var blue := Color(0.13, 0.19, 0.27)
	_folded(kit, [Color(0.3, 0.27, 0.22), Color(0.16, 0.16, 0.17), blue], Vector3(0.34, 0.036, 0.26), 2)
	var top := 0.108
	var paint := Paints.cloth(blue)
	for side: float in [-1.0, 1.0]: # collar with a lining, turned over
		Solids.bar(kit, Solids.curve([Vector3(side * 0.004, top + 0.004, -0.045), Vector3(side * 0.05, top + 0.011, -0.078), Vector3(side * 0.062, top + 0.014, -0.113)], 5), PackedVector2Array([Vector2(0.008, 0.005), Vector2(0.02, 0.007), Vector2(0.025, 0.008), Vector2(0.026, 0.008), Vector2(0.024, 0.008)]), Paints.rough(Color(0.52, 0.43, 0.31), 14.0, 1.2, "fleece"), Vector3.UP, 3.0, 12, 70.0)
	Solids.bar(kit, Solids.curve([Vector3(-0.062, top + 0.014, -0.113), Vector3(0, top + 0.018, -0.13), Vector3(0.062, top + 0.014, -0.113)], 5), PackedVector2Array([Vector2(0.02, 0.008)]), Paints.rough(Color(0.52, 0.43, 0.31), 14.0, 1.2, "fleece"), Vector3.UP, 3.0, 12, 70.0)
	Solids.bar(kit, PackedVector3Array([Vector3(0, top, -0.05), Vector3(0, top + 0.003, 0.04), Vector3(0, top, 0.124)]), PackedVector2Array([Vector2(0.007, 0.003)]), paint, Vector3.UP, 4.0, 10)
	var brass := Paints.metal(Color(0.7, 0.55, 0.3), 0.35)
	for i in 30:
		Solids.block(kit, Vector3(0.0012 * (1 if i % 2 else -1), top + 0.0055, -0.046 + i * 0.0056), Vector3(0.0052, 0.002, 0.003), 0.0005, brass)
	Solids.block(kit, Vector3(0, top + 0.008, -0.035), Vector3(0.007, 0.003, 0.011), 0.001, brass)
	for side: float in [-1.0, 1.0]:
		Solids.block(kit, Vector3(side * 0.095, top + 0.002, 0.045), Vector3(0.085, 0.008, 0.06), 0.003, paint)
		Solids.block(kit, Vector3(side * 0.095, top + 0.007, 0.027), Vector3(0.088, 0.006, 0.024), 0.0025, paint)


static func _coat(kit: MeshKit) -> void:
	var navy := Color(0.05, 0.065, 0.13)
	_folded(kit, [navy, navy.lightened(0.05), navy], Vector3(0.36, 0.045, 0.28), 5)
	var top := 0.136
	var wool := Paints.cloth(navy.lightened(0.04))
	for side: float in [-1.0, 1.0]: # wide lapels
		var line := PackedVector2Array([Vector2(0.004, 0.0), Vector2(0.045, -0.06), Vector2(0.092, -0.072), Vector2(0.083, -0.09), Vector2(0.098, -0.128), Vector2(0.03, -0.13)])
		for i in line.size():
			line[i].x *= side
		Solids.cut(kit, Transform3D(Basis(), Vector3(0, top + 0.003, 0)), line, 0.008, 0.003, wool, Callable(), 0.8, 60.0)
	Solids.bar(kit, PackedVector3Array([Vector3(0.012, top, 0.0), Vector3(0.012, top + 0.002, 0.07), Vector3(0.012, top - 0.001, 0.134)]), PackedVector2Array([Vector2(0.003, 0.0022)]), wool, Vector3.UP, 3.0, 8)
	var gold := Paints.metal(Color(0.78, 0.58, 0.24), 0.28)
	for z: float in [0.018, 0.062, 0.106]:
		for x: float in [-0.05, 0.05]:
			Solids.turned(kit, Transform3D(Basis(), Vector3(x, top - 0.002, z)), PackedVector2Array([Vector2(0, 0.0085), Vector2(0.004, 0.0105), Vector2(0.006, 0.0095), Vector2(0.0055, 0.0075), Vector2(0.0085, 0.004), Vector2(0.009, 0.0)]), gold, 16)
	for x: float in [-0.125, 0.125]: # bands of his rank
		Solids.block(kit, Vector3(x, top + 0.001, 0.1), Vector3(0.07, 0.004, 0.008), 0.001, gold)


static func _armor(kit: MeshKit) -> void:
	var olive := Paints.cloth(Color(0.15, 0.165, 0.11))
	var strap := Paints.cloth(Color(0.085, 0.095, 0.065))
	var body := Solids.outline([Vector2(-0.1, -0.15), Vector2(-0.055, -0.135), Vector2(0, -0.105), Vector2(0.055, -0.135), Vector2(0.1, -0.15), Vector2(0.125, -0.1), Vector2(0.135, -0.05), Vector2(0.18, -0.005), Vector2(0.19, 0.09), Vector2(0.178, 0.18), Vector2(0.09, 0.197), Vector2(-0.09, 0.197), Vector2(-0.178, 0.18), Vector2(-0.19, 0.09), Vector2(-0.18, -0.005), Vector2(-0.135, -0.05), Vector2(-0.125, -0.1)], 3)
	Solids.cut(kit, Transform3D(Basis(), Vector3(0, 0.022, 0)), body, 0.044, 0.014, olive, Callable(), 0.8, 60.0)
	var plate := Solids.outline([Vector2(-0.1, -0.07), Vector2(0.1, -0.07), Vector2(0.135, 0.0), Vector2(0.142, 0.165), Vector2(-0.142, 0.165), Vector2(-0.135, 0.0)], 3)
	Solids.cut(kit, Transform3D(Basis(), Vector3(0, 0.049, 0)), plate, 0.024, 0.009, olive, Callable(), 0.8, 60.0)
	for side: float in [-1.0, 1.0]:
		Solids.bar(kit, Solids.curve([Vector3(side * 0.082, 0.04, -0.12), Vector3(side * 0.085, 0.05, -0.17), Vector3(side * 0.08, 0.035, -0.215), Vector3(side * 0.078, 0.012, -0.235)], 4), PackedVector2Array([Vector2(0.032, 0.011)]), olive, Vector3.UP, 4.0, 14, 60.0)
		Solids.block(kit, Vector3(side * 0.084, 0.0575, -0.15), Vector3(0.05, 0.008, 0.026), 0.003, Paints.plain(Color(0.06, 0.06, 0.055), 0.4))
	for z: float in [-0.045, -0.014, 0.017]: # rows of webbing, sewn down
		for i in 6:
			Solids.block(kit, Vector3(-0.0875 + i * 0.035, 0.0625, z), Vector3(0.0325, 0.006, 0.019), 0.0025, strap)
	for i in 3:
		var x := -0.088 + i * 0.088
		Solids.block(kit, Vector3(x, 0.075, 0.105), Vector3(0.078, 0.032, 0.1), 0.007, olive)
		Solids.block(kit, Vector3(x, 0.0925, 0.082), Vector3(0.081, 0.008, 0.058), 0.003, Paints.cloth(Color(0.19, 0.205, 0.14)))
		Solids.block(kit, Vector3(x, 0.0975, 0.1), Vector3(0.022, 0.006, 0.05), 0.002, strap)
		Solids.turned(kit, Transform3D(Basis(), Vector3(x, 0.1, 0.112)), PackedVector2Array([Vector2(0, 0.0065), Vector2(0.002, 0.006), Vector2(0.003, 0.0)]), Paints.metal(Color(0.2, 0.2, 0.19), 0.35), 12)


static func _cloth(kit: MeshKit) -> void:
	_folded(kit, [Color(0.4, 0.37, 0.31), Color(0.53, 0.49, 0.41), Color(0.47, 0.42, 0.34)], Vector3(0.24, 0.032, 0.2), 9)
	# One end hangs over the edge, with its threads
	var paint := Paints.cloth(Color(0.47, 0.42, 0.34))
	Solids.bar(kit, Solids.curve([Vector3(0.05, 0.094, -0.02), Vector3(0.057, 0.0965, 0.06), Vector3(0.065, 0.088, 0.106), Vector3(0.07, 0.05, 0.114), Vector3(0.068, 0.022, 0.118)], 5), PackedVector2Array([Vector2(0.034, 0.002), Vector2(0.036, 0.0022)]), paint, Vector3(0, 0.6, 0.8), 6.0, 14, 60.0)
	for i in 10:
		var x := 0.037 + i * 0.007
		Solids.bar(kit, PackedVector3Array([Vector3(x, 0.024, 0.118), Vector3(x + 0.002 * sin(i * 3.0), 0.013 + 0.003 * sin(i * 5.0), 0.119)]), PackedVector2Array([Vector2.ONE * 0.0007]), Paints.plain(Color(0.62, 0.57, 0.47)), Vector3.RIGHT, 2.0, 4)


static func _cartridge(kit: MeshKit, place: Transform3D) -> void:
	Solids.turned(kit, place, PackedVector2Array([Vector2(0, 0.0), Vector2(0, 0.0078), Vector2(0.0015, 0.0086), Vector2(0.003, 0.0086), Vector2(0.0036, 0.007), Vector2(0.005, 0.007), Vector2(0.0062, 0.0085), Vector2(0.033, 0.0081), Vector2(0.0335, 0.0074)]), Paints.metal(Color(0.8, 0.6, 0.27), 0.25), 12)
	Solids.turned(kit, place, PackedVector2Array([Vector2(0.0325, 0.0076), Vector2(0.038, 0.0075), Vector2(0.044, 0.0062), Vector2(0.0485, 0.0038), Vector2(0.0503, 0.0)]), Paints.metal(Color(0.66, 0.36, 0.2), 0.3), 12, 60.0)


static func _rounds(kit: MeshKit) -> void:
	var card := Paints.plain(Color(0.5, 0.4, 0.25), 0.9)
	var inner := Paints.plain(Color(0.36, 0.28, 0.17), 0.95)
	var middle := Vector3(-0.03, 0, -0.025)
	Solids.block(kit, middle + Vector3(0, 0.0015, 0), Vector3(0.126, 0.003, 0.084), 0.0005, card)
	for side: float in [-1.0, 1.0]:
		Solids.block(kit, middle + Vector3(side * 0.062, 0.025, 0), Vector3(0.002, 0.05, 0.084), 0.0005, card)
		Solids.block(kit, middle + Vector3(0, 0.025, side * 0.041), Vector3(0.126, 0.05, 0.002), 0.0005, card)
	Solids.block(kit, middle + Vector3(0, 0.016, 0), Vector3(0.122, 0.03, 0.08), 0.0005, inner)
	Solids.block(kit, middle + Vector3(0, 0.068, -0.059), Vector3(0.126, 0.002, 0.052), 0.0005, card, Basis(Vector3.RIGHT, 0.8)) # its lid
	for x in 6: # rounds in rows, some gone
		for z in 4:
			if (x * 5 + z * 3) % 7 not in [2, 5]:
				_cartridge(kit, Transform3D(Basis(), middle + Vector3(-0.0505 + x * 0.0202, 0.02, -0.0297 + z * 0.0198)))
	var front := Solids.on(Transform3D(Basis(), middle + Vector3(0, 0.025, 0.0422)))
	Solids.patch(kit, Solids.rectangle(Vector2.ZERO, 0.108, 0.034), Paints.plain(Color(0.45, 0.06, 0.04), 0.7), front)
	Solids.words(kit, "9 mm", 0.017, Paints.plain(Color(0.87, 0.8, 0.62), 0.7), Solids.on(Transform3D(Basis(), middle + Vector3(-0.014, 0.0255, 0.0425))))
	Solids.words(kit, "50", 0.011, Paints.plain(Color(0.87, 0.8, 0.62), 0.7), Solids.on(Transform3D(Basis(), middle + Vector3(0.038, 0.025, 0.0425))))
	_cartridge(kit, Transform3D(Basis(), Vector3(0.056, 0, 0.034)))
	for one: Array in [[Vector3(-0.03, 0.0086, 0.05), 1.2], [Vector3(0.03, 0.0086, 0.062), 2.2]]:
		_cartridge(kit, Transform3D(Basis(Vector3.UP, one[1]) * Basis(Vector3.RIGHT, PI / 2), one[0]))


static func _firewood(kit: MeshKit) -> void:
	var bark := Paints.photo("bark", Color(0.27, 0.2, 0.15), 2.2, 1.6)
	for one: Array in [[Vector3(0, 0.068, -0.08), 0.05, 1, true], [Vector3(0.01, 0.064, 0.077), -0.04, 4, false], [Vector3(0.015, 0.188, 0.0), 0.1, 8, true]]:
		var turn := Basis(Vector3.UP, one[1])
		var middle: Vector3 = one[0]
		var seed_number: int = one[2]
		var round_ := func(share: float, v: float, wide: float) -> Vector3:
			var angle := v * TAU
			var way := Vector3(0, sin(angle), cos(angle))
			var far := 0.069 * wide * (1.0 + 0.07 * Solids.noise(Vector3(share, way.y, way.z), 2.0, seed_number))
			if not one[3]: # split: flat on two sides
				far = minf(far, 0.028 * wide / maxf(way.dot(Vector3(0, 0.8, 0.6)), 0.001))
				far = minf(far, 0.04 * wide / maxf(way.dot(Vector3(0, 0.5, -0.866)), 0.001))
			return middle + turn * (way * far + Vector3((share - 0.5) * 0.45, 0, 0))
		if one[3]:
			Solids.form(kit, func(u: float, v: float) -> Vector3: return round_.call(0.01 + u * 0.98, v, 1.0 if u not in [0.0, 1.0] else 0.95), 12, 24, bark, Callable(), 0.8, 70.0)
			_ball(kit, middle + turn * Vector3(0.07, 0.045, 0.045), Vector3(0.05, 0.05, 0.05), bark) # where a branch was
		else:
			Solids.form(kit, func(u: float, v: float) -> Vector3: return round_.call(0.012 + u * 0.976, v, 0.985), 8, 40, Paints.grain(Color(0.66, 0.47, 0.28), Vector3.RIGHT, 5.0), Callable(), 0.8, 30.0)
			Solids.form(kit, func(u: float, v: float) -> Vector3:
				var at: Vector3 = round_.call(0.012 + u * 0.976, v, 1.0)
				var way := Vector3(0, sin(v * TAU), cos(v * TAU))
				return at if way.dot(Vector3(0, 0.8, 0.6)) < 0.36 and way.dot(Vector3(0, 0.5, -0.866)) < 0.5 else middle + (at - middle) * Vector3(1, 0.9, 0.9), 8, 40, bark, Callable(), 0.8, 50.0)
		for end: float in [0.0, 1.0]: # the ends show their rings
			var core := middle + turn * Vector3((end - 0.5) * 0.45, 0, 0)
			Solids.form(kit, func(u: float, v: float) -> Vector3:
				return (round_.call(end, v, 0.96 * u) as Vector3) if u < 0.99 else round_.call(0.03 if end == 0.0 else 0.97, v, 0.955), 16, 40, null, func(at: Vector3) -> Color:
				var far := (at - core).length() / 0.069
				var ring := pow(0.5 + 0.5 * sin(far * 48.0 + 1.4 * Solids.noise(at, 25.0)), 2.0)
				var wood := Color(0.78, 0.6, 0.38).lerp(Color(0.56, 0.37, 0.2), 0.75 * ring).lerp(Color(0.5, 0.3, 0.16), clampf(0.5 - far * 1.4, 0.0, 0.5))
				return wood.darkened(0.6 * clampf(1.0 - absf(sin(atan2(at.y - core.y, at.z - core.z) * 1.5 + seed_number)) * 14.0, 0.0, 1.0) * clampf(1.2 - far, 0.0, 1.0)), 0.9)


static func _planks(kit: MeshKit) -> void:
	var tones := [Color(0.52, 0.38, 0.24), Color(0.6, 0.44, 0.27), Color(0.46, 0.35, 0.24), Color(0.63, 0.47, 0.3)]
	for i in 4:
		var middle: Vector3 = [Vector3(-0.06, 0.016, 0.0), Vector3(0.062, 0.016, 0.012), Vector3(-0.045, 0.047, -0.01), Vector3(0.066, 0.047, 0.004)][i]
		var turn := Basis(Vector3.UP, [0.0, 0.03, -0.05, 0.05][i])
		var half := 0.35 + 0.012 * sin(i * 3.0)
		var line := PackedVector2Array()
		for end: float in [-1.0, 1.0]: # sawn roughly, and one with a crack
			for k in 7:
				var x := lerpf(-0.055, 0.055, k / 6.0) * -end
				var split := 0.07 if i == 3 and end > 0 and k == 3 else 0.05 if i == 0 and end < 0 and k == 2 else 0.0
				line.append(Vector2(x, end * (half - split + 0.0035 * sin(k * 4.0 + i))))
		Solids.cut(kit, Transform3D(turn, middle), line, 0.029, 0.0025, Paints.grain(tones[i], Vector3.BACK, 3.2), Callable(), 0.8, 30.0)
		var top := Solids.on(Transform3D(turn * Basis(Vector3.RIGHT, -PI / 2), middle + Vector3(0, 0.0149, 0)))
		for k in 2: # knots
			var at := Vector2(0.028 * sin(i * 2.0 + k * 3.0), 0.21 * sin(i * 1.3 + k * 2.6 + 0.6))
			Solids.patch(kit, Solids.oval(at, 0.0105, 0.017), Paints.plain((tones[i] as Color).darkened(0.35)), top)
			Solids.patch(kit, Solids.oval(at, 0.006, 0.0105), Paints.plain((tones[i] as Color).darkened(0.62)), func(spot: Vector2) -> Transform3D: return (top.call(spot) as Transform3D).translated(Vector3(0, 0.0003, 0)))
		for end: float in [-1.0, 1.0]: # rust where nails were
			for x: float in [-0.03, 0.03]:
				Solids.patch(kit, Solids.oval(Vector2(x, end * (half - 0.075)), 0.004, 0.005), Paints.plain(Color(0.16, 0.08, 0.045)), top)


static func _nails(kit: MeshKit) -> void:
	for i in 14:
		var turn := Basis(Vector3.UP, i * 2.1) * Basis(Vector3.RIGHT, 0.1 * sin(i * 3.0))
		var at := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.011 * sqrt(i * 2.0) + Vector3(0, 0.0055 + 0.0022 * (i % 4), 0)
		var paint := Paints.metal(Color(0.42, 0.22, 0.12), 0.7) if i % 5 == 2 else Paints.metal(Color(0.5, 0.51, 0.54), 0.35)
		var place := Transform3D(turn * Basis(Vector3.RIGHT, PI / 2), at)
		Solids.turned(kit, place, PackedVector2Array([Vector2(-0.053, 0.0), Vector2(-0.044, 0.0027), Vector2(0.036, 0.0027), Vector2(0.0365, 0.0032), Vector2(0.0385, 0.0032), Vector2(0.039, 0.0027), Vector2(0.044, 0.0029), Vector2(0.0455, 0.0072), Vector2(0.0475, 0.0078), Vector2(0.0485, 0.0068), Vector2(0.0488, 0.0)]), paint, 9, 40.0)


static func _stones(kit: MeshKit, ore: bool) -> void:
	for one: Array in [[Vector3(-0.055, 0.052, 0.02), Vector3(0.145, 0.125, 0.135), 0.4, 3], [Vector3(0.072, 0.04, 0.042), Vector3(0.115, 0.095, 0.11), 1.1, 8], [Vector3(0.025, 0.045, -0.075), Vector3(0.135, 0.105, 0.1), 2.0, 14]]:
		var seed_number: int = one[3]
		var paint := Paints.photo("cliff", Color(0.24, 0.17, 0.145) if ore else Color(0.42, 0.41, 0.4), 9.0, 1.4)
		var turn := Basis(Vector3(0.4, 1, 0.2).normalized(), one[2])
		Solids.lump(kit, one[0], one[1], 0.07, seed_number, paint, 13, 20, turn)
		if ore: # veins that stand out where the rock wore off
			for vein: Array in [[Color(0.44, 0.17, 0.06), 0.85, 0], [Color(0.36, 0.34, 0.35), 0.35, 40]]:
				Solids.lump(kit, one[0], one[1], 0.07, seed_number, Paints.metal(vein[0], vein[1], 9.0), 13, 20, turn, Callable(), 0.8, func(way: Vector3) -> float:
					return 0.012 - 0.05 * smoothstep(0.1, 0.32, absf(Solids.noise(way, 1.6, seed_number + vein[2]))) + 0.006 * Solids.noise(way, 5.0))


static func _hide(kit: MeshKit) -> void:
	var line := Solids.outline([Vector2(0, -0.235), Vector2(0.035, -0.2), Vector2(0.06, -0.165), Vector2(0.13, -0.2), Vector2(0.172, -0.222), Vector2(0.193, -0.195), Vector2(0.175, -0.155), Vector2(0.135, -0.115), Vector2(0.125, -0.03), Vector2(0.13, 0.06), Vector2(0.15, 0.115), Vector2(0.2, 0.165), Vector2(0.208, 0.2), Vector2(0.18, 0.217), Vector2(0.13, 0.19), Vector2(0.07, 0.175), Vector2(0.025, 0.2), Vector2(0.0, 0.25), Vector2(-0.025, 0.2), Vector2(-0.07, 0.175), Vector2(-0.13, 0.19), Vector2(-0.18, 0.217), Vector2(-0.208, 0.2), Vector2(-0.2, 0.165), Vector2(-0.15, 0.115), Vector2(-0.13, 0.06), Vector2(-0.125, -0.03), Vector2(-0.135, -0.115), Vector2(-0.175, -0.155), Vector2(-0.193, -0.195), Vector2(-0.172, -0.222), Vector2(-0.13, -0.2), Vector2(-0.06, -0.165), Vector2(-0.035, -0.2)], 3)
	var many := line.size()
	Solids.form(kit, func(u: float, v: float) -> Vector3: # from the middle over the edge and back below
		var out := line[roundi(v * many) % many]
		var share := u / 0.8 if u < 0.8 else (1.0 - u) / 0.2
		var at := Vector2(0, out.y * 0.75).lerp(out, share)
		var wave := 0.012 * Solids.noise(Vector3(at.x, 0, at.y), 7.0, 3) * share + 0.013
		var fur := 0.0035 * Solids.noise(Vector3(at.x, 0, at.y * 0.4), 50.0) * minf(1.0, share * 3.0) if u < 0.79 else 0.0
		return Vector3(at.x, maxf(0.001, wave - 0.009 * share + 0.011 + fur) if u < 0.81 else 0.0, at.y), 25, many, null, func(at: Vector3) -> Color:
		var edge := 1.0
		for i in range(0, many, 2):
			edge = minf(edge, line[i].distance_to(Vector2(at.x, at.z)) * 22.0)
		var fur := Color(0.44, 0.29, 0.17).lerp(Color(0.33, 0.2, 0.115), clampf(0.5 + 0.8 * Solids.noise(at * Vector3(1, 1, 0.3), 70.0, 2), 0.0, 1.0))
		fur = fur.lerp(Color(0.14, 0.085, 0.05), 0.8 * clampf(1.0 - absf(at.x) * 26.0, 0.0, 1.0)) # along the back
		return Color(0.74, 0.62, 0.47).lerp(fur, clampf(edge, 0.0, 1.0)), 0.95, 80.0)


static func _plate(kit: MeshKit) -> void:
	var iron := Paints.metal(Color(0.36, 0.35, 0.36), 0.5, 3.5)
	var line := PackedVector2Array([Vector2(-0.19, -0.15), Vector2(0.19, -0.15), Vector2(0.2, -0.14), Vector2(0.2, 0.14), Vector2(0.19, 0.15), Vector2(-0.17, 0.15), Vector2(-0.2, 0.125), Vector2(-0.2, -0.14)])
	Solids.cut(kit, Transform3D(Basis(), Vector3(0, 0.008, 0)), line, 0.012, 0.0025, iron)
	for z: float in [-0.118, 0.118]: # a frame that is welded on
		Solids.block(kit, Vector3(0, 0.018, z), Vector3(0.39, 0.009, 0.044), 0.0025, iron)
	for x: float in [-0.172, 0.172]:
		Solids.block(kit, Vector3(x, 0.0178, 0), Vector3(0.044, 0.009, 0.196), 0.0025, iron)
	var rust := Paints.metal(Color(0.4, 0.17, 0.07), 0.85, 9.0)
	for z: float in [-0.095, 0.095]:
		var weld := PackedVector2Array()
		for i in 26:
			weld.append(Vector2(-0.148 + i * 0.0118, 0.0026 + 0.001 * (i % 2)))
		Solids.turned(kit, Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(0, 0.0145, z)), weld, rust, 8, 80.0)
	var bolt := Paints.metal(Color(0.55, 0.55, 0.57), 0.35)
	for x: float in [-0.172, 0.0, 0.172]:
		for z: float in [-0.118, 0.118]:
			Solids.turned(kit, Transform3D(Basis(), Vector3(x, 0.0215, z)), PackedVector2Array([Vector2(0, 0.0165), Vector2(0.0022, 0.016), Vector2(0.0024, 0.0)]), rust, 18)
			Solids.turned(kit, Transform3D(Basis(Vector3.UP, x * 9.0 + z * 5.0), Vector3(x, 0.0232, z)), PackedVector2Array([Vector2(0, 0.0115), Vector2(0.0065, 0.0115), Vector2(0.008, 0.0095), Vector2(0.008, 0.0)]), bolt, 6, 25.0)
