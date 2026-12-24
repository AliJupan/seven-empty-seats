class_name MeshKit
extends RefCounted
## Collects simple shapes and joins all of one material into one mesh, so
## that a whole house costs only a few draw calls.

var _tools := {} # material -> SurfaceTool


func add(mesh: PrimitiveMesh, place: Transform3D, material: Material) -> void:
	if not _tools.has(material):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(material)
		_tools[material] = tool
	_tools[material].append_from(mesh, 0, place)


func box(middle: Vector3, size: Vector3, material: Material, turn := Basis()) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	add(mesh, Transform3D(turn, middle), material)


func build() -> ArrayMesh:
	var mesh: ArrayMesh = null
	for tool: SurfaceTool in _tools.values():
		mesh = tool.commit(mesh)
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
