class_name TownBuilder
extends Node3D
## Makes the 3D town from a TownPlan: ground, streets, trees and all else
## that isn't a house. Houses are in house_builder.gd.

var lamps: Array[OmniLight3D] = []
var stoves: Array[Stove] = [] # one in each house, in the order of the plan
var openings: Array[Array] = [] # the doorway and windows of each house
var _bulb := Paints.glow(Color(0.7, 0.83, 1.0), 0.0)


func build(plan: TownPlan) -> void:
	_ground()
	_streets(plan)
	for house in plan.houses:
		var made := HouseBuilder.make(house)
		add_child(made)
		stoves.append(made.get_node("Stove"))
		openings.append(made.get_children().filter(func(node: Node) -> bool: return node is Opening))
	_trees(plan)
	_lamps(plan)
	for car in plan.cars:
		_car(car)
	_square(plan.square)
	_mountains()
	_edges()


## How to walk through it. Ask once everything is in the tree.
func make_grid() -> TownGrid:
	return TownGrid.new(self)


## 0 by day, 1 by night
func set_lamps(power: float) -> void:
	_bulb.emission_energy_multiplier = power * 5.0
	for lamp in lamps:
		lamp.light_energy = power * 6.0
		lamp.visible = power > 0.01


func _ground() -> void:
	var node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1600, 1600)
	node.mesh = plane
	node.material_override = Paints.snow()
	add_child(node)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.add_child(shape)
	add_child(body)


func _streets(plan: TownPlan) -> void:
	var kit := MeshKit.new()
	var asphalt := Paints.rough(Color(0.36, 0.39, 0.44), 0.25)
	var tracks := Paints.rough(Color(0.62, 0.67, 0.74), 0.2, 0.5, "slush")
	var bank := Paints.snow()
	var i := 0
	for road in plan.roads:
		var middle := road.get_center()
		var lift := 0.012 + (i % 2) * 0.004 # crossing streets must not flicker
		kit.box(Vector3(middle.x, lift - 0.05, middle.y), Vector3(road.size.x, 0.1, road.size.y), asphalt)
		var upright := road.size.y > road.size.x
		# Slush between the wheel tracks
		for aside: float in [-3.3, 0.0, 3.3]:
			var width := 1.3 if aside == 0.0 else 1.5
			var at := middle + (Vector2(aside, 0) if upright else Vector2(0, aside))
			var size := Vector2(width, road.size.y) if upright else Vector2(road.size.x, width)
			kit.box(Vector3(at.x, lift - 0.03, at.y), Vector3(size.x, 0.1, size.y), tracks)
		i += 1
	# Crossings are trodden and driven over from all sides.
	var half := TownPlan.half_town()
	for x in Config.BLOCKS + 1:
		for z in Config.BLOCKS + 1:
			kit.box(Vector3(x * Config.BLOCK - half, -0.02, z * Config.BLOCK - half), Vector3(Config.ROAD + 0.6, 0.1, Config.ROAD + 0.6), tracks)
	_banks(kit, bank)
	kit.place_in(self)


## Low heaps of snow along the streets, open at every crossing
func _banks(kit: MeshKit, paint: Material) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var ball := SphereMesh.new()
	ball.radial_segments = 10
	ball.rings = 5
	var half := TownPlan.half_town()
	for line in Config.BLOCKS + 1:
		var middle := line * Config.BLOCK - half
		for block in Config.BLOCKS:
			var from := block * Config.BLOCK - half + Config.ROAD / 2 + 2.2
			var to := from + Config.BLOCK - Config.ROAD - 4.4
			for side: float in [-1.0, 1.0]:
				var along := from
				while along < to:
					var long := dice.randf_range(1.6, 3.4)
					var aside := middle + side * (Config.ROAD / 2 + 0.1)
					var size := Vector3(dice.randf_range(0.8, 1.5), dice.randf_range(0.25, 0.6), long * 1.5)
					kit.add(ball, Transform3D(Basis.from_scale(size), Vector3(aside, 0, along)), paint)
					kit.add(ball, Transform3D(Basis.from_scale(Vector3(size.z, size.y, size.x)), Vector3(along, 0, aside)), paint)
					along += long


