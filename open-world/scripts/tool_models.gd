class_name ToolModels
## Tools and weapons made in code. All are held at the origin and point along
## -z, with the handle at the height SHAFT. A hand closes around handles that
## are about three centimeters thick.

const SHAFT := Vector3(0, -0.07, 0)
const LYING := Transform3D(Solids.AHEAD, SHAFT) # what is made upright, along the handle


static func draw(kit: MeshKit, id: String) -> void:
	match id:
		"pick": _pick(kit)
		"hammer": _hammer(kit)
		"sledge": _sledge(kit)
		"knife": _knife(kit)
		"machete": _machete(kit)
		"bat": _bat(kit)
		"spear": _spear(kit)
		"torch": _torch(kit)
		"bow": _bow(kit)
		"arrow": _arrows(kit)
		"one_arrow": arrow(kit, Transform3D()) # as it flies


static func ash() -> Material:
	return Paints.grain(Color(0.6, 0.43, 0.26))


static func steel() -> Material:
	return Paints.metal(Color(0.62, 0.63, 0.65), 0.35)


static func dark_iron() -> Material:
	return Paints.metal(Color(0.27, 0.27, 0.29), 0.5)


static func leather() -> Material:
	return Paints.rough(Color(0.17, 0.1, 0.065), 5.0)


## A handle of an oval shape. rows: z, half as wide, half as high, how far it bends up
static func _handle(kit: MeshKit, rows: Array, paint: Material) -> void:
	var path := PackedVector3Array()
	var sizes := PackedVector2Array()
	for one: Array in rows:
		path.append(SHAFT + Vector3(0, one[3], one[0]))
		sizes.append(Vector2(one[1], one[2]))
	Solids.bar(kit, path, sizes, paint, Vector3.UP, 2.4, 14)


static func _rivet(kit: MeshKit, at: Vector3, radius: float, wide: float, paint: Material) -> void:
	Solids.turned(kit, Transform3D(Basis(Vector3.BACK, PI / 2), at), PackedVector2Array([Vector2(-wide, 0), Vector2(-wide, radius * 0.7), Vector2(-wide * 0.93, radius), Vector2(wide * 0.93, radius), Vector2(wide, radius * 0.7), Vector2(wide, 0)]), paint, 10)


static func _pick(kit: MeshKit) -> void:
	_handle(kit, [[0.15, 0.018, 0.021, 0.0], [0.142, 0.0215, 0.027, 0.0], [0.1, 0.0185, 0.023, 0.0], [0.0, 0.0165, 0.0205, 0.0], [-0.3, 0.016, 0.02, 0.0], [-0.55, 0.018, 0.023, 0.0], [-0.72, 0.021, 0.03, 0.0], [-0.745, 0.0205, 0.029, 0.0]], ash())
	Solids.block(kit, SHAFT + Vector3(0, 0, -0.746), Vector3(0.006, 0.05, 0.006), 0.001, steel()) # the wedge
	var iron := dark_iron()
	var path := Solids.curve([Vector3(0, -0.45, -0.615), Vector3(0, -0.3, -0.672), Vector3(0, -0.16, -0.695), Vector3(0, -0.07, -0.7), Vector3(0, 0.02, -0.695), Vector3(0, 0.16, -0.672), Vector3(0, 0.31, -0.615)], 4)
	var sizes := PackedVector2Array()
	for at in path:
		var far := at.y + 0.07 # a chisel below, a point above
		var share := clampf(absf(far) / 0.38, 0.0, 1.0)
		var eye := maxf(0.0, 1.0 - absf(far) / 0.055)
		sizes.append(Vector2(lerpf(0.019, 0.026 if far < 0 else 0.0035, share) + 0.013 * eye, lerpf(0.023, 0.003, pow(share, 1.3)) + 0.008 * eye))
	Solids.bar(kit, path, sizes, iron, Vector3.BACK, 4.0, 16, 45.0)
	for end: Array in [[path[0], path[2], 0.0265, 0.0265], [path[-1], path[-3], 0.0042, 0.008]]: # bare where it strikes
		Solids.bar(kit, PackedVector3Array([end[0], (end[0] as Vector3).lerp(end[1], 0.55)]), PackedVector2Array([Vector2(end[2], 0.0036), Vector2(end[3], 0.0072)]), steel(), Vector3.BACK, 4.0, 16, 45.0)


