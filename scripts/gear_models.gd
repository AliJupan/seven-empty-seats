class_name GearModels
## Radios, parts for the car and the fishing rod, made in code. All stand on y = 0.


## Says whether it knows this thing
static func draw(kit: MeshKit, id: String) -> bool:
	match id:
		"radio": _radio(kit, true)
		"old_radio": _radio(kit, false)
		"battery": _battery(kit)
		"wheel": _wheel(kit)
		"fuel": _fuel(kit)
		"ram": _ram(kit)
		"big_tank": _tank(kit)
		"chains": _chains(kit)
		"muffler": _muffler(kit)
		"rod": _rod(kit)
		_: return false
	return true


static func _black() -> Material:
	return Paints.plain(Color(0.045, 0.045, 0.05), 0.6)


static func _chrome() -> Material:
	return Paints.metal(Color(0.74, 0.75, 0.77), 0.2)


## A bolt with six sides, whose head points along the place's y
static func _bolt(kit: MeshKit, place: Transform3D, radius: float, paint: Material) -> void:
	Solids.turned(kit, place, PackedVector2Array([Vector2(0, radius * 1.45), Vector2(radius * 0.18, radius * 1.4), Vector2(radius * 0.2, radius), Vector2(radius * 0.75, radius), Vector2(radius * 0.9, radius * 0.8), Vector2(radius * 0.9, 0)]), paint, 6, 25.0)


static func _radio(kit: MeshKit, whole: bool) -> void:
	var case := Paints.rough(Color(0.17, 0.2, 0.145), 3.0, 0.25) if whole else Paints.rough(Color(0.16, 0.17, 0.13), 3.0, 0.5)
	Solids.block(kit, Vector3(0, 0.09, 0), Vector3(0.28, 0.18, 0.085), 0.009, case)
	Solids.block(kit, Vector3(0, 0.09, 0.0415), Vector3(0.262, 0.162, 0.006), 0.002, Paints.plain(Color(0.075, 0.078, 0.075), 0.5))
	for y: float in [0.013, 0.167]: # trim
		Solids.block(kit, Vector3(0, y, 0.044), Vector3(0.262, 0.003, 0.004), 0.001, _chrome())
	var front := Solids.on(Transform3D(Basis(), Vector3(-0.062, 0.088, 0.0447)))
	Solids.patch(kit, Solids.oval(Vector2.ZERO, 0.058, 0.058, 0.0, 32), Paints.plain(Color(0.02, 0.02, 0.02)), front)
	for i in 9: # bars before the speaker
		var y := (i - 4) * 0.0125
		var half := sqrt(0.058 * 0.058 - y * y)
		Solids.block(kit, Vector3(-0.062, 0.088 + y, 0.0465), Vector3(half * 2.0, 0.0055, 0.004), 0.0012, Paints.metal(Color(0.42, 0.43, 0.42), 0.4))
	var hoop := PackedVector3Array()
	for i in 33:
		hoop.append(Vector3(-0.062 + 0.0595 * cos(i * TAU / 32), 0.088 + 0.0595 * sin(i * TAU / 32), 0.0465))
	Solids.bar(kit, hoop, PackedVector2Array([Vector2.ONE * 0.0028]), _chrome(), Vector3.BACK, 2.0, 8)
	# The dial
	var glass := Color(0.84, 0.68, 0.36) if whole else Color(0.17, 0.16, 0.13)
	Solids.block(kit, Vector3(0.071, 0.128, 0.0455), Vector3(0.11, 0.05, 0.005), 0.0015, _chrome())
	var dial := Solids.on(Transform3D(Basis(), Vector3(0.071, 0.128, 0.0483)))
	Solids.patch(kit, Solids.rectangle(Vector2.ZERO, 0.102, 0.042), Paints.plain(glass, 0.15), dial)
	var ink := Paints.plain(Color(0.09, 0.06, 0.03), 0.3)
	var above := Solids.on(Transform3D(Basis(), Vector3(0.071, 0.128, 0.0486)))
	for i in 21:
		var long := 0.009 if i % 5 == 0 else 0.005
		Solids.patch(kit, Solids.rectangle(Vector2(-0.044 + i * 0.0044, -0.002 - long / 2), 0.0007, long), ink, above)
	if whole:
		Solids.words(kit, "88  92  96  100", 0.0062, ink, Solids.on(Transform3D(Basis(), Vector3(0.071, 0.1355, 0.0486))))
		Solids.block(kit, Vector3(0.082, 0.128, 0.0491), Vector3(0.0016, 0.039, 0.001), 0.0003, Paints.plain(Color(0.7, 0.05, 0.03), 0.4))
	else: # cracked
		for i in 6:
			var angle := i * 1.07 + 0.3
			Solids.patch(kit, PackedVector2Array([Vector2(0.018, 0.004), Vector2(0.018, 0.004) + Vector2(cos(angle), sin(angle)) * 0.014 + Vector2(-sin(angle), cos(angle)) * 0.0012, Vector2(0.018 + cos(angle + 0.15) * 0.022, 0.004 + sin(angle + 0.15) * 0.0165)]), Paints.plain(Color(0.62, 0.62, 0.58), 0.2), above)
	for i in 3:
		var at := Vector3(0.034 + i * 0.037, 0.068, 0.0445)
		var place := Transform3D(Basis(Vector3.RIGHT, PI / 2), at)
		if not whole and i == 1: # one knob is gone
			Solids.turned(kit, place, PackedVector2Array([Vector2(0, 0.0032), Vector2(0.01, 0.0032), Vector2(0.011, 0.0)]), _chrome(), 8)
			continue
		Solids.turned(kit, place, PackedVector2Array([Vector2(0, 0.0155), Vector2(0.002, 0.0155), Vector2(0.0022, 0.0)]), _chrome(), 24)
		Solids.form(kit, func(u: float, v: float) -> Vector3:
			var row: Vector2 = [Vector2(0.001, 0.0132), Vector2(0.0135, 0.0122), Vector2(0.0155, 0.0105), Vector2(0.0155, 0.0)][roundi(u * 3)]
			var rib := 0.0007 * (1 if roundi(v * 40) % 2 else -1) if u < 0.5 else 0.0
			return place * Vector3(sin(v * TAU) * (row.y + rib), row.x, cos(v * TAU) * (row.y + rib)), 3, 40, _black(), Callable(), 0.8, 25.0)
		Solids.block(kit, at + Vector3(0, 0.006, 0.016), Vector3(0.0016, 0.008, 0.0014), 0.0004, Paints.plain(Color(0.85, 0.82, 0.72)))
	Solids.words(kit, "PLANINA", 0.0085, _chrome(), Solids.on(Transform3D(Basis(), Vector3(0.071, 0.032, 0.0448))))
	# Handle of leather
	Solids.bar(kit, Solids.curve([Vector3(-0.105, 0.178, 0), Vector3(-0.1, 0.2, 0), Vector3(-0.07, 0.212, 0), Vector3(0.05, 0.212, 0), Vector3(0.08, 0.2, 0), Vector3(0.085, 0.178, 0)], 4), PackedVector2Array([Vector2(0.0085, 0.003)]), ToolModels.leather(), Vector3(0, 0, 1), 3.0, 10)
	for x: float in [-0.105, 0.085]:
		Solids.block(kit, Vector3(x, 0.182, 0), Vector3(0.012, 0.008, 0.022), 0.002, _chrome())
	# Antenna, one tube in the other
	var way := Vector3(0.09, 0.25, 0).normalized()
	var from := Vector3(0.118, 0.178, -0.022)
	_antenna(kit, from, way, 0.27 if whole else 0.085)
	if not whole:
		_antenna(kit, from + way * 0.085, Vector3(0.9, -0.35, 0.1).normalized(), 0.09)
		for i in 2: # wires hang out
			Solids.bar(kit, Solids.curve([Vector3(-0.139, 0.05 + i * 0.012, 0.01), Vector3(-0.155, 0.055 + i * 0.01, 0.02), Vector3(-0.163, 0.03, 0.03 + i * 0.012), Vector3(-0.156 - i * 0.012, 0.008, 0.045)], 5), PackedVector2Array([Vector2.ONE * 0.0017]), Paints.plain([Color(0.55, 0.06, 0.04), Color(0.7, 0.55, 0.1)][i], 0.5), Vector3(0.3, 0.2, 1).normalized(), 2.0, 6)