func _trees(plan: TownPlan) -> void:
	var bark := Paints.plain(Color(0.2, 0.16, 0.14))
	var needles := Paints.plain(Color(0.12, 0.2, 0.17))
	var frost := Paints.plain(Color(0.86, 0.91, 0.98))
	# One tree of height 1, repeated everywhere
	var kit := MeshKit.new()
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.018
	trunk.bottom_radius = 0.03
	trunk.height = 0.3
	trunk.radial_segments = 6
	trunk.rings = 1
	kit.add(trunk, Transform3D(Basis(), Vector3(0, 0.15, 0)), bark)
	for layer in 4:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.21 - layer * 0.042
		cone.height = 0.34 - layer * 0.025
		cone.radial_segments = 9
		cone.rings = 1
		var y := 0.3 + layer * 0.175
		kit.add(cone, Transform3D(Basis(Vector3.UP, layer * 0.6), Vector3(0, y, 0)), needles)
		# Snow lies on the upper part of each layer.
		var cap := cone.duplicate() as CylinderMesh
		cap.bottom_radius = cone.bottom_radius * 0.72 * 1.1
		cap.height = cone.height * 0.72
		kit.add(cap, Transform3D(Basis(Vector3.UP, layer * 0.6), Vector3(0, y + cone.height * 0.14 + 0.008, 0)), frost)
	var mesh := kit.build()

	var body := StaticBody3D.new()
	add_child(body)
	# In squares, so that the engine can skip those out of sight.
	var squares := {}
	for tree in plan.trees:
		var key := Vector2i((tree.at / 50.0).floor())
		if not squares.has(key):
			squares[key] = []
		squares[key].append(tree)
	for key: Vector2i in squares:
		var origin := Vector3(key.x * 50.0 + 25.0, 0, key.y * 50.0 + 25.0)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = squares[key].size()
		for i in squares[key].size():
			var tree: Dictionary = squares[key][i]
			var at := Vector3(tree.at.x, 0, tree.at.y)
			var turn := Basis(Vector3.UP, tree.at.x * 3.7).scaled(Vector3.ONE * tree.height)
			many.set_instance_transform(i, Transform3D(turn, at - origin))
			if maxf(absf(at.x), absf(at.z)) < Config.WORLD_HALF + 2.0:
				var shape := CylinderShape3D.new()
				shape.radius = 0.035 * tree.height
				shape.height = 4.0
				var node := CollisionShape3D.new()
				node.shape = shape
				node.position = at + Vector3(0, 2, 0)
				body.add_child(node)
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = many
		instance.position = origin
		add_child(instance)


func _lamps(plan: TownPlan) -> void:
	var kit := MeshKit.new()
	var iron := Paints.plain(Color(0.16, 0.18, 0.2), 0.6)
	var body := StaticBody3D.new()
	add_child(body)
	for at in plan.lamps:
		var foot := Vector3(at.x, 0, at.y)
		kit.box(foot + Vector3(0, 2.4, 0), Vector3(0.12, 4.8, 0.12), iron)
		kit.box(foot + Vector3(0, 4.85, 0), Vector3(0.5, 0.12, 0.5), iron)
		kit.box(foot + Vector3(0, 4.95, 0), Vector3(0.54, 0.12, 0.54), Paints.snow())
		kit.box(foot + Vector3(0, 4.7, 0), Vector3(0.34, 0.2, 0.34), _bulb)
		MeshKit.solid(body, foot + Vector3(0, 2, 0), Vector3(0.2, 4, 0.2))
		var light := OmniLight3D.new()
		light.position = foot + Vector3(0, 4.4, 0)
		light.light_color = Color(0.62, 0.78, 1.0)
		light.omni_range = 19.0
		light.omni_attenuation = 1.2
		light.distance_fade_enabled = true
		light.distance_fade_begin = 90.0
		add_child(light)
		lamps.append(light)
	kit.place_in(self)


