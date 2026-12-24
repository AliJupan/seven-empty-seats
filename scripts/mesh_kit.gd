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