static func _antenna(kit: MeshKit, from: Vector3, way: Vector3, long: float) -> void:
	var place := Transform3D(Basis(Quaternion(Vector3.UP, way)), from)
	var line := PackedVector2Array([Vector2(0, 0.0045)])
	for i in 4:
		line.append(Vector2(long * (i + 1) / 4.0, 0.0042 - i * 0.0008))
		line.append(Vector2(long * (i + 1) / 4.0 + 0.0004, 0.0034 - i * 0.0008))
	Solids.turned(kit, place, line, _chrome(), 10)
	Solids.turned(kit, place.translated_local(Vector3(0, long, 0)), PackedVector2Array([Vector2(-0.001, 0.0012), Vector2(0.001, 0.004), Vector2(0.006, 0.004), Vector2(0.008, 0.0)]), _chrome(), 10)


static func _battery(kit: MeshKit) -> void:
	Solids.block(kit, Vector3(0, 0.071, 0), Vector3(0.24, 0.142, 0.16), 0.006, _black())
	for i in 9: # ribs that stiffen the case
		for z: float in [-0.081, 0.081]:
			if z < 0 or absf(i - 4) > 3.4:
				Solids.block(kit, Vector3(-0.108 + i * 0.027, 0.066, z), Vector3(0.007, 0.118, 0.005), 0.0015, _black())
	for i in 5:
		for x: float in [-0.121, 0.121]:
			Solids.block(kit, Vector3(x, 0.066, -0.06 + i * 0.03), Vector3(0.005, 0.118, 0.007), 0.0015, _black())
	var lid := Paints.plain(Color(0.12, 0.125, 0.135), 0.45)
	Solids.block(kit, Vector3(0, 0.15, 0), Vector3(0.25, 0.018, 0.17), 0.005, lid)
	Solids.block(kit, Vector3(0, 0.163, -0.025), Vector3(0.236, 0.013, 0.1), 0.004, lid)
	for i in 6: # where water goes in
		var place := Transform3D(Basis(), Vector3(-0.09 + i * 0.036, 0.169, -0.035))
		Solids.turned(kit, place, PackedVector2Array([Vector2(0, 0.0125), Vector2(0.004, 0.012), Vector2(0.005, 0.0105), Vector2(0.005, 0.0)]), Paints.plain(Color(0.5, 0.4, 0.04), 0.5), 16)
		Solids.block(kit, place.origin + Vector3(0, 0.0055, 0), Vector3(0.014, 0.0014, 0.0022), 0.0004, _black(), Basis(Vector3.UP, i * 0.7))
	for one: Array in [[-0.09, Color(0.6, 0.04, 0.03), "+"], [0.09, Color(0.03, 0.1, 0.3), "-"]]:
		var at := Vector3(one[0], 0.158, 0.052)
		Solids.turned(kit, Transform3D(Basis(), at), PackedVector2Array([Vector2(0, 0.0205), Vector2(0.004, 0.02), Vector2(0.0045, 0.013)]), Paints.plain(one[1], 0.45), 20)
		Solids.turned(kit, Transform3D(Basis(), at), PackedVector2Array([Vector2(0.002, 0.0115), Vector2(0.021, 0.0098), Vector2(0.0225, 0.0085), Vector2(0.0225, 0.0)]), Paints.metal(Color(0.5, 0.5, 0.52), 0.5, 9.0), 18)
		Solids.words(kit, one[2], 0.024, Paints.plain(Color(0.85, 0.85, 0.82)), Solids.on(Transform3D(Basis(Vector3.RIGHT, -PI / 2), at + Vector3(-0.034 * signf(one[0]), 0.0013, 0.002))))
	var strap := Solids.curve([Vector3(-0.112, 0.16, 0.01), Vector3(-0.1, 0.183, 0.012), Vector3(-0.05, 0.193, 0.016), Vector3(0.05, 0.193, 0.016), Vector3(0.1, 0.183, 0.012), Vector3(0.112, 0.16, 0.01)], 4)
	Solids.bar(kit, strap, PackedVector2Array([Vector2(0.007, 0.0022)]), _black(), Vector3(0, 0, 1), 4.0, 8)
	var front := Transform3D(Basis(), Vector3(0, 0.072, 0.0802))
	Solids.patch(kit, Solids.rectangle(Vector2.ZERO, 0.19, 0.088), Paints.plain(Color(0.68, 0.5, 0.04), 0.5), Solids.on(front))
	Solids.patch(kit, Solids.rectangle(Vector2(0, -0.031), 0.19, 0.026), Paints.plain(Color(0.45, 0.05, 0.035), 0.5), Solids.on(front.translated(Vector3(0, 0, 0.0002))))
	Solids.words(kit, "12 V", 0.034, _black(), Solids.on(front.translated(Vector3(-0.035, 0.012, 0.0004))))
	Solids.patch(kit, PackedVector2Array([Vector2(0.062, 0.038), Vector2(0.044, 0.01), Vector2(0.056, 0.01), Vector2(0.048, -0.013), Vector2(0.074, 0.018), Vector2(0.061, 0.018), Vector2(0.074, 0.038)]), _black(), Solids.on(front.translated(Vector3(0, 0, 0.0004))))
	Solids.words(kit, "60 Ah   540 A", 0.012, Paints.plain(Color(0.88, 0.84, 0.72), 0.5), Solids.on(front.translated(Vector3(0, -0.031, 0.0006))))


