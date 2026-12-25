extends SceneTree
## Cuts clothes for the survivor out of their own body: the skin of each part,
## moved outwards, so that it bends with them. What they wear from the start is
## cut off as well, with a body in underwear beneath it, drawn inwards. The cloth is painted by
## tools/paint_clothes.py and packed by tools/bake_people.gd -- textures.
## godot --headless --path . -s res://tools/bake_clothes.gd

var body: Body
var corners: PackedVector3Array
var normals: PackedVector3Array
var uvs: PackedVector2Array
var bones: PackedInt32Array
var weights: PackedFloat32Array
var index: PackedInt32Array


func _initialize() -> void:
	body = Body.of("Delivery_Male_01_alive")
	var arrays := body.mesh.surface_get_arrays(body.paints.find("body"))
	corners = arrays[Mesh.ARRAY_VERTEX]
	normals = arrays[Mesh.ARRAY_NORMAL]
	uvs = arrays[Mesh.ARRAY_TEX_UV]
	bones = arrays[Mesh.ARRAY_BONES]
	weights = arrays[Mesh.ARRAY_WEIGHTS]
	index = arrays[Mesh.ARRAY_INDEX]
	_smooth()
	_save("jacket", _shell(["torso", "sleeve"], func(at: Vector3, uv: Vector2) -> float:
		return 0.024 + 0.007 * sin(uv.y * TAU / 0.062) - (0.012 if absf(at.x) > 0.13 and at.y < 0.99 else 0.0)))
	_save("trousers", _shell(["leg"], func(at: Vector3, _uv: Vector2) -> float: return lerpf(0.02, 0.012, smoothstep(0.75, 0.95, at.y)) + 0.012 * smoothstep(0.3, 0.12, at.y)))
	_save("gloves", _shell(["hand"], func(at: Vector3, _uv: Vector2) -> float: return 0.0065 + 0.012 * smoothstep(0.86, 0.9, at.y)))
	var vest := _shell(["torso"], func(at: Vector3, _uv: Vector2) -> float: return 0.043 if at.y > 1.03 else 0.034, func(at: Vector3) -> bool: return at.y > 0.98 and absf(at.x) < 0.205 and (at.y < 1.44 or absf(at.x) > 0.06))
	_pouches(vest)
	_save("vest", vest)
	var coat := _shell(["torso", "sleeve"], func(at: Vector3, _uv: Vector2) -> float: return 0.026 - (0.008 if absf(at.x) > 0.13 and at.y < 0.99 else 0.0))
	_skirt(coat)
	_save("coat", coat)
	var scarf := SurfaceTool.new()
	scarf.begin(Mesh.PRIMITIVE_TRIANGLES)
	_scarf(scarf)
	_save("scarf", scarf)
	_bare()
	quit()


## Corners that share a place also share a way outwards, or seams would open.
func _smooth() -> void:
	var sums := {}
	for i in corners.size():
		var key := Vector3i((corners[i] * 5000.0).round())
		sums[key] = sums.get(key, Vector3.ZERO) + normals[i]
	for i in corners.size():
		normals[i] = (sums[Vector3i((corners[i] * 5000.0).round())] as Vector3).normalized()


## Which part of the clothes on the picture of the body
static func _part(uv: Vector2) -> String:
	if uv.x > 0.32 and uv.x < 0.68:
		return "torso" if uv.y < 0.795 else "boot"
	if uv.y < 0.425 and not (uv.y > 0.405 and uv.x > 0.05 and uv.x < 0.2):
		return "leg"
	if uv.y < 0.842:
		return "sleeve"
	return "hand"


func _shell(parts: Array, out: Callable, only := Callable()) -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in index.size() / 3:
		var middle := (uvs[index[t * 3]] + uvs[index[t * 3 + 1]] + uvs[index[t * 3 + 2]]) / 3.0
		if _part(middle) not in parts:
			continue
		var place := (corners[index[t * 3]] + corners[index[t * 3 + 1]] + corners[index[t * 3 + 2]]) / 3.0
		if _part(middle) == "hand" and (place.y > 0.95 or absf(place.x) < 0.13) or _part(middle) == "leg" and place.y < 0.08 or _part(middle) == "sleeve" and place.y < 0.7:
			continue
		if only.is_valid() and not only.call(place):
			continue
		for k in 3:
			var i := index[t * 3 + k]
			_corner(tool, corners[i] + normals[i] * out.call(corners[i], uvs[i]), normals[i], uvs[i], bones.slice(i * 4, i * 4 + 4), weights.slice(i * 4, i * 4 + 4))
	return tool


