class_name MeshKit
extends RefCounted
## Collects simple shapes and joins all of one material into one mesh, so
## that a whole house costs only a few draw calls. It works on plain lists of
## corners: asking the engine for the parts of a finished mesh means waiting
## for the graphics card.

static var _box: Array = [] # corners and normals of a box with sides of 1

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