func _car(car: Dictionary) -> void:
	var paint := Paints.plain([Color(0.32, 0.38, 0.44), Color(0.5, 0.48, 0.42), Color(0.24, 0.33, 0.3), Color(0.55, 0.57, 0.6)][car.color], 0.45)
	var dark := Paints.plain(Color(0.07, 0.08, 0.1), 0.3)
	var body := StaticBody3D.new()
	body.transform = Transform3D(Basis(Vector3.UP, car.turn), Vector3(car.at.x, 0, car.at.y))
	var kit := MeshKit.new()
	kit.box(Vector3(0, 0.62, 0), Vector3(1.75, 0.6, 4.2), paint)
	kit.box(Vector3(0, 1.17, 0.15), Vector3(1.5, 0.55, 2.2), dark)
	kit.box(Vector3(0, 1.46, 0.15), Vector3(1.52, 0.07, 2.0), paint)
	for z: float in [-0.95, 0.15, 1.25]:
		kit.box(Vector3(0, 1.17, z), Vector3(1.53, 0.56, 0.09), paint)
	for z: float in [-2.12, 2.12]:
		kit.box(Vector3(0, 0.42, z), Vector3(1.8, 0.18, 0.12), dark)
	var wheel := CylinderMesh.new()
	wheel.top_radius = 0.34
	wheel.bottom_radius = 0.34
	wheel.height = 0.22
	wheel.radial_segments = 14
	for x: float in [-0.82, 0.82]:
		for z: float in [-1.3, 1.3]:
			kit.add(wheel, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x, 0.34, z)), dark)
	var drift := SphereMesh.new()
	drift.radial_segments = 14
	drift.rings = 6
	kit.add(drift, Transform3D(Basis.from_scale(Vector3(1.4, 0.26, 1.9)), Vector3(0, 1.48, 0.15)), Paints.snow())
	kit.add(drift, Transform3D(Basis.from_scale(Vector3(1.5, 0.22, 1.2)), Vector3(0, 0.91, -1.5)), Paints.snow())
	kit.place_in(body)
	MeshKit.solid(body, Vector3(0, 0.6, 0), Vector3(1.75, 0.8, 4.2))
	MeshKit.solid(body, Vector3(0, 1.2, 0.15), Vector3(1.5, 0.7, 2.2))
	var trunk := SearchSpot.new("car", car.seed)
	trunk.position = Vector3(0, 0.8, 1.9)
	body.add_child(trunk)
	add_child(body)


## Market stalls around a dry fountain
func _square(area: Rect2) -> void:
	var kit := MeshKit.new()
	var body := StaticBody3D.new()
	add_child(body)
	var middle := Vector3(area.get_center().x, 0, area.get_center().y)
	var stone := Paints.rough(Color(0.5, 0.53, 0.58), 0.4)
	var wood := Paints.rough(Color(0.38, 0.28, 0.2), 0.8)
	kit.box(middle + Vector3(0, -0.02, 0), Vector3(26, 0.1, 26), stone)
	var ring := CylinderMesh.new()
	ring.top_radius = 2.6
	ring.bottom_radius = 2.8
	ring.height = 0.6
	kit.add(ring, Transform3D(Basis(), middle + Vector3(0, 0.3, 0)), stone)
	var ice := ring.duplicate() as CylinderMesh
	ice.top_radius = 2.2
	ice.bottom_radius = 2.2
	kit.add(ice, Transform3D(Basis(), middle + Vector3(0, 0.33, 0)), Paints.snow())
	kit.box(middle + Vector3(0, 1.1, 0), Vector3(0.5, 2.2, 0.5), stone)
	MeshKit.solid(body, middle + Vector3(0, 0.3, 0), Vector3(4.6, 0.65, 4.6))
	MeshKit.solid(body, middle + Vector3(0, 1.1, 0), Vector3(0.5, 2.2, 0.5))
	var cloths := [Color(0.25, 0.42, 0.47), Color(0.55, 0.45, 0.25), Color(0.36, 0.4, 0.3)]
	for i in 8:
		var angle := i * TAU / 8 + 0.2
		var turn := Basis(Vector3.UP, -angle + PI / 2)
		var at := middle + Vector3(cos(angle), 0, sin(angle)) * 9.5
		for x: float in [-1.4, 1.4]:
			for z: float in [-0.8, 0.8]:
				kit.box(at + turn * Vector3(x, 1.15, z), Vector3(0.09, 2.3, 0.09), wood, turn)
		kit.box(at + turn * Vector3(0, 0.5, 0.2), Vector3(2.8, 1.0, 0.9), wood, turn)
		var tilt := turn * Basis(Vector3.RIGHT, 0.16)
		kit.box(at + Vector3(0, 2.35, 0), Vector3(3.2, 0.06, 2.1), Paints.plain(cloths[i % 3]), tilt)
		kit.box(at + Vector3(0, 2.43, 0), Vector3(3.0, 0.1, 1.9), Paints.snow(), tilt)
		MeshKit.solid(body, at + turn * Vector3(0, 0.5, 0.2), Vector3(2.8, 1.0, 0.9), turn)
	kit.place_in(self)


func _mountains() -> void:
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
	var node := kit.place_in(self)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Nobody walks off the map. The forest is thick by then.
func _edges() -> void:
	var body := StaticBody3D.new()
	var far := Config.WORLD_HALF
	for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var size := Vector3(1, 20, far * 2) if side.x != 0 else Vector3(far * 2, 20, 1)
		MeshKit.solid(body, side * far + Vector3(0, 10, 0), size)
	add_child(body)