func _corner(tool: SurfaceTool, at: Vector3, way: Vector3, uv: Vector2, of: PackedInt32Array, much: PackedFloat32Array) -> void:
	tool.set_normal(way)
	tool.set_uv(uv)
	tool.set_bones(of)
	tool.set_weights(much)
	tool.add_vertex(at)


## The lower edge of the hat on the picture of the head
const BRIM := [Vector2(0.0, 0.372), Vector2(0.17, 0.375), Vector2(0.215, 0.335), Vector2(0.285, 0.325), Vector2(0.335, 0.225), Vector2(0.4, 0.2), Vector2(0.5, 0.18), Vector2(0.6, 0.2), Vector2(0.665, 0.225), Vector2(0.715, 0.325), Vector2(0.785, 0.335), Vector2(0.83, 0.375), Vector2(1.0, 0.372)]


static func _is_hat(uv: Vector2) -> bool:
	for i in BRIM.size() - 1:
		if uv.x <= BRIM[i + 1].x:
			return uv.y < lerpf(BRIM[i].y, BRIM[i + 1].y, inverse_lerp(BRIM[i].x, BRIM[i + 1].x, uv.x))
	return false


func _load(paint: String) -> void:
	var arrays := body.mesh.surface_get_arrays(body.paints.find(paint))
	corners = arrays[Mesh.ARRAY_VERTEX]
	normals = arrays[Mesh.ARRAY_NORMAL]
	uvs = arrays[Mesh.ARRAY_TEX_UV]
	bones = arrays[Mesh.ARRAY_BONES]
	weights = arrays[Mesh.ARRAY_WEIGHTS]
	index = arrays[Mesh.ARRAY_INDEX]


## The triangles whose middle is right, just as they are
func _cut(right: Callable) -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in index.size() / 3:
		var a := index[t * 3]
		var b := index[t * 3 + 1]
		var c := index[t * 3 + 2]
		if not right.call((uvs[a] + uvs[b] + uvs[c]) / 3.0, (corners[a] + corners[b] + corners[c]) / 3.0):
			continue
		for i: int in [a, b, c]:
			_corner(tool, corners[i], normals[i], uvs[i], bones.slice(i * 4, i * 4 + 4), weights.slice(i * 4, i * 4 + 4))
	return tool


## Evens out folds: each corner moves to the middle of its neighbours. Corners
## with an open edge stay.
func _even(times: int, right: Callable) -> void:
	var number := {}
	var of := PackedInt32Array()
	for at in corners:
		var key := Vector3i((at * 5000.0).round())
		if not number.has(key):
			number[key] = number.size()
		of.append(number[key])
	var next: Array[Dictionary] = []
	for i in number.size():
		next.append({})
	var edges := {}
	for t in index.size() / 3:
		var a := index[t * 3]
		var b := index[t * 3 + 1]
		var c := index[t * 3 + 2]
		if not right.call((uvs[a] + uvs[b] + uvs[c]) / 3.0, (corners[a] + corners[b] + corners[c]) / 3.0):
			continue
		for pair: Array in [[of[a], of[b]], [of[b], of[c]], [of[c], of[a]]]:
			next[pair[0]][pair[1]] = true
			next[pair[1]][pair[0]] = true
			var edge := Vector2i(mini(pair[0], pair[1]), maxi(pair[0], pair[1]))
			edges[edge] = edges.get(edge, 0) + 1
	for edge: Vector2i in edges:
		if edges[edge] == 1:
			next[edge.x] = {}
			next[edge.y] = {}
	var spots := PackedVector3Array()
	spots.resize(number.size())
	for i in corners.size():
		spots[of[i]] = corners[i]
	for time in times:
		var moved := spots.duplicate()
		for i in spots.size():
			if next[i].size() < 3:
				continue
			var sum := Vector3.ZERO
			for k: int in next[i]:
				sum += spots[k]
			moved[i] = spots[i].lerp(sum / next[i].size(), 0.5)
		spots = moved
	for i in corners.size():
		corners[i] = spots[of[i]]


