class_name Models
## Scanned things from Poly Haven (CC0), made smaller by tools/bake_world.gd.

static var _made := {}


## look: values for model.gdshader, such as {"snow": 1.0}
static func of(name: String, look := {}) -> Mesh:
	var key := name + str(look)
	if not _made.has(key):
		var mesh: ArrayMesh = load("res://assets/models/%s.res" % name).duplicate()
		var paint := ShaderMaterial.new()
		paint.shader = load("res://shaders/model.gdshader")
		var from: String = mesh.get_meta("photo")
		for one: String in {"photo": 0, "bumps": 0, "surface": 0}:
			paint.set_shader_parameter(one, load("res://assets/models/%s_%s.res" % [from, one]))
		paint.set_shader_parameter("clouds", load("res://assets/world/clouds_color.res"))
		for one: String in look:
			paint.set_shader_parameter(one, look[one])
		mesh.surface_set_material(0, paint)
		if mesh.get_surface_count() > 1:
			mesh.surface_set_material(1, Paints.glass())
		_made[key] = mesh
	return _made[key]


const ROOM := 50.0 # what stands in a room can't be seen from further away


## Something in a room, that turns towards an angle
static func furnish(parent: Node3D, name: String, at: Vector3, turn := 0.0, look := {}, size := 1.0, seen := ROOM) -> MeshInstance3D:
	var node := put(parent, name, Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3.ONE * size), at), look)
	node.visibility_range_end = seen
	return node


static func put(parent: Node3D, name: String, place: Transform3D, look := {}) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = of(name, look)
	node.transform = place
	parent.add_child(node)
	return node
