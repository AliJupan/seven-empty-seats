class_name Backdrop
## The snow underfoot and the mountains around the horizon. Both move along
## with the survivor.

static func fill(parent: Node3D) -> void:
	var node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1600, 1600)
	node.mesh = plane
	node.material_override = Paints.snow()
	parent.add_child(node)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.add_child(shape)
	parent.add_child(body)
	_mountains(parent)


static func _mountains(parent: Node3D) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	var kit := MeshKit.new()
	var rock := Paints.plain(Color(0.42, 0.47, 0.56))
	var white := Paints.plain(Color(0.85, 0.9, 0.98))
	for i in 26:
		var angle := i * TAU / 26 + dice.randf_range(-0.1, 0.1)
		var high := dice.randf_range(110, 230)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = high * dice.randf_range(0.9, 1.3)
		cone.height = high
		cone.radial_segments = 7
		cone.rings = 1
		var at := Vector3(cos(angle), 0, sin(angle)) * dice.randf_range(480, 600)
		var turn := Basis(Vector3.UP, dice.randf() * TAU)
		kit.add(cone, Transform3D(turn, at + Vector3(0, high / 2 - 8, 0)), rock)
		var cap := cone.duplicate() as CylinderMesh
		cap.height = high * 0.5
		cap.bottom_radius = cone.bottom_radius * 0.52
		kit.add(cap, Transform3D(turn, at + Vector3(0, high * 0.75 - 7, 0)), white)
	var node := kit.place_in(parent)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
