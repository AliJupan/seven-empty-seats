class_name Solids
## Closed shapes with smooth sides and sharp edges, for things one sees up
## close: bars along a path, turned things, cut plates, lumps and lettering.
## They are plain lists of corners, as MeshKit wants them.

const AHEAD := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)) # what stands upright points along -z

static var _noise: FastNoiseLite


## Between -1 and 1, and never jumps
static func noise(at: Vector3, close := 1.0, seed_number := 0) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.frequency = 1.0
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_noise.fractal_octaves = 2
		_noise.fractal_gain = 0.35
	return clampf(_noise.get_noise_3dv(at * close + Vector3(seed_number * 17.3, 0, 0)) * 1.8, -1.0, 1.0)


## A skin around rings of points, closed at both ends, or leading back to
## where it began when the last ring is the first one again. Edges sharper than
## crease stay sharp. A tint, from a point to a color, takes the place of the
## paint. caps: triangles that close the ends, or none for simple ones
static func shell(kit: MeshKit, rings: Array[PackedVector3Array], paint: Material, crease := 40.0, tint := Callable(), rough := 0.8, caps := PackedInt32Array()) -> void:
	var many := rings[0].size()
	var points := PackedVector3Array()
	var ids: Array[PackedInt32Array] = []
	for ring in rings:
		var line := PackedInt32Array()
		var to_point := ring[0].is_equal_approx(ring[many / 2]) and ring[0].is_equal_approx(ring[many / 4])
		for k in many:
			line.append(points.size())
			if not to_point or k == many - 1:
				points.append(ring[k])
		ids.append(line)
	var order := PackedInt32Array()
	for i in rings.size() - 1:
		for k in many:
			var n := (k + 1) % many
			order.append_array([ids[i][k], ids[i][n], ids[i + 1][n], ids[i][k], ids[i + 1][n], ids[i + 1][k]])
	for last: bool in ([] if rings[0] == rings[-1] else [false, true]): # a ring such as a tire has no ends
		var line := ids[-1 if last else 0]
		if line[0] == line[1]:
			continue
		if caps.is_empty():
			var middle := Vector3.ZERO
			for id in line:
				middle += points[id] / many
			points.append(middle)
			for k in many:
				var n := (k + 1) % many
				order.append_array([line[k], line[n], points.size() - 1] if last else [line[n], line[k], points.size() - 1])
		else:
			for t in range(0, caps.size(), 3):
				order.append_array([line[caps[t]], line[caps[t + 1]], line[caps[t + 2]]] if last else [line[caps[t]], line[caps[t + 2]], line[caps[t + 1]]])
	_smooth(kit, points, order, paint, crease, tint, rough)


static func _smooth(kit: MeshKit, points: PackedVector3Array, order: PackedInt32Array, paint: Material, crease: float, tint: Callable, rough: float) -> void:
	var inside := 0.0 # negative when all triangles are turned as the engine wants them
	for t in range(0, order.size(), 3):
		inside += points[order[t]].dot(points[order[t + 1]].cross(points[order[t + 2]]))
	var ways := PackedVector3Array()
	var around: Array[PackedInt32Array] = []
	around.resize(points.size())
	var kept := PackedInt32Array()
	for t in range(0, order.size(), 3):
		var a := order[t]
		var b := order[t + (2 if inside > 0.0 else 1)]
		var c := order[t + (1 if inside > 0.0 else 2)]
		var way := (points[c] - points[a]).cross(points[b] - points[a])
		if way.length_squared() < 1e-20:
			continue
		for id: int in [a, b, c]:
			kept.append(id)
			around[id].append(ways.size())
		ways.append(way)
	var flat := PackedVector3Array()
	for way in ways:
		flat.append(way.normalized())
	var limit := cos(deg_to_rad(crease))
	var out := [PackedVector3Array(), PackedVector3Array()]
	var colors := PackedColorArray()
	var known := {}
	for n in kept.size():
		var id := kept[n]
		var own := flat[n / 3]
		var sum := Vector3.ZERO
		for face in around[id]:
			if flat[face].dot(own) > limit:
				sum += ways[face]
		out[0].append(points[id])
		out[1].append(sum.normalized())
		if tint.is_valid():
			if not known.has(id):
				known[id] = tint.call(points[id])
			colors.append(known[id])
	if tint.is_valid():
		kit.tinted(out[0], out[1], colors, rough)
	else:
		kit._append(out, Transform3D(), paint)