static func _hammer(kit: MeshKit) -> void:
	_handle(kit, [[0.08, 0.0145, 0.0185, 0.0], [0.074, 0.017, 0.0225, 0.0], [0.045, 0.0165, 0.022, 0.0], [0.0, 0.0145, 0.018, 0.0], [-0.05, 0.0155, 0.0205, 0.0], [-0.11, 0.0125, 0.0165, 0.0], [-0.2, 0.0105, 0.0145, 0.0], [-0.27, 0.012, 0.0165, 0.0], [-0.312, 0.0118, 0.0162, 0.0]], ash())
	Solids.block(kit, SHAFT + Vector3(0, 0, -0.3125), Vector3(0.004, 0.026, 0.004), 0.0008, steel())
	var iron := Paints.metal(Color(0.36, 0.37, 0.4), 0.35)
	Solids.block(kit, Vector3(0, -0.07, -0.29), Vector3(0.036, 0.046, 0.038), 0.006, iron)
	# Neck and face below the handle
	Solids.turned(kit, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, -0.088, -0.29)), PackedVector2Array([Vector2(0, 0.0155), Vector2(0.012, 0.013), Vector2(0.024, 0.0132), Vector2(0.032, 0.0185), Vector2(0.036, 0.0195), Vector2(0.055, 0.0195), Vector2(0.058, 0.0175)]), iron, 18)
	Solids.turned(kit, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, -0.1455, -0.29)), PackedVector2Array([Vector2(0, 0.0172), Vector2(0.0018, 0.0165), Vector2(0.0026, 0.0)]), steel(), 18)
	for side: float in [-1.0, 1.0]: # the claw, split and bent back
		var path := Solids.curve([Vector3(side * 0.0085, -0.052, -0.29), Vector3(side * 0.0095, -0.022, -0.289), Vector3(side * 0.0115, 0.008, -0.278), Vector3(side * 0.0145, 0.032, -0.256), Vector3(side * 0.0165, 0.044, -0.236)], 4)
		var sizes := PackedVector2Array()
		for i in path.size():
			var share := float(i) / (path.size() - 1)
			sizes.append(Vector2(lerpf(0.0088, 0.0055, share), lerpf(0.0155, 0.0014, pow(share, 0.8))))
		Solids.bar(kit, path, sizes, iron, Vector3.BACK, 4.0, 12, 45.0)


static func _sledge(kit: MeshKit) -> void:
	_handle(kit, [[0.13, 0.0165, 0.02, 0.0], [0.122, 0.0195, 0.025, 0.0], [0.085, 0.0175, 0.022, 0.0], [0.0, 0.0165, 0.0205, 0.0], [-0.35, 0.0165, 0.021, 0.0], [-0.6, 0.0175, 0.0225, 0.0], [-0.79, 0.019, 0.025, 0.0], [-0.81, 0.0185, 0.0245, 0.0]], ash())
	Solids.wound(kit, LYING, 0.62, 0.7, 0.021, 0.004, 7, Paints.plain(Color(0.09, 0.09, 0.1), 0.6), 14) # tape where blows miss
	var iron := dark_iron()
	var flat := Transform3D(Basis.from_scale(Vector3(0.95, 1, 1.05)) * Basis(Vector3.UP, PI / 8), Vector3(0, -0.07, -0.76))
	Solids.turned(kit, flat, PackedVector2Array([Vector2(-0.098, 0.038), Vector2(-0.088, 0.0465), Vector2(-0.066, 0.0475), Vector2(-0.058, 0.0425), Vector2(0.058, 0.0425), Vector2(0.066, 0.0475), Vector2(0.088, 0.0465), Vector2(0.098, 0.038)]), iron, 8, 20.0)
	for side: float in [-1.0, 1.0]: # worn bright
		Solids.turned(kit, Transform3D(flat.basis * Basis(Vector3.RIGHT, 0.0 if side > 0 else PI), flat.origin + Vector3(0, side * 0.0975, 0)), PackedVector2Array([Vector2(0, 0.0375), Vector2(0.002, 0.035), Vector2(0.0035, 0.0)]), steel(), 24)
	Solids.block(kit, SHAFT + Vector3(0, 0, -0.811), Vector3(0.006, 0.04, 0.006), 0.001, steel())