static func _wheel(kit: MeshKit) -> void:
	var rubber := Paints.rough(Color(0.05, 0.05, 0.052), 2.0, 0.3)
	# From the rim over the side and the tread to the other rim. Blocks of the tread stand out
	var rows := [[0.034, 0.19, 0], [0.016, 0.205, 0], [0.004, 0.235, 0], [0.0, 0.265, 0], [0.004, 0.295, 0], [0.012, 0.315, 1], [0.028, 0.331, 2], [0.05, 0.3375, 2], [0.066, 0.339, 2], [0.07, 0.339, 3], [0.1, 0.34, 3], [0.13, 0.339, 3], [0.134, 0.339, 4], [0.15, 0.3375, 4], [0.172, 0.331, 4], [0.188, 0.315, 1], [0.196, 0.295, 0], [0.2, 0.265, 0], [0.196, 0.235, 0], [0.184, 0.205, 0], [0.166, 0.19, 0], [0.034, 0.19, 0]]
	var many := 144
	Solids.form(kit, func(u: float, v: float) -> Vector3:
		var row: Array = rows[roundi(u * (rows.size() - 1))]
		var k := roundi(v * many)
		var gap: bool = (k + [0, 0, 0, 2, 0][row[2]]) % 4 == 0 if row[2] > 0 else false
		var far: float = row[1] - (0.011 if gap else 0.0)
		return Vector3(cos(v * TAU) * far, row[0], sin(v * TAU) * far), rows.size() - 1, many, rubber, Callable(), 0.8, 32.0)
	for r: float in [0.222, 0.283]: # rings and letters on its side
		var ring := PackedVector3Array()
		for i in 49:
			ring.append(Vector3(cos(i * TAU / 48) * r, 0.1985 if r > 0.25 else 0.1915, sin(i * TAU / 48) * r))
		Solids.bar(kit, ring, PackedVector2Array([Vector2.ONE * 0.0022]), rubber, Vector3.UP, 2.0, 6)
	for one: Array in [["WINTER", 0.5], ["205 R16", 0.5 + PI]]:
		Solids.words(kit, one[0], 0.026, Paints.plain(Color(0.21, 0.21, 0.21), 0.8), func(at: Vector2) -> Transform3D:
			var angle: float = one[1] + at.x / 0.252
			var way := Vector3(sin(angle), 0, cos(angle))
			return Transform3D(Basis(Vector3(way.z, 0, -way.x), -way, Vector3.UP), way * (0.252 - at.y) + Vector3(0, 0.2006 - 0.12 * absf(at.y) * float(at.y > 0.0), 0)))
	# A rim of pressed steel, with holes in its dish
	var steel := Paints.metal(Color(0.5, 0.51, 0.53), 0.42)
	Solids.turned(kit, Transform3D(), PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.03, 0.175), Vector2(0.02, 0.19), Vector2(0.018, 0.202), Vector2(0.03, 0.2), Vector2(0.17, 0.2), Vector2(0.182, 0.202), Vector2(0.184, 0.199), Vector2(0.18, 0.189), Vector2(0.168, 0.18), Vector2(0.14, 0.174), Vector2(0.112, 0.165), Vector2(0.112, 0.15), Vector2(0.13, 0.13), Vector2(0.142, 0.105), Vector2(0.14, 0.085), Vector2(0.125, 0.07), Vector2(0.123, 0.034), Vector2(0.146, 0.033), Vector2(0.15, 0.029), Vector2(0.151, 0.0)]), steel, 48, 35.0)
	for i in 10:
		var angle := i * TAU / 10
		var way := Vector3(sin(angle), 0, cos(angle))
		Solids.lump(kit, way * 0.137 + Vector3(0, 0.1235, 0), Vector3(0.036, 0.004, 0.026), 0.0, 0, Paints.plain(Color(0.012, 0.012, 0.012)), 0, 7, Basis(Vector3(way.z, 0, -way.x), Vector3(way.x * 0.62, 0.78, way.z * 0.62), Vector3(way.x * 0.78, -0.62, way.z * 0.78)))
	for i in 5:
		var angle := i * TAU / 5
		_bolt(kit, Transform3D(Basis(Vector3.UP, angle), Vector3(sin(angle) * 0.0535, 0.124, cos(angle) * 0.0535)), 0.0105, _chrome())
	Solids.turned(kit, Transform3D(Basis(Vector3(0.3, 0, 1).normalized(), -0.4), Vector3(0.183, 0.165, 0.03)), PackedVector2Array([Vector2(0, 0.0045), Vector2(0.028, 0.004), Vector2(0.03, 0.0)]), _black(), 8) # valve