## Points around the middle: round with power 2, almost a box with 8
static func _around(sides: int, power: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in sides:
		var angle := (k + 0.5) * TAU / sides
		var at := Vector2(cos(angle), sin(angle))
		out.append(at / pow(pow(absf(at.x), power) + pow(absf(at.y), power), 1.0 / power))
	return out


## A bar along a path. sizes: half as wide and half as high, at each point or
## for all of them. up: where its height points, never along the path
static func bar(kit: MeshKit, path: PackedVector3Array, sizes: PackedVector2Array, paint: Material, up := Vector3.UP, power := 2.0, sides := 12, crease := 40.0, tint := Callable(), rough := 0.8) -> void:
	var rings: Array[PackedVector3Array] = []
	var round_ := _around(sides, power)
	for i in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var side := along.cross(up).normalized()
		var top := side.cross(along)
		var size := sizes[mini(i, sizes.size() - 1)]
		var ring := PackedVector3Array()
		for one in round_:
			ring.append(path[i] + side * one.x * size.x + top * one.y * size.y)
		rings.append(ring)
	shell(kit, rings, paint, crease, tint, rough)


## A block with edges that are taken off, along z
static func block(kit: MeshKit, middle: Vector3, size: Vector3, edge: float, paint: Material, turn := Basis(), tint := Callable(), rough := 0.8) -> void:
	var half := size / 2
	var path := PackedVector3Array()
	var sizes := PackedVector2Array()
	for one: Vector2 in [Vector2(-half.z, edge), Vector2(edge - half.z, 0), Vector2(half.z - edge, 0), Vector2(half.z, edge)]:
		path.append(middle + turn * Vector3(0, 0, one.x))
		sizes.append(Vector2(half.x - one.y, half.y - one.y))
	var rings: Array[PackedVector3Array] = []
	for i in 4:
		var ring := PackedVector3Array()
		var wide := sizes[i]
		for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
			var cuts := [Vector2(0, edge), Vector2(edge, 0)]
			if corner.x * corner.y < 0:
				cuts.reverse()
			for cut: Vector2 in cuts:
				ring.append(path[i] + turn * Vector3(corner.x * (wide.x - cut.x), corner.y * (wide.y - cut.y), 0))
		rings.append(ring)
	shell(kit, rings, paint, 50.0, tint, rough)


## Made on a lathe that stands upright. outline: how high, and how wide there
static func turned(kit: MeshKit, place: Transform3D, outline: PackedVector2Array, paint: Material, sides := 24, crease := 35.0, tint := Callable(), rough := 0.8) -> void:
	var rings: Array[PackedVector3Array] = []
	for one in outline:
		var ring := PackedVector3Array()
		for k in sides:
			var angle := k * TAU / sides
			ring.append(place * Vector3(cos(angle) * one.y, one.x, sin(angle) * one.y))
		rings.append(ring)
	shell(kit, rings, paint, crease, tint, rough)


## Any closed form. at: from two shares between 0 and 1, along and around, to a point
static func form(kit: MeshKit, at: Callable, along: int, sides: int, paint: Material, tint := Callable(), rough := 0.8, crease := 60.0) -> void:
	var rings: Array[PackedVector3Array] = []
	for i in along + 1:
		var ring := PackedVector3Array()
		for k in sides:
			ring.append(at.call(float(i) / along, float(k) / sides))
		rings.append(ring)
	shell(kit, rings, paint, crease, tint, rough)


## A ball that is not quite round. flat: how many flat sides it has, as rocks do
static func lump(kit: MeshKit, middle: Vector3, size: Vector3, uneven: float, seed_number: int, paint: Material, flat := 0, detail := 12, turn := Basis(), tint := Callable(), rough := 0.8, more := Callable()) -> void:
	var cuts: Array[Vector4] = []
	for i in flat:
		var high := 1.0 - 2.0 * (i + 0.5) / flat
		var angle := i * 2.4 + seed_number * 1.7
		var way := Vector3(cos(angle) * sqrt(1 - high * high), high, sin(angle) * sqrt(1 - high * high))
		cuts.append(Vector4(way.x, way.y, way.z, 0.37 + 0.09 * sin(i * 5.1 + seed_number * 3.3)))
	form(kit, func(u: float, v: float) -> Vector3:
		var way := Vector3(sin(u * PI) * cos(v * TAU), -cos(u * PI), sin(u * PI) * sin(v * TAU))
		var far := 0.5
		if flat > 0:
			var sum := 0.0
			for cut in cuts:
				sum += pow(maxf(way.x * cut.x + way.y * cut.y + way.z * cut.z, 0.0) / cut.w, 14.0)
			far = pow(sum, -1.0 / 14.0)
		far *= 1.0 + uneven * noise(way, 1.3, seed_number)
		if more.is_valid():
			far += more.call(way)
		return middle + turn * (way * far * size), detail, detail * 2, paint, tint, rough, 180.0)


## Cut from a plate that lies flat (or as place turns it), with its edges
## taken off. The outline goes along x and z
static func cut(kit: MeshKit, place: Transform3D, outline: PackedVector2Array, thick: float, edge: float, paint: Material, tint := Callable(), rough := 0.8, crease := 40.0) -> void:
	var many := outline.size()
	var clockwise := Geometry2D.is_polygon_clockwise(outline)
	var smaller := PackedVector2Array()
	for i in many:
		var before := (outline[i] - outline[(i + many - 1) % many]).normalized().orthogonal()
		var after := (outline[(i + 1) % many] - outline[i]).normalized().orthogonal()
		var inwards := (before + after).normalized() * edge / maxf((before + after).length() / 2.0, 0.5)
		smaller.append(outline[i] + (inwards if clockwise else -inwards))
	if Geometry2D.triangulate_polygon(smaller).is_empty() or Geometry2D.is_polygon_clockwise(smaller) != clockwise:
		smaller = outline
	var caps := Geometry2D.triangulate_polygon(smaller)
	for t in range(0, caps.size(), 3):
		var turns := (smaller[caps[t + 1]] - smaller[caps[t]]).cross(smaller[caps[t + 2]] - smaller[caps[t]]) > 0.0
		if turns != ((_area(smaller)) > 0.0):
			var other := caps[t + 1]
			caps[t + 1] = caps[t + 2]
			caps[t + 2] = other
	var rings: Array[PackedVector3Array] = []
	for one: Array in [[-thick / 2, smaller], [edge - thick / 2, outline], [thick / 2 - edge, outline], [thick / 2, smaller]]:
		var ring := PackedVector3Array()
		for at: Vector2 in one[1]:
			ring.append(place * Vector3(at.x, one[0], at.y))
		rings.append(ring)
	shell(kit, rings, paint, crease, tint, rough, caps)


static func _area(outline: PackedVector2Array) -> float:
	var sum := 0.0
	for i in outline.size():
		sum += outline[i].cross(outline[(i + 1) % outline.size()])
	return sum


## A blade along -z with its edge down. rows: how far, the height of its back,
## where the grinding begins, the height of its edge, and how thick it is
static func blade(kit: MeshKit, rows: Array, paint: Material, ground: Material) -> void:
	var flat: Array[PackedVector3Array] = []
	var keen: Array[PackedVector3Array] = []
	for one: Array in rows:
		var z: float = -one[0]
		var half: float = one[4] / 2.0
		flat.append(PackedVector3Array([Vector3(half, one[1], z), Vector3(-half, one[1], z), Vector3(-half, one[2], z), Vector3(half, one[2], z)]))
		keen.append(PackedVector3Array([Vector3(half, one[2], z), Vector3(-half, one[2], z), Vector3(-0.0003, one[3], z), Vector3(0.0003, one[3], z)]))
	shell(kit, flat, paint, 25.0)
	shell(kit, keen, ground, 25.0)


## Points of a soft line through a few others
static func curve(through: Array, steps := 5) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in through.size() - 1:
		for k in steps:
			out.append((through[i] as Vector3).cubic_interpolate(through[i + 1], through[maxi(i - 1, 0)], through[mini(i + 2, through.size() - 1)], float(k) / steps))
	out.append(through[-1])
	return out


## The same for a flat outline that closes
static func outline(through: Array, steps := 4) -> PackedVector2Array:
	var out := PackedVector2Array()
	var many := through.size()
	for i in many:
		for k in steps:
			out.append((through[i] as Vector2).cubic_interpolate(through[(i + 1) % many], through[(i + many - 1) % many], through[(i + 2) % many], float(k) / steps))
	return out


## String, tape or cloth wound around a handle, from one height to another
static func wound(kit: MeshKit, place: Transform3D, from: float, to: float, radius: float, thick: float, turns: int, paint: Material, sides := 12) -> void:
	var line := PackedVector2Array([Vector2(from, radius * 0.9)])
	for i in turns:
		for one: Vector2 in [Vector2(0.08, 0.35), Vector2(0.5, 1.0), Vector2(0.92, 0.35)]:
			line.append(Vector2(lerpf(from, to, (i + one.x) / turns), radius + thick * one.y))
	line.append(Vector2(to, radius * 0.9))
	turned(kit, place, line, paint, sides, 100.0)


## Letters that lie on something. bend: from a point beside the middle of the
## text to a Transform3D whose z points out of the surface
static func words(kit: MeshKit, text: String, high: float, paint: Material, bend: Callable) -> void:
	var mesh := TextMesh.new()
	mesh.text = text
	mesh.font_size = 32
	mesh.pixel_size = high / 23.0 # so that capitals are as high as that
	mesh.depth = 0.0
	mesh.curve_step = 3.0
	var arrays := mesh.get_mesh_arrays()
	if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
		return
	var out := [PackedVector3Array(), PackedVector3Array()]
	var from: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for t in range(0, order.size(), 3):
		if arrays[Mesh.ARRAY_NORMAL][order[t]].z > 0.5:
			var three: Array[Vector2] = []
			for k in 3:
				three.append(Vector2(from[order[t + k]].x, from[order[t + k]].y))
			_bent(out, three, bend)
	kit._append(out, Transform3D(), paint)


## Cuts a triangle until it follows the surface it lies on
static func _bent(out: Array, three: Array[Vector2], bend: Callable, deep := 0) -> void:
	var at: Array[Transform3D] = []
	for one in three:
		at.append(bend.call(one))
	var worst := 0
	var most := 0.0
	for k in 3:
		var middle: Transform3D = bend.call((three[k] + three[(k + 1) % 3]) / 2)
		var off := middle.origin.distance_to((at[k].origin + at[(k + 1) % 3].origin) / 2)
		if off > most:
			most = off
			worst = k
	if most > 0.00012 and deep < 8:
		var a := three[worst]
		var b := three[(worst + 1) % 3]
		var c := three[(worst + 2) % 3]
		_bent(out, [a, (a + b) / 2, c] as Array[Vector2], bend, deep + 1)
		_bent(out, [(a + b) / 2, b, c] as Array[Vector2], bend, deep + 1)
		return
	for k in 3:
		out[0].append(at[k].origin)
		out[1].append(at[k].basis.z)


## A flat picture on something, such as a cross on a bandage
static func patch(kit: MeshKit, line: PackedVector2Array, paint: Material, bend: Callable) -> void:
	var out := [PackedVector3Array(), PackedVector3Array()]
	var order := Geometry2D.triangulate_polygon(line)
	for t in range(0, order.size(), 3):
		var three: Array[Vector2] = [line[order[t]], line[order[t + 1]], line[order[t + 2]]]
		if (three[1] - three[0]).cross(three[2] - three[0]) > 0.0:
			three.reverse()
		_bent(out, three, bend)
	kit._append(out, Transform3D(), paint)


## For words and patches around something that stands upright
static func around(middle: Vector3, radius: float, turn: float) -> Callable:
	return func(at: Vector2) -> Transform3D:
		var angle := turn + at.x / radius
		var way := Vector3(sin(angle), 0, cos(angle))
		return Transform3D(Basis(Vector3(way.z, 0, -way.x), Vector3.UP, way), middle + way * radius + Vector3(0, at.y, 0))


## For words and patches on something flat
static func on(place: Transform3D) -> Callable:
	return func(at: Vector2) -> Transform3D:
		return Transform3D(place.basis, place * Vector3(at.x, at.y, 0))


static func oval(middle: Vector2, wide: float, high: float, turn := 0.0, many := 14) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in many:
		out.append(middle + (Vector2(cos(i * TAU / many) * wide, sin(i * TAU / many) * high)).rotated(turn))
	return out


static func rectangle(middle: Vector2, wide: float, high: float) -> PackedVector2Array:
	return PackedVector2Array([middle + Vector2(-wide, -high) / 2, middle + Vector2(wide, -high) / 2, middle + Vector2(wide, high) / 2, middle + Vector2(-wide, high) / 2])