static func _knife(kit: MeshKit) -> void:
	var iron := steel()
	# Scales of dark wood on both sides of the steel
	var side := Solids.outline([Vector2(-0.066, 0.0145), Vector2(-0.03, 0.0135), Vector2(0.01, 0.0165), Vector2(0.045, 0.0145), Vector2(0.066, 0.018), Vector2(0.072, 0.002), Vector2(0.066, -0.019), Vector2(0.045, -0.0155), Vector2(0.015, -0.0185), Vector2(-0.02, -0.0145), Vector2(-0.052, -0.0175), Vector2(-0.066, -0.0135)], 3)
	var upright := Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 1, 0)) # the outline goes along z and y
	for one: float in [-1.0, 1.0]:
		Solids.cut(kit, Transform3D(upright, SHAFT + Vector3(one * 0.0075, 0, 0)), side, 0.011, 0.0045, Paints.grain(Color(0.23, 0.12, 0.065), Vector3.BACK, 7.0), Callable(), 0.8, 70.0)
	Solids.cut(kit, Transform3D(upright, SHAFT), side, 0.0042, 0.0004, iron)
	for z: float in [-0.045, 0.0, 0.045]:
		_rivet(kit, SHAFT + Vector3(0, -0.001, z), 0.0036, 0.0134, Paints.metal(Color(0.72, 0.55, 0.28), 0.3))
	Solids.block(kit, Vector3(0, -0.0715, -0.071), Vector3(0.023, 0.041, 0.011), 0.003, iron)
	Solids.blade(kit, [[0.074, -0.053, -0.071, -0.086, 0.0042], [0.1, -0.0525, -0.071, -0.0895, 0.0042], [0.16, -0.052, -0.0705, -0.0895, 0.004], [0.21, -0.0525, -0.0695, -0.0875, 0.0036], [0.24, -0.0555, -0.0685, -0.083, 0.003], [0.262, -0.0605, -0.0685, -0.0765, 0.0022], [0.275, -0.068, -0.068, -0.068, 0.0]], iron, Paints.metal(Color(0.8, 0.81, 0.83), 0.2))


static func _machete(kit: MeshKit) -> void:
	var grip := Paints.plain(Color(0.055, 0.055, 0.05), 0.55)
	_handle(kit, [[0.087, 0.011, 0.018, -0.008], [0.08, 0.0145, 0.024, -0.007], [0.062, 0.0148, 0.022, -0.003], [0.035, 0.0142, 0.0185, 0.0], [0.0, 0.0148, 0.0205, 0.0], [-0.03, 0.014, 0.0185, 0.0], [-0.05, 0.0148, 0.0215, -0.001], [-0.066, 0.013, 0.021, -0.001]], grip)
	for z: float in [-0.042, 0.002, 0.046]:
		_rivet(kit, SHAFT + Vector3(0, 0, z), 0.0048, 0.0152, steel())
	# A loop through the end
	var loop := PackedVector3Array()
	for i in 13:
		var angle := i * TAU / 12
		loop.append(SHAFT + Vector3(0.012 * sin(angle), -0.012 - 0.03 * (1 - cos(angle)), 0.074 + 0.012 * sin(angle)))
	Solids.bar(kit, loop, PackedVector2Array([Vector2.ONE * 0.0018]), Paints.plain(Color(0.33, 0.29, 0.2)), Vector3(1, 0, 0.3), 2.0, 6)
	var dark := Paints.metal(Color(0.34, 0.33, 0.33), 0.5)
	Solids.blade(kit, [[0.06, -0.05, -0.078, -0.089, 0.0036], [0.1, -0.0475, -0.084, -0.0945, 0.0036], [0.25, -0.044, -0.086, -0.1, 0.0034], [0.38, -0.0385, -0.088, -0.106, 0.0032], [0.46, -0.036, -0.086, -0.1065, 0.003], [0.51, -0.0385, -0.081, -0.1005, 0.0028], [0.54, -0.047, -0.074, -0.088, 0.0024], [0.555, -0.063, -0.066, -0.069, 0.001]], dark, steel())