static func _fuel(kit: MeshKit) -> void:
	var red := Paints.rough(Color(0.5, 0.05, 0.035), 2.0, 0.15)
	# Two pressed halves with a seam between them
	var side := Solids.outline([Vector2(-0.142, 0.012), Vector2(-0.12, 0.002), Vector2(0.12, 0.002), Vector2(0.142, 0.012), Vector2(0.15, 0.03), Vector2(0.15, 0.24), Vector2(0.14, 0.275), Vector2(0.095, 0.318), Vector2(0.075, 0.325), Vector2(-0.125, 0.325), Vector2(-0.145, 0.315), Vector2(-0.15, 0.295), Vector2(-0.15, 0.03)], 3)
	var upright := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
	Solids.cut(kit, Transform3D(upright, Vector3.ZERO), side, 0.14, 0.017, red, Callable(), 0.8, 60.0)
	var seam := PackedVector2Array()
	for at in side:
		seam.append((at - Vector2(0, 0.165)) * 1.022 + Vector2(0, 0.166))
	Solids.cut(kit, Transform3D(upright, Vector3.ZERO), seam, 0.006, 0.0015, red, Callable(), 0.8, 50.0)
	for z: float in [-0.0705, 0.0705]: # pressed ribs in the shape of an X, in a frame
		for way: float in [-1.0, 1.0]:
			Solids.bar(kit, PackedVector3Array([Vector3(-0.1 * way, 0.055, z), Vector3(-0.088 * way, 0.07, z), Vector3(0, 0.163, z), Vector3(0.088 * way, 0.256, z), Vector3(0.1 * way, 0.271, z)]), PackedVector2Array([Vector2(0.004, 0.001), Vector2(0.0095, 0.005), Vector2(0.0105, 0.0055), Vector2(0.0095, 0.005), Vector2(0.004, 0.001)]), red, Vector3.BACK, 2.0, 12, 70.0)
	for z: float in [-0.036, 0.0, 0.036]: # three handles
		Solids.bar(kit, Solids.curve([Vector3(-0.115, 0.318, z), Vector3(-0.108, 0.352, z), Vector3(-0.088, 0.367, z), Vector3(0.012, 0.367, z), Vector3(0.032, 0.352, z), Vector3(0.04, 0.318, z)], 4), PackedVector2Array([Vector2(0.0075, 0.0075)]), red, Vector3.BACK, 2.0, 10)
	# Spout with a cap that is held by a lever
	var spout := Transform3D(Basis(Vector3.BACK, -0.75), Vector3(0.112, 0.298, 0))
	Solids.turned(kit, spout, PackedVector2Array([Vector2(-0.01, 0.03), Vector2(0.012, 0.027), Vector2(0.03, 0.026)]), red, 20)
	var iron := Paints.metal(Color(0.24, 0.24, 0.25), 0.45)
	Solids.turned(kit, spout, PackedVector2Array([Vector2(0.026, 0.029), Vector2(0.028, 0.031), Vector2(0.042, 0.031), Vector2(0.047, 0.027), Vector2(0.048, 0.0)]), iron, 20)
	for z: float in [-0.029, 0.029]:
		Solids.bar(kit, Solids.curve([spout * Vector3(0.004, 0.004, z * 1.08), spout * Vector3(0.0, 0.035, z * 1.12), spout * Vector3(-0.012, 0.054, z * 0.9), spout * Vector3(-0.046, 0.05, z * 0.35)], 4), PackedVector2Array([Vector2(0.0035, 0.0035)]), iron, Vector3.BACK, 2.0, 8)
	Solids.words(kit, "FUEL", 0.026, Paints.plain(Color(0.86, 0.8, 0.66), 0.6), Solids.on(Transform3D(Basis(), Vector3(-0.055, 0.292, 0.0703))))
	Solids.words(kit, "20 L", 0.018, Paints.plain(Color(0.86, 0.8, 0.66), 0.6), Solids.on(Transform3D(Basis(), Vector3(0, 0.035, 0.0703))))