## New ways outwards after corners were moved
func _turn_out() -> void:
	normals.fill(Vector3.ZERO)
	for t in index.size() / 3:
		var a := index[t * 3]
		var b := index[t * 3 + 1]
		var c := index[t * 3 + 2]
		var way := (corners[c] - corners[a]).cross(corners[b] - corners[a])
		for i: int in [a, b, c]:
			normals[i] += way
	for i in normals.size():
		normals[i] = normals[i].normalized()
	_smooth()


## About as far from the bone it lies around as a limb is thick.
## line: [height, thickness] from top to bottom
func _limb(i: int, line: Array, from: Vector3, to: Vector3) -> void:
	var at := corners[i]
	var wide: float = line[-1][1]
	for k in line.size() - 1:
		if at.y > line[k + 1][0]:
			wide = lerpf(line[k + 1][1], line[k][1], clampf(inverse_lerp(line[k + 1][0], line[k][0], at.y), 0.0, 1.0))
			break
	var middle := from.lerp(to, inverse_lerp(from.y, to.y, at.y))
	var out := (at - middle) * Vector3(1, 0, 1)
	corners[i] = Vector3(middle.x, at.y, middle.z) + out.normalized() * lerpf(out.length(), wide * (1.0 + 0.1 * out.normalized().z), 0.85)


## Which part it is, also by its height: the soles lie beside the hands on the picture.
static func _where(uv: Vector2, at: Vector3) -> String:
	if _is_collar(uv) and at.y > 1.0:
		return "collar"
	return "boot" if at.y < 0.35 and _part(uv) != "leg" else _part(uv)


func _bare() -> void:
	_load("body")
	_save("hands", _cut(func(uv: Vector2, at: Vector3) -> bool: return _where(uv, at) == "hand"))
	_save("shirt", _cut(func(uv: Vector2, at: Vector3) -> bool: return _where(uv, at) in ["torso", "sleeve", "collar"]))
	_save("jeans", _cut(func(uv: Vector2, at: Vector3) -> bool: return _where(uv, at) == "leg"))
	_save("boots", _cut(func(uv: Vector2, at: Vector3) -> bool: return _where(uv, at) == "boot"))
	# The undershirt ends in the shorts.
	var top := func(uv: Vector2, at: Vector3) -> bool: return _where(uv, at) == "sleeve" or (_where(uv, at) == "torso" and at.y > 0.98)
	var legs := func(uv: Vector2, at: Vector3) -> bool: return _where(uv, at) == "leg"
	var feet := func(uv: Vector2, at: Vector3) -> bool: return _where(uv, at) == "boot"
	_smooth()
	_even(8, top)
	_even(14, legs)
	_even(3, feet)
	_turn_out()
	var at := body.joints
	for i in corners.size():
		var side := 0 if corners[i].x < 0 else 1
		match _where(uvs[i], corners[i]):
			"torso": corners[i] -= normals[i] * lerpf(0.032, 0.003, smoothstep(0.99, 1.14, corners[i].y))
			"sleeve":
				if corners[i].y < at[Body.ARM_L].y - 0.02:
					_limb(i, [[1.41, 0.088], [1.33, 0.078], [1.24, 0.068], [1.15, 0.055], [1.08, 0.057], [0.97, 0.045], [0.87, 0.033]], at[Body.ARM_L + side], at[Body.HAND_L + side])
			"leg":
				if corners[i].y < 0.8:
					var high := corners[i].y > at[Body.SHIN_L].y
					_limb(i, [[0.8, 0.1], [0.68, 0.092], [0.56, 0.075], [0.47, 0.066], [0.37, 0.068], [0.28, 0.056], [0.2, 0.043], [0.1, 0.036]], at[(Body.THIGH_L if high else Body.SHIN_L) + side], at[(Body.SHIN_L if high else Body.FOOT_L) + side])
				else:
					corners[i] -= normals[i] * Vector3(1, 0, 1) * 0.02 * smoothstep(0.9, 1.02, corners[i].y)
			"boot":
				if corners[i].y > 0.13:
					_limb(i, [[0.4, 0.07], [0.2, 0.049], [0.13, 0.053]], at[Body.SHIN_L + side], at[Body.FOOT_L + side])
				else:
					corners[i] -= normals[i] * Vector3(0.006, 0.0, 0.008)
	_turn_out()
	_save("under_top", _cut(top))
	_save("under_legs", _cut(legs))
	_save("under_feet", _cut(feet))
	_load("head")
	_save("head", _cut(func(uv: Vector2, _at: Vector3) -> bool: return not _is_hat(uv)))
	var hat := func(uv: Vector2, _at: Vector3) -> bool: return _is_hat(uv)
	_save("hat", _cut(hat))
	_smooth()
	_scalp(hat)
	_turn_out()
	_save("hair", _cut(hat))