static func _bat(kit: MeshKit) -> void:
	var line := PackedVector2Array([Vector2(-0.139, 0.0), Vector2(-0.138, 0.012), Vector2(-0.133, 0.021), Vector2(-0.126, 0.0245), Vector2(-0.119, 0.0225), Vector2(-0.111, 0.0172), Vector2(-0.09, 0.015), Vector2(0.1, 0.0152), Vector2(0.22, 0.0178), Vector2(0.34, 0.0235), Vector2(0.45, 0.0305), Vector2(0.55, 0.0345), Vector2(0.7, 0.0355), Vector2(0.725, 0.0345), Vector2(0.741, 0.0285), Vector2(0.745, 0.018), Vector2(0.742, 0.0)])
	Solids.turned(kit, LYING, line, Paints.grain(Color(0.7, 0.52, 0.31), Vector3.BACK, 4.0), 24, 50.0)
	Solids.wound(kit, LYING, -0.108, 0.14, 0.0163, 0.0013, 17, Paints.rough(Color(0.1, 0.095, 0.095), 6.0), 16)
	for y: float in [0.38, 0.394]: # burnt rings below the mark of its maker
		var wide := lerpf(0.0235, 0.0305, (y - 0.34) / 0.11) + 0.0003
		Solids.turned(kit, LYING, PackedVector2Array([Vector2(y - 0.002, wide - 0.001), Vector2(y - 0.002, wide), Vector2(y + 0.002, wide + 0.0002), Vector2(y + 0.002, wide - 0.001)]), Paints.plain(Color(0.16, 0.09, 0.05)), 24)
	var mark := func(at: Vector2) -> Transform3D: # runs along the barrel
		var angle := at.y / 0.036
		var way := Vector3(cos(angle), sin(angle), 0)
		return Transform3D(Basis(Vector3.FORWARD, Vector3(-sin(angle), cos(angle), 0), way), SHAFT + way * 0.0359 + Vector3(0, 0, -0.62 - at.x))
	var burnt := Paints.plain(Color(0.2, 0.11, 0.06))
	Solids.words(kit, "BALKAN", 0.013, burnt, mark)
	for y: float in [-0.0125, 0.0125]:
		for i in 6:
			Solids.patch(kit, Solids.rectangle(Vector2(-0.035 + i * 0.014, y), 0.014, 0.0015), burnt, mark)


static func _spear(kit: MeshKit) -> void:
	# A peeled branch that is not quite straight, with knots
	var path := PackedVector3Array()
	var sizes := PackedVector2Array()
	for i in 39:
		var z := 0.5 - i * 0.05
		var off := clampf((absf(z) - 0.2) * 4.0, 0.0, 1.0) # straight where the hands are
		path.append(SHAFT + Vector3(0.004 * sin(z * 5.0) * off, 0.004 * sin(z * 3.7 + 1.0) * off, z))
		var knot := 0.0022 if i in [6, 17, 24, 31] else 0.0
		sizes.append(Vector2.ONE * (lerpf(0.0158, 0.0138, i / 38.0) + knot))
	sizes[0] = Vector2.ONE * 0.012
	Solids.bar(kit, path, sizes, Paints.grain(Color(0.48, 0.34, 0.21), Vector3.BACK, 6.0), Vector3.UP, 2.0, 12, 60.0)
	Solids.wound(kit, LYING, 1.26, 1.415, 0.0148, 0.0035, 13, Paints.rough(Color(0.5, 0.42, 0.29), 8.0), 12)
	var iron := dark_iron()
	Solids.turned(kit, LYING, PackedVector2Array([Vector2(1.36, 0.0185), Vector2(1.365, 0.0195), Vector2(1.42, 0.0155), Vector2(1.46, 0.009), Vector2(1.47, 0.0)]), iron, 12)
	var rings: Array[PackedVector3Array] = [] # a leaf with a ridge on both sides
	for one: Array in [[1.44, 0.004, 0.006], [1.455, 0.015, 0.0065], [1.475, 0.0265, 0.006], [1.5, 0.029, 0.0055], [1.54, 0.0225, 0.0045], [1.58, 0.012, 0.003], [1.605, 0.0, 0.0]]:
		rings.append(PackedVector3Array([SHAFT + Vector3(one[2], 0, -one[0]), SHAFT + Vector3(0, one[1], -one[0]), SHAFT + Vector3(-one[2], 0, -one[0]), SHAFT + Vector3(0, -one[1], -one[0])]))
	Solids.shell(kit, rings, steel(), 25.0)


