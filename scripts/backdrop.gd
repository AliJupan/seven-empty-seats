class_name Backdrop
## The snow underfoot and the mountains around the horizon. Both move along
## with the survivor.

static func fill(parent: Node3D) -> void:
	var node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1600, 1600)
	node.mesh = plane
	node.material_override = Paints.ground()
	parent.add_child(node)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.add_child(shape)
	parent.add_child(body)
	_mountains(parent)


const NEAR := 440.0
const FAR := 1000.0
const TURNS := 320
const STEPS := 22


## Ridges all around, further than anyone can walk from the middle
static func _mountains(parent: Node3D) -> void:
	var ridges := FastNoiseLite.new()
	ridges.seed = 3
	ridges.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridges.fractal_octaves = 4
	ridges.frequency = 0.0021
	var corners := PackedVector3Array()
	var normals := PackedVector3Array()
	var order := PackedInt32Array()
	for ring in STEPS:
		var away := lerpf(NEAR, FAR, pow(float(ring) / (STEPS - 1), 1.3))
		for i in TURNS + 1:
			var way := Vector2.from_angle(i % TURNS * TAU / TURNS)
			var at := way * away
			corners.append(Vector3(at.x, _height(ridges, at), at.y))
			var e := 5.0
			normals.append(Vector3(_height(ridges, at - Vector2(e, 0)) - _height(ridges, at + Vector2(e, 0)), 2 * e, _height(ridges, at - Vector2(0, e)) - _height(ridges, at + Vector2(0, e))).normalized())
			if ring > 0 and i > 0:
				var here := ring * (TURNS + 1) + i
				order.append_array([here, here - 1, here - TURNS - 2, here, here - TURNS - 2, here - TURNS - 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, Paints.mountain())
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


static func _height(ridges: FastNoiseLite, at: Vector2) -> float:
	var rise := smoothstep(NEAR, 700.0, at.length())
	var ridge := ridges.get_noise_2dv(at) * 0.5 + 0.5
	return rise * (30.0 + 210.0 * pow(ridge, 1.4)) - 4.0