static func _ram(kit: MeshKit) -> void:
	var tube := Paints.metal(Color(0.24, 0.24, 0.26), 0.45)
	var rust := Paints.metal(Color(0.36, 0.17, 0.08), 0.85, 7.0)
	for one: Array in [[0.055, 0.39, 0.024], [0.235, 0.36, 0.021]]: # bent back at both ends
		var x: float = one[1]
		Solids.bar(kit, Solids.curve([Vector3(-x, one[0], -0.13), Vector3(-x + 0.012, one[0], -0.05), Vector3(-x + 0.07, one[0], 0.0), Vector3(0, one[0], 0.022), Vector3(x - 0.07, one[0], 0.0), Vector3(x - 0.012, one[0], -0.05), Vector3(x, one[0], -0.13)], 5), PackedVector2Array([Vector2.ONE * one[2]]), tube, Vector3.UP, 2.0, 16)
	for x: float in [-0.24, -0.08, 0.08, 0.24]:
		var z := 0.022 - 0.022 * pow(absf(x) / 0.3, 2.0)
		Solids.bar(kit, PackedVector3Array([Vector3(x, 0.012, z), Vector3(x, 0.02, z), Vector3(x, 0.27, z), Vector3(x, 0.278, z)]), PackedVector2Array([Vector2.ONE * 0.012, Vector2.ONE * 0.018, Vector2.ONE * 0.018, Vector2.ONE * 0.012]), tube, Vector3.BACK, 2.0, 14)
		for y: float in [0.055, 0.235]:
			Solids.turned(kit, Transform3D(Basis(), Vector3(x, y, z)), PackedVector2Array([Vector2(-0.027, 0.0185), Vector2(-0.0235, 0.022), Vector2(0.0235, 0.022), Vector2(0.027, 0.0185)]), rust, 14) # welds
		# A wedge of thick plate
		var line := PackedVector2Array([Vector2(0.0, 0.085), Vector2(0.0, 0.205), Vector2(0.03, 0.2), Vector2(0.125, 0.15), Vector2(0.125, 0.14), Vector2(0.03, 0.09)])
		Solids.cut(kit, Transform3D(Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 1, 0)), Vector3(x, 0, z + 0.01)), line, 0.013, 0.003, ToolModels.steel(), Callable(), 0.8, 25.0)
	for side: float in [-1.0, 1.0]:
		Solids.block(kit, Vector3(side * 0.375, 0.145, -0.128), Vector3(0.075, 0.24, 0.012), 0.003, tube)
		for y: float in [0.1, 0.19]:
			_bolt(kit, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(side * 0.375, y, -0.122)), 0.0125, _chrome())


