class_name MeshKit
extends RefCounted
## Collects simple shapes and joins all of one material into one mesh, so
## that a whole house costs only a few draw calls. All plain colors together
## count as one material. It works on plain lists of
## corners: asking the engine for the parts of a finished mesh means waiting
## for the graphics card.

static var _box: Array = [] # corners and normals of a box with sides of 1

var _colored := [PackedVector3Array(), PackedVector3Array(), PackedColorArray()]
var _parts := {} # material -> [corners, normals]
var _known := {} # mesh -> corners and normals


func add(mesh: PrimitiveMesh, place: Transform3D, material: Material) -> void:
	if not _known.has(mesh):
		_known[mesh] = _corners_of(mesh)
	_append(_known[mesh], place, material)


func box(middle: Vector3, size: Vector3, material: Material, turn := Basis()) -> void:
	if _box.is_empty():
		_box = _corners_of(BoxMesh.new())
	_append(_box, Transform3D(turn * Basis.from_scale(size), middle), material)


## Corners that bring their own colors
func colored(corners: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, place: Transform3D) -> void:
	_colored[0].append_array(place * corners)
	_colored[1].append_array(Transform3D(place.basis.inverse().transposed().orthonormalized() if place.basis.get_scale().is_equal_approx(Vector3.ONE * place.basis.get_scale().x) else place.basis.inverse().transposed(), Vector3.ZERO) * normals)
	_colored[2].append_array(colors)


## A smooth skin over rows of points, each as long as the others
func skin(rows: Array[PackedVector3Array], material: Material, turned := false) -> void:
	var ways: Array[PackedVector3Array] = []
	var flip := -1.0 if turned else 1.0
	for i in rows.size():
		var line := PackedVector3Array()
		for k in rows[i].size():
			var along := rows[mini(i + 1, rows.size() - 1)][k] - rows[maxi(i - 1, 0)][k]
			var across := rows[i][mini(k + 1, rows[i].size() - 1)] - rows[i][maxi(k - 1, 0)]
			line.append(across.cross(along).normalized() * flip)
		ways.append(line)
	var out := [PackedVector3Array(), PackedVector3Array()]
	for i in rows.size() - 1:
		for k in rows[i].size() - 1:
			var four := [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i + 1, k + 1), Vector2i(i, k + 1)]
			for n: int in ([0, 2, 1, 0, 3, 2] if turned else [0, 1, 2, 0, 2, 3]):
				out[0].append(rows[four[n].x][four[n].y])
				out[1].append(ways[four[n].x][four[n].y])
	_append(out, Transform3D(), material)


static var _rounds := {} # shape -> corners and normals


## A box with round edges
func round_box(middle: Vector3, size: Vector3, round_: float, material: Material, turn := Basis()) -> void:
	var key := "%s %s" % [size, round_]
	if not _rounds.has(key):
		var out := [PackedVector3Array(), PackedVector3Array()]
		var half := size / 2
		var r := minf(round_, minf(half.x, minf(half.y, half.z)) * 0.99)
		for face in 6:
			var out_way := Vector3.ZERO
			out_way[face % 3] = 1.0 if face < 3 else -1.0
			var u := Vector3.ZERO
			u[(face + 1) % 3] = 1.0
			var v := out_way.cross(u)
			var hu := absf(half.dot(u.abs()))
			var hv := absf(half.dot(v.abs()))
			var us := [-hu, -hu + r * 0.5, -hu + r, hu - r, hu - r * 0.5, hu]
			var vs := [-hv, -hv + r * 0.5, -hv + r, hv - r, hv - r * 0.5, hv]
			for i in 5:
				for k in 5:
					for n: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]:
						var spot: Vector3 = out_way * absf(half.dot(out_way.abs())) + u * us[i + n.x] + v * vs[k + n.y]
						var core := spot.clamp(-half + Vector3.ONE * r, half - Vector3.ONE * r)
						var way := (spot - core).normalized()
						out[0].append(core + way * r)
						out[1].append(way)
		_rounds[key] = out
	_append(_rounds[key], Transform3D(turn, middle), material)


func _append(corners: Array, place: Transform3D, material: Material) -> void:
	if not _parts.has(material):
		_parts[material] = [PackedVector3Array(), PackedVector3Array()]
	_parts[material][0].append_array(place * corners[0])
	_parts[material][1].append_array(Transform3D(place.basis.inverse().transposed(), Vector3.ZERO) * corners[1])


## Three corners for each triangle, without sharing any
static func _corners_of(mesh: PrimitiveMesh) -> Array:
	var arrays := mesh.get_mesh_arrays()
	var from: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var out := [PackedVector3Array(), PackedVector3Array()]
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		out[0].append(from[i])
		out[1].append(normals[i])
	return out


func build() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var plain := {} # roughness -> [corners, normals, colors]
	if not _colored[0].is_empty():
		plain[0.9] = _colored
	for material: Material in _parts.keys():
		if not Paints.colors.has(material):
			continue
		var paint: Array = Paints.colors[material]
		if not plain.has(paint[1]):
			plain[paint[1]] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray()]
		var all: Array = plain[paint[1]]
		all[0].append_array(_parts[material][0])
		all[1].append_array(_parts[material][1])
		var tint := PackedColorArray()
		tint.resize(_parts[material][0].size())
		tint.fill(paint[0])
		all[2].append_array(tint)
		_parts.erase(material)
	for rough: float in plain:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = plain[rough][0]
		arrays[Mesh.ARRAY_NORMAL] = plain[rough][1]
		arrays[Mesh.ARRAY_COLOR] = plain[rough][2]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, Paints.many(rough))
	for material: Material in _parts:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _parts[material][0]
		arrays[Mesh.ARRAY_NORMAL] = _parts[material][1]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	return mesh


## Puts what was collected under a parent, and returns the new node
func place_in(parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = build()
	parent.add_child(node)
	return node


static func solid(body: CollisionObject3D, middle: Vector3, size: Vector3, turn := Basis()) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = Transform3D(turn, middle)
	body.add_child(node)