static func _torch(kit: MeshKit) -> void:
	var path := PackedVector3Array()
	var sizes := PackedVector2Array()
	for i in 13:
		path.append(SHAFT + Vector3(0, 0, 0.12 - i * 0.05))
		sizes.append(Vector2(0.0155 + 0.0012 * sin(i * 2.1), 0.016 + 0.0012 * cos(i * 1.7)))
	Solids.bar(kit, path, sizes, Paints.grain(Color(0.36, 0.25, 0.16), Vector3.BACK, 6.0), Vector3.UP, 2.6, 9, 30.0)
	# Rags, wound and tied, black where they burn
	Solids.form(kit, func(u: float, v: float) -> Vector3:
		var angle := v * TAU
		var far := 0.044 * pow(sin(clampf(u * 0.93 + 0.05, 0.0, 1.0) * PI), 0.42)
		if u in [0.0, 1.0]:
			far = 0.0
		far *= 1.0 + 0.09 * sin(u * 34.0 + angle) + 0.1 * Solids.noise(Vector3(cos(angle), sin(angle), u * 4.0), 1.5, 4)
		return SHAFT + Vector3(cos(angle) * far, sin(angle) * far, -0.41 - u * 0.17), 26, 18, null, func(at: Vector3) -> Color:
		return Color(0.42, 0.34, 0.24).lerp(Color(0.035, 0.03, 0.028), clampf((-at.z - 0.42) * 14.0 + 0.4 * Solids.noise(at, 30.0), 0.0, 1.0)), 0.95)
	Solids.wound(kit, LYING, 0.4, 0.43, 0.019, 0.003, 4, Paints.rough(Color(0.45, 0.38, 0.27), 8.0))
	# Tongues of fire that lick upwards
	for one: Array in [[Color(1.0, 0.3, 0.04), 1.5, 5, 0.03, 0.2], [Color(1.0, 0.58, 0.12), 2.0, 4, 0.022, 0.14], [Color(1.0, 0.85, 0.45), 2.4, 2, 0.017, 0.085]]:
		var fire := Paints.flame(one[0], one[1])
		for i: int in one[2]:
			var angle: float = i * TAU / one[2] + one[1]
			var from := SHAFT + Vector3(cos(angle) * 0.024, sin(angle) * 0.02, -0.49 - 0.02 * sin(i * 2.0))
			var long: float = one[4] * (0.8 + 0.3 * absf(sin(i * 2.3 + one[1])))
			var tongue := Solids.curve([from, from + Vector3(cos(angle) * 0.022, 0.25 * long + sin(angle) * 0.02, -long * 0.3), from + Vector3(cos(angle + 1.0) * 0.02, 0.62 * long, -long * 0.48), from + Vector3(cos(angle) * 0.004, long, -long * 0.5)], 4)
			var wide := PackedVector2Array()
			for k in tongue.size():
				var share := float(k) / (tongue.size() - 1)
				wide.append(Vector2.ONE * one[3] * maxf(0.03, pow(1.0 - share, 0.75) * (0.75 + 0.7 * share)))
			Solids.bar(kit, tongue, wide, fire, Vector3(0.2, 0.1, 1).normalized(), 2.0, 9, 180.0)