## Under the hat: as far from the middle of the head as the skin is where the
## hat ends, and rounded over the top
func _scalp(hat: Callable) -> void:
	var middle := Vector3(0, 1.69, -0.005)
	var known := [[Vector3.UP, 0.119], [Vector3(0, 1, 1).normalized(), 0.117], [Vector3(0, 1, -1).normalized(), 0.121], [Vector3(1, 1, 0).normalized(), 0.103], [Vector3(-1, 1, 0).normalized(), 0.103], [Vector3(0, 0.1, 1).normalized(), 0.102]]
	var edges := {}
	var inside := {}
	for t in index.size() / 3:
		var a := index[t * 3]
		var b := index[t * 3 + 1]
		var c := index[t * 3 + 2]
		if not hat.call((uvs[a] + uvs[b] + uvs[c]) / 3.0, Vector3.ZERO):
			continue
		for pair: Array in [[a, b], [b, c], [c, a]]:
			inside[pair[0]] = true
			var ends := [Vector3i((corners[pair[0]] * 5000.0).round()), Vector3i((corners[pair[1]] * 5000.0).round())]
			ends.sort()
			edges[ends] = edges.get(ends, []) + [corners[pair[0]], corners[pair[1]]]
	var rim := {}
	for ends: Array in edges:
		if edges[ends].size() == 2:
			for at: Vector3 in edges[ends]:
				rim[Vector3i((at * 5000.0).round())] = true
				known.append([(at - middle).normalized(), (at - middle).length()])
	for i: int in inside:
		if rim.has(Vector3i((corners[i] * 5000.0).round())):
			continue
		var way := (corners[i] - middle).normalized()
		var sum := 0.0
		var all := 0.0
		for n in known.size():
			var much: float = (12.0 if n < 6 else 1.0) / pow(way.angle_to(known[n][0]) + 0.05, 4.0)
			sum += much * known[n][1]
			all += much
		corners[i] = middle + way * (sum / all + 0.002)


## What shows in the neck of the shirt
static func _is_collar(uv: Vector2) -> bool:
	return uv.x > 0.4 and uv.x < 0.6 and uv.y > 0.855 and uv.y < 0.95


## How far the body reaches that way at this height
func _reach(way: Vector3, y: float) -> float:
	var far := 0.05
	for i in corners.size():
		var at := corners[i]
		if absf(at.y - y) < 0.05 and _part(uvs[i]) in ["torso", "leg"]:
			far = maxf(far, at.dot(way))
	return far


## Rows of [place, way, uv, bones, weights], joined into a skin
func _skin(tool: SurfaceTool, rows: Array) -> void:
	for i in rows.size() - 1:
		for k in rows[i].size() - 1:
			for n: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var one: Array = rows[i + n.x][k + n.y]
				_corner(tool, one[0], one[1], one[2], one[3], one[4])


## The long part of the coat, open at the back
func _skirt(tool: SurfaceTool) -> void:
	var rows := []
	var from := {}
	for k in 37:
		var angle := PI / 2 + 0.03 + (TAU - 0.06) * k / 36.0 # begins behind
		var way := Vector3(cos(angle), 0, sin(angle))
		from[k] = [way, _reach(way, 0.92) + 0.03, _reach(way, 1.05) + 0.022]
	for i in 11:
		var share := i / 10.0
		var y := lerpf(1.07, 0.47, share)
		var row := []
		for k in 37:
			var way: Vector3 = from[k][0]
			var fold := 0.012 * sin(k * 1.9) * share
			var far: float = lerpf(from[k][2], from[k][1], smoothstep(0.0, 0.25, share)) + 0.06 * share + fold
			# An ellipse through what the body needs, not its hull
			var at := Vector3(way.x * far, y, way.z * far * lerpf(1.0, 1.12, share))
			var right := smoothstep(-0.13, 0.13, at.x)
			var legs := smoothstep(0.05, 0.6, share) * 0.95
			row.append([at, (way + Vector3.UP * 0.12).normalized(), Vector2(lerpf(0.01, 0.29, k / 36.0), lerpf(0.02, 0.4, share)),
				PackedInt32Array([Body.PELVIS, Body.THIGH_L, Body.THIGH_R, 0]), PackedFloat32Array([1.0 - legs, legs * (1.0 - right), legs * right, 0.0])])
		rows.append(row)
	_skin(tool, rows)