static func _tank(kit: MeshKit) -> void:
	var olive := Paints.rough(Color(0.25, 0.28, 0.22), 2.0, 0.3)
	var lying := Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, 0.158, 0))
	Solids.turned(kit, lying, PackedVector2Array([Vector2(-0.295, 0.0), Vector2(-0.292, 0.055), Vector2(-0.282, 0.1), Vector2(-0.265, 0.132), Vector2(-0.245, 0.147), Vector2(-0.238, 0.147), Vector2(-0.236, 0.1505), Vector2(-0.23, 0.1505), Vector2(-0.228, 0.147), Vector2(0.228, 0.147), Vector2(0.23, 0.1505), Vector2(0.236, 0.1505), Vector2(0.238, 0.147), Vector2(0.245, 0.147), Vector2(0.265, 0.132), Vector2(0.282, 0.1), Vector2(0.292, 0.055), Vector2(0.295, 0.0)]), olive, 40, 45.0)
	var steel := Paints.metal(Color(0.5, 0.5, 0.52), 0.45)
	for x: float in [-0.14, 0.14]:
		Solids.turned(kit, Transform3D(lying.basis, Vector3(x, 0.158, 0)), PackedVector2Array([Vector2(-0.017, 0.145), Vector2(-0.017, 0.15), Vector2(0.017, 0.15), Vector2(0.017, 0.145)]), steel, 40)
		Solids.block(kit, Vector3(x, 0.012, 0), Vector3(0.05, 0.024, 0.2), 0.004, Paints.metal(Color(0.2, 0.2, 0.21), 0.5)) # feet
		for side: float in [-1.0, 1.0]:
			Solids.block(kit, Vector3(x, 0.05, side * 0.085), Vector3(0.05, 0.075, 0.016), 0.004, Paints.metal(Color(0.2, 0.2, 0.21), 0.5), Basis(Vector3.RIGHT, side * -0.45))
		Solids.block(kit, Vector3(x, 0.297, 0.052), Vector3(0.026, 0.012, 0.03), 0.003, steel, Basis(Vector3.RIGHT, 0.35))
		_bolt(kit, Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(x, 0.303, 0.054)), 0.0075, steel)
	Solids.turned(kit, Transform3D(Basis(), Vector3(0.03, 0.296, 0)), PackedVector2Array([Vector2(0, 0.043), Vector2(0.012, 0.038), Vector2(0.024, 0.036)]), olive, 24)
	Solids.form(kit, func(u: float, v: float) -> Vector3:
		var row: Vector2 = [Vector2(0.018, 0.0), Vector2(0.018, 0.041), Vector2(0.036, 0.041), Vector2(0.041, 0.037), Vector2(0.041, 0.0)][roundi(u * 4)]
		var rib := 0.0025 if roundi(v * 48) % 4 < 2 and u in [0.25, 0.5] else 0.0
		return Vector3(0.03 + cos(v * TAU) * (row.y + rib), 0.296 + row.x, sin(v * TAU) * (row.y + rib)), 4, 48, _black(), Callable(), 0.8, 30.0)
	# Hose at one side
	Solids.turned(kit, Transform3D(Basis(), Vector3(-0.055, 0.3, 0)), PackedVector2Array([Vector2(0, 0.012), Vector2(0.018, 0.0115), Vector2(0.02, 0.008)]), Paints.metal(Color(0.7, 0.52, 0.25), 0.35), 6, 25.0)
	Solids.bar(kit, Solids.curve([Vector3(-0.055, 0.315, 0), Vector3(-0.065, 0.345, 0.01), Vector3(-0.1, 0.345, 0.05), Vector3(-0.105, 0.3, 0.105), Vector3(-0.1, 0.24, 0.142)], 5), PackedVector2Array([Vector2.ONE * 0.0075]), _black(), Vector3(1, 0, 0.4).normalized(), 2.0, 10)
	var bend := func(at: Vector2) -> Transform3D:
		var angle := 1.0 - at.y / 0.1475
		var way := Vector3(0, cos(angle), sin(angle))
		return Transform3D(Basis(Vector3.RIGHT, way.cross(Vector3.RIGHT), way), Vector3(at.x, 0.158, 0) + way * 0.1475)
	Solids.words(kit, "40 L", 0.036, Paints.plain(Color(0.8, 0.78, 0.68), 0.7), bend)


## A link along x: straight sides and round ends
static func _link(kit: MeshKit, place: Transform3D, long: float, wide: float, thick: float, paint: Material) -> void:
	var path := PackedVector3Array()
	for i in 11:
		var angle := (i + 0.5) * TAU / 10
		path.append(place * Vector3(cos(angle) * wide + signf(cos(angle)) * (long - wide), 0, sin(angle) * wide))
	Solids.bar(kit, path, PackedVector2Array([Vector2.ONE * thick]), paint, place.basis.y, 2.0, 6, 80.0)


static func _chains(kit: MeshKit) -> void:
	var steel := Paints.metal(Color(0.56, 0.57, 0.6), 0.35, 9.0)
	# Two long chains with short ones between them, as a ladder that lies in a ring
	var many := 34
	for row in 2:
		for i in many:
			var angle := i * TAU / many
			var far := (0.205 if row == 0 else 0.115) + 0.006 * sin(i * 2.3 + row)
			var way := Vector3(cos(angle), 0, sin(angle))
			var count := many if row == 0 else 20
			if i >= count:
				break
			angle = i * TAU / count
			way = Vector3(cos(angle), 0, sin(angle))
			var turn := Basis(way.cross(Vector3.UP), way, Vector3.UP) if i % 2 else Basis(way.cross(Vector3.UP), Vector3.UP, -way)
			_link(kit, Transform3D(turn * Basis(Vector3.RIGHT, 0.45), way * far + Vector3(0, 0.014 + 0.004 * sin(i * 1.7), 0)), PI * far / count * 1.28, 0.0125, 0.0042, steel)
	for i in 8:
		var angle := i * TAU / 8 + 0.1
		var way := Vector3(cos(angle), 0, sin(angle))
		for k in 3:
			var turn := Basis(way, Vector3.UP, way.cross(Vector3.UP)) if k % 2 else Basis(way, way.cross(Vector3.UP), Vector3.DOWN)
			_link(kit, Transform3D(turn * Basis(Vector3.RIGHT, 0.4), way * (0.134 + k * 0.026) + Vector3(0, 0.024 + 0.006 * sin(k * 1.5), 0)), 0.0185, 0.0125, 0.0045, steel)
	# A red hook that tightens it
	var at := Vector3(0.0, 0.03, 0.205)
	Solids.bar(kit, Solids.curve([at + Vector3(-0.045, 0, 0), at + Vector3(0.02, 0.004, 0.006), at + Vector3(0.05, 0.006, 0.0), at + Vector3(0.056, 0.006, -0.018), at + Vector3(0.036, 0.006, -0.025)], 4), PackedVector2Array([Vector2(0.007, 0.005), Vector2(0.0065, 0.005)]), Paints.plain(Color(0.6, 0.07, 0.04), 0.4), Vector3.UP, 3.0, 10)