static func _bow(kit: MeshKit) -> void:
	# Across the arm, so that it stands upright when the arm is raised
	var through := [Vector3(0, 0.12, -0.56), Vector3(0, 0.1, -0.52), Vector3(0, 0.05, -0.44), Vector3(0, -0.012, -0.32), Vector3(0, -0.055, -0.19), Vector3(0, -0.071, -0.07)]
	for i in range(5, -1, -1):
		through.append(through[i] * Vector3(1, 1, -1))
	var path := Solids.curve(through, 4)
	var sizes := PackedVector2Array()
	for at in path:
		var far := absf(at.z)
		sizes.append(Vector2(lerpf(0.0165, 0.0075, clampf((far - 0.1) / 0.45, 0.0, 1.0)), lerpf(0.0165, 0.006, clampf((far - 0.05) / 0.3, 0.0, 1.0))))
	Solids.bar(kit, path, sizes, Paints.grain(Color(0.45, 0.27, 0.14), Vector3.BACK, 6.0), Vector3.UP, 2.6, 12, 50.0)
	var grip := Transform3D(Solids.AHEAD, Vector3(0, -0.0725, 0))
	Solids.wound(kit, grip, -0.062, 0.062, 0.0188, 0.0014, 11, leather(), 14)
	for side: float in [-1.0, 1.0]: # horn tips, tied on
		Solids.bar(kit, PackedVector3Array([Vector3(0, 0.107, side * 0.532), Vector3(0, 0.12, side * 0.556), Vector3(0, 0.137, side * 0.576)]), PackedVector2Array([Vector2(0.0092, 0.0078), Vector2(0.008, 0.0068), Vector2(0.004, 0.0035)]), Paints.plain(Color(0.13, 0.11, 0.09), 0.35), Vector3.UP, 2.0, 10)
		Solids.wound(kit, Transform3D(Basis(Vector3.RIGHT, side * 0.98), Vector3(0, 0.075, side * 0.477)), -0.012, 0.012, 0.0092, 0.0012, 5, Paints.plain(Color(0.5, 0.44, 0.33)), 10)
	var string := Paints.plain(Color(0.72, 0.67, 0.55))
	Solids.bar(kit, PackedVector3Array([Vector3(0, 0.12, -0.55), Vector3(0, 0.12, 0.55)]), PackedVector2Array([Vector2.ONE * 0.0017]), string, Vector3.UP, 2.0, 6)
	Solids.turned(kit, Transform3D(Solids.AHEAD, Vector3(0, 0.12, 0)), PackedVector2Array([Vector2(-0.05, 0.0017), Vector2(-0.048, 0.0026), Vector2(0.048, 0.0026), Vector2(0.05, 0.0017)]), Paints.plain(Color(0.25, 0.08, 0.06)), 6)


static func arrow(kit: MeshKit, place: Transform3D) -> void:
	var up := place * Transform3D(Solids.AHEAD)
	Solids.turned(kit, up, PackedVector2Array([Vector2(-0.35, 0.0), Vector2(-0.35, 0.0045), Vector2(-0.338, 0.0055), Vector2(0.33, 0.005), Vector2(0.345, 0.003)]), Paints.grain(Color(0.62, 0.46, 0.28), Vector3.BACK, 7.0), 8, 60.0)
	Solids.wound(kit, up, 0.3, 0.33, 0.005, 0.0014, 5, Paints.plain(Color(0.5, 0.43, 0.3)), 8)
	Solids.wound(kit, up, -0.215, -0.205, 0.0052, 0.001, 3, Paints.plain(Color(0.5, 0.1, 0.07)), 8)
	var rings: Array[PackedVector3Array] = []
	for one: Array in [[0.322, 0.003, 0.0025], [0.336, 0.004, 0.0026], [0.34, 0.0145, 0.002], [0.36, 0.0105, 0.002], [0.395, 0.0, 0.0]]:
		rings.append(PackedVector3Array([place * Vector3(0, one[2], -one[0]), place * Vector3(one[1], 0, -one[0]), place * Vector3(0, -one[2], -one[0]), place * Vector3(-one[1], 0, -one[0])]))
	Solids.shell(kit, rings, steel(), 25.0)
	var feather := PackedVector2Array([Vector2(0.004, 0.215), Vector2(0.011, 0.24), Vector2(0.0175, 0.275), Vector2(0.0195, 0.31), Vector2(0.018, 0.33), Vector2(0.004, 0.318)])
	for i in 3:
		Solids.cut(kit, place * Transform3D(Basis(Vector3.BACK, PI / 2 + i * TAU / 3)), feather, 0.0014, 0.0004, null, func(at: Vector3) -> Color:
			var bar := fposmod((place.affine_inverse() * at).z * 26.0, 1.0)
			return Color(0.68, 0.65, 0.58) if i > 0 else Color(0.6, 0.2, 0.12).lerp(Color(0.5, 0.15, 0.1), bar), 0.95)


static func _arrows(kit: MeshKit) -> void:
	for i in 3:
		arrow(kit, Transform3D(Basis(Vector3.UP, (i - 1) * 0.09) * Basis(Vector3.BACK, i * 0.5), Vector3((i - 1) * 0.034, 0.018 + 0.004 * i, 0)))