func _box(tool: SurfaceTool, middle: Vector3, size: Vector3, bone: int, uv: Rect2, turn := Basis()) -> void:
	for face in 6:
		var out := Vector3.ZERO
		out[face % 3] = 1.0 if face < 3 else -1.0
		var u := Vector3.ZERO
		u[(face + 1) % 3] = 1.0
		var v := out.cross(u)
		for n: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var at := (out + u * n.x + v * n.y) * size / 2
			var soft := (out * 1.6 + (u * n.x + v * n.y) * 0.5).normalized()
			_corner(tool, middle + turn * at, turn * soft, uv.position + uv.size * (n * 0.5 + Vector2(0.5, 0.5)), PackedInt32Array([bone, 0, 0, 0]), PackedFloat32Array([1, 0, 0, 0]))


func _pouches(tool: SurfaceTool) -> void:
	var cloth := Rect2(0.36, 0.55, 0.06, 0.08)
	var front := -_reach(Vector3.FORWARD, 1.12) - 0.05
	for i in 3:
		_box(tool, Vector3((i - 1) * 0.088, 1.12, front - 0.012 + absf(i - 1) * 0.016), Vector3(0.078, 0.135, 0.044), Body.SPINE, cloth, Basis(Vector3.UP, (1 - i) * 0.22))
		_box(tool, Vector3((i - 1) * 0.088, 1.172, front - 0.016 + absf(i - 1) * 0.016), Vector3(0.084, 0.045, 0.05), Body.SPINE, cloth, Basis(Vector3.UP, (1 - i) * 0.22))
	front = -_reach(Vector3.FORWARD, 1.33) - 0.045
	_box(tool, Vector3(0.09, 1.33, front + 0.018), Vector3(0.085, 0.11, 0.035), Body.CHEST, cloth, Basis(Vector3.UP, -0.2))


## Twice around the neck, with one end hanging down in front
func _scarf(tool: SurfaceTool) -> void:
	for turn in 2:
		var rows := []
		for i in 25:
			var angle := TAU * i / 24.0
			var out := Vector3(cos(angle), 0, sin(angle))
			var middle := Vector3(0, 1.5 + turn * 0.034, -0.012) + out * Vector3(0.09 - turn * 0.008, 0, 0.088 - turn * 0.006) + Vector3(0, 0.012 * sin(angle * 2.0 + turn) + 0.018 * out.z, 0)
			var row := []
			for k in 13:
				var around := TAU * k / 12.0
				var way := out * cos(around) + Vector3.UP * sin(around)
				var wide := 0.03 + 0.004 * sin(i * 1.7 + turn * 2.0)
				row.append([middle + way * wide, way, Vector2(i / 8.0, k / 12.0 * 0.3), PackedInt32Array([Body.CHEST, Body.NECK, 0, 0]), PackedFloat32Array([0.65, 0.35, 0, 0])])
			rows.append(row)
		_skin(tool, rows)
	var rows := []
	for i in 9: # the end
		var share := i / 8.0
		var y := lerpf(1.5, 1.2, share)
		var z := -maxf(_reach(Vector3.FORWARD, y), 0.06) - 0.05
		if i < 2:
			z = lerpf(-0.115, z, i / 2.0)
		var row := []
		for k in 11:
			var around := TAU * k / 10.0
			var way := Vector3(cos(around), 0, sin(around))
			row.append([Vector3(-0.05 + 0.02 * share, y, z) + way * Vector3(0.05, 0, 0.012), way, Vector2(k / 10.0 * 0.4, share * 1.1), PackedInt32Array([Body.CHEST, Body.SPINE, 0, 0]), PackedFloat32Array([1.0 - share * 0.4, share * 0.4, 0, 0])])
		rows.append(row)
	_skin(tool, rows)


func _save(name: String, tool: SurfaceTool) -> void:
	tool.index()
	tool.generate_tangents()
	var importer := ImporterMesh.new()
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays())
	importer.generate_lods(60.0, 25.0, [])
	var mesh := importer.get_mesh()
	print(name, " ", mesh.surface_get_array_index_len(0) / 3, " triangles, saved ", ResourceSaver.save(mesh, "res://assets/people/Wear_%s.res" % name, ResourceSaver.FLAG_COMPRESS))