static func _muffler(kit: MeshKit) -> void:
	var iron := Paints.metal(Color(0.4, 0.36, 0.34), 0.5, 3.0)
	var rust := Paints.metal(Color(0.38, 0.2, 0.11), 0.8, 7.0)
	var lying := Transform3D(Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(0.72, 1, 1.12)), Vector3(0, 0.074, 0))
	Solids.turned(kit, lying, PackedVector2Array([Vector2(-0.196, 0.0), Vector2(-0.196, 0.08), Vector2(-0.199, 0.088), Vector2(-0.205, 0.092), Vector2(-0.205, 0.099), Vector2(-0.192, 0.099), Vector2(-0.188, 0.094), Vector2(-0.12, 0.094), Vector2(-0.112, 0.09), Vector2(-0.104, 0.094), Vector2(0.104, 0.094), Vector2(0.112, 0.09), Vector2(0.12, 0.094), Vector2(0.188, 0.094), Vector2(0.192, 0.099), Vector2(0.205, 0.099), Vector2(0.205, 0.092), Vector2(0.199, 0.088), Vector2(0.196, 0.08), Vector2(0.196, 0.0)]), iron, 40, 30.0)
	var pipes := [[Vector3(0.19, 0.074, 0.03), Vector3(0.25, 0.074, 0.03), Vector3(0.31, 0.086, 0.03), Vector3(0.35, 0.115, 0.03)], [Vector3(-0.19, 0.074, -0.03), Vector3(-0.25, 0.074, -0.03), Vector3(-0.31, 0.062, -0.022), Vector3(-0.36, 0.05, -0.01)]]
	for i in 2:
		var pipe := Solids.curve(pipes[i], 5)
		Solids.bar(kit, pipe, PackedVector2Array([Vector2.ONE * 0.0245]), rust if i == 0 else iron, Vector3.UP, 2.0, 18)
		var way := (pipe[-1] - pipe[-2]).normalized()
		var end := Transform3D(Basis(Quaternion(Vector3.UP, way)), pipe[-1])
		Solids.turned(kit, end, PackedVector2Array([Vector2(-0.03, 0.025), Vector2(-0.028, 0.0275), Vector2(0.004, 0.0275), Vector2(0.004, 0.0225), Vector2(-0.025, 0.021), Vector2(-0.025, 0.0)]), rust, 18)
		Solids.turned(kit, end, PackedVector2Array([Vector2(-0.003, 0.0), Vector2(0.0, 0.0222), Vector2(0.0008, 0.0222), Vector2(0.0008, 0.0)]), Paints.plain(Color(0.015, 0.014, 0.013)), 18) # dark inside
		var from: Vector3 = pipes[i][0]
		Solids.turned(kit, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(signf(from.x) * 0.2, from.y, from.z)), PackedVector2Array([Vector2(-0.006, 0.026), Vector2(-0.002, 0.031), Vector2(0.002, 0.031), Vector2(0.006, 0.026)]), rust, 18)
	for x: float in [-0.13, 0.13]: # what it hangs by
		Solids.bar(kit, Solids.curve([Vector3(x, 0.138, 0), Vector3(x, 0.165, 0), Vector3(x + 0.012, 0.178, 0), Vector3(x + 0.024, 0.166, 0)], 4), PackedVector2Array([Vector2.ONE * 0.0045]), ToolModels.dark_iron(), Vector3.BACK, 2.0, 8)


