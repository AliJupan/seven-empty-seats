extends SceneTree
## Cuts clothes for the survivor out of their own body: the skin of each part,
## moved outwards, so that it bends with them. The cloth is painted by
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