static func _rod(kit: MeshKit) -> void:
	var lying := Transform3D(Solids.AHEAD, Vector3(0, 0.03, 0))
	# Bamboo with its knots
	var line := PackedVector2Array()
	for i in 9:
		var y := -0.2 + i * 0.094
		var wide := lerpf(0.0078, 0.0032, i / 8.0)
		line.append_array([Vector2(y, wide), Vector2(y + 0.086, wide * 0.95), Vector2(y + 0.089, wide * 1.22), Vector2(y + 0.092, wide * 1.0)])
	Solids.turned(kit, lying, line, Paints.grain(Color(0.66, 0.5, 0.26), Vector3.BACK, 6.0), 10, 50.0)
	var cork := Paints.rough(Color(0.6, 0.42, 0.26), 12.0)
	Solids.turned(kit, lying, PackedVector2Array([Vector2(-0.47, 0.0), Vector2(-0.47, 0.011), Vector2(-0.462, 0.0155), Vector2(-0.44, 0.0165), Vector2(-0.39, 0.0135), Vector2(-0.3, 0.0135), Vector2(-0.24, 0.0155), Vector2(-0.215, 0.013), Vector2(-0.205, 0.0085)]), cork, 16, 50.0)
	Solids.turned(kit, lying, PackedVector2Array([Vector2(-0.478, 0.0), Vector2(-0.478, 0.0125), Vector2(-0.464, 0.0168), Vector2(-0.458, 0.0168), Vector2(-0.456, 0.0155)]), _black(), 16)
	for y: float in [0.02, 0.24, 0.42, 0.54]: # rings for the line, tied on
		var place := lying.translated_local(Vector3(0, y, 0))
		var hoop := PackedVector3Array()
		for i in 13:
			hoop.append(place * Vector3(0.0078 * cos(i * TAU / 12), 0, 0.0145 + 0.0078 * sin(i * TAU / 12)))
		Solids.bar(kit, hoop, PackedVector2Array([Vector2.ONE * 0.0011]), _chrome(), lying.basis.y, 2.0, 6)
		Solids.wound(kit, lying, y - 0.012, y + 0.012, lerpf(0.0075, 0.0036, (y + 0.2) / 0.75), 0.0009, 5, Paints.plain(Color(0.4, 0.05, 0.04), 0.5), 10)
	# The reel above the handle, with a crank
	var reel := Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(0, 0.069, 0.165))
	Solids.turned(kit, reel, PackedVector2Array([Vector2(-0.018, 0.0), Vector2(-0.018, 0.027), Vector2(-0.0165, 0.029), Vector2(-0.0145, 0.028), Vector2(-0.0145, 0.018), Vector2(0.0145, 0.018), Vector2(0.0145, 0.028), Vector2(0.0165, 0.029), Vector2(0.018, 0.027), Vector2(0.018, 0.0)]), Paints.metal(Color(0.3, 0.32, 0.34), 0.3), 28)
	Solids.wound(kit, reel, -0.014, 0.014, 0.0205, 0.001, 11, Paints.plain(Color(0.75, 0.74, 0.62), 0.4), 20)
	Solids.block(kit, Vector3(0, 0.043, 0.165), Vector3(0.011, 0.016, 0.055), 0.003, _chrome())
	Solids.block(kit, Vector3(0.0215, 0.069, 0.176), Vector3(0.0035, 0.0065, 0.036), 0.001, _chrome())
	Solids.turned(kit, Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(0.0225, 0.069, 0.19)), PackedVector2Array([Vector2(0, 0.0038), Vector2(0.004, 0.006), Vector2(0.015, 0.0065), Vector2(0.018, 0.0)]), _black(), 12)
	var string := Paints.plain(Color(0.8, 0.8, 0.74), 0.3)
	Solids.bar(kit, PackedVector3Array([Vector3(0, 0.0885, 0.158), Vector3(0, 0.0445, -0.02), Vector3(0, 0.0445, -0.24), Vector3(0, 0.0445, -0.42), Vector3(0, 0.0445, -0.54)]), PackedVector2Array([Vector2.ONE * 0.0007]), string, Vector3.UP, 2.0, 4)
	Solids.bar(kit, Solids.curve([Vector3(0, 0.0445, -0.54), Vector3(0.05, 0.03, -0.49), Vector3(0.095, 0.014, -0.4), Vector3(0.1, 0.01, -0.3)], 6), PackedVector2Array([Vector2.ONE * 0.0007]), string, Vector3.UP, 2.0, 4)
	# Float and hook
	var float_ := Transform3D(Basis(Vector3.RIGHT, PI / 2 + 0.05) * Basis.from_scale(Vector3.ONE * 1.2), Vector3(0.0985, 0.0135, -0.362))
	Solids.turned(kit, float_, PackedVector2Array([Vector2(-0.024, 0.0012), Vector2(-0.012, 0.0014), Vector2(-0.01, 0.004), Vector2(-0.004, 0.0088), Vector2(0.0005, 0.0098)]), Paints.plain(Color(0.68, 0.06, 0.03), 0.3), 14, 50.0)
	Solids.turned(kit, float_, PackedVector2Array([Vector2(0.0005, 0.0098), Vector2(0.006, 0.0085), Vector2(0.013, 0.004), Vector2(0.015, 0.0014), Vector2(0.024, 0.0012)]), Paints.plain(Color(0.86, 0.85, 0.8), 0.3), 14, 50.0)
	Solids.bar(kit, Solids.curve([Vector3(0.1, 0.01, -0.3), Vector3(0.1, 0.009, -0.276), Vector3(0.106, 0.009, -0.264), Vector3(0.115, 0.009, -0.27), Vector3(0.1145, 0.009, -0.282)], 4), PackedVector2Array([Vector2.ONE * 0.0014, Vector2.ONE * 0.0014, Vector2.ONE * 0.0012]), _chrome(), Vector3.UP, 2.0, 6)
