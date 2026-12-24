class_name TownBuilder
extends Node3D
## Makes one area of the world in 3D from its TownPlan, step by step, so that
## the game doesn't stutter. Houses are in house_builder.gd.

var plan: TownPlan
var done := false
var lamps: Array[OmniLight3D] = []
var stoves: Array[Stove] = [] # one in each house, in the order of the plan
var openings: Array[Array] = [] # the doorway and windows of each house
var ladders: Array[Array] = [] # both ends of the one in each house, or nothing
var spots: Array[SearchSpot] = []
var holes: Array[FishHole] = []
var solids: Array[Array] = [] # [place, half its size], for the grid of ways
var _steps: Array[Callable] = []
var _bulb := Paints.glow(Color(0.7, 0.83, 1.0), 0.0)
var _power := 0.0


func prepare(what: TownPlan) -> void:
	plan = what
	_steps.append(_streets.bind(plan))
	if plan.blocks > 0:
		_steps.append(_banks)
	for house in plan.houses:
		_steps.append(_house.bind(house))
	_steps.append(_lamps.bind(plan))
	for car in plan.cars:
		_steps.append(_car.bind(car))
	if plan.square.has_area():
		_steps.append(_square.bind(plan.square))
	_steps.append(_extras)
	# Trees in squares, so that the engine can skip those out of sight
	var squares := {}
	for tree in plan.trees:
		var key := Vector2i((tree.at / 50.0).floor())
		if not squares.has(key):
			squares[key] = []
		squares[key].append(tree)
	for key: Vector2i in squares:
		_steps.append(_trees.bind(key, squares[key]))
	_steps.reverse()


## One small piece of the work. True when that was the last
func step() -> bool:
	_steps.pop_back().call()
	done = _steps.is_empty()
	return done


func _house(house: Dictionary) -> void:
	var made := HouseBuilder.make(house)
	add_child(made)
	stoves.append(made.get_node("Stove"))
	var ways := []
	var ends := []
	for node in made.get_children():
		if node is Opening:
			ways.append(node)
		elif node is Ladder:
			ends.append(node.global_position)
		elif node is SearchSpot:
			spots.append(node)
	openings.append(ways)
	ladders.append(ends)
	_note_solids(made)


func _note_solids(body: Node3D) -> void:
	for node in body.get_children():
		if node is CollisionShape3D and node.shape is BoxShape3D:
			solids.append([node.global_transform, node.shape.size / 2])


## Nothing in here can be used any more.
func leave() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	for house in openings:
		for opening: Opening in house:
			opening.remove_from_group("openings")
			opening.remove_from_group("usable")


## Takes a few things away. True when nothing is left
func vanish_a_little() -> bool:
	var count := get_child_count()
	if count > 0:
		get_child(count - 1).free()
	return count <= 1


## Only what isn't as it was built
func to_dict() -> Dictionary:
	var out := {"openings": {}, "stoves": {}, "spots": {}, "holes": {}}
	for house in openings.size():
		if stoves[house].burns():
			out.stoves[str(house)] = stoves[house].left
		for i in openings[house].size():
			if openings[house][i].is_touched():
				out.openings["%d %d" % [house, i]] = openings[house][i].to_dict()
	for i in spots.size():
		if spots[i].searched:
			out.spots[str(i)] = spots[i].to_dict()
	for i in holes.size():
		if holes[i].caught > 0:
			out.holes[str(i)] = holes[i].to_dict()
	return out


## `away` is how many seconds have gone by since.
func from_dict(data: Dictionary, away: float) -> void:
	for key: String in data.openings:
		var parts := key.split(" ")
		openings[int(parts[0])][int(parts[1])].from_dict(data.openings[key])
	for key: String in data.stoves:
		stoves[int(key)].left = maxf(0.0, float(data.stoves[key]) - away)
	for key: String in data.spots:
		spots[int(key)].from_dict(data.spots[key])
	for key: String in data.get("holes", {}):
		holes[int(key)].from_dict(data.holes[key])


## 0 by day, 1 by night
func set_lamps(power: float) -> void:
	_power = power
	_bulb.emission_energy_multiplier = power * 5.0
	for lamp in lamps:
		lamp.light_energy = power * 6.0
		lamp.visible = power > 0.01


func _streets(_plan: TownPlan) -> void:
	var kit := MeshKit.new()
	var asphalt := Paints.rough(Color(0.36, 0.39, 0.44), 0.25)
	var tracks := Paints.rough(Color(0.62, 0.67, 0.74), 0.2, 0.5, "slush")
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
	var from := plan.corner()
	for x in plan.blocks + 1 if plan.blocks > 0 else 0:
		for z in plan.blocks + 1:
			kit.box(Vector3(from.x + x * Config.BLOCK, -0.02, from.y + z * Config.BLOCK), Vector3(Config.ROAD + 0.6, 0.1, Config.ROAD + 0.6), tracks)
	if not plan.roads.is_empty():
		kit.place_in(self)


static var _heap: Mesh


## Low heaps of snow along the streets, open at every crossing
func _banks() -> void:
	if _heap == null:
		var ball := SphereMesh.new()
		ball.radial_segments = 10
		ball.rings = 5
		ball.material = Paints.snow()
		_heap = ball
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var heaps: Array[Transform3D] = []
	var corner := plan.corner()
	for line in plan.blocks + 1:
		var middle := line * Config.BLOCK
		for block in plan.blocks:
			var from := block * Config.BLOCK + Config.ROAD / 2 + 2.2
			var to := from + Config.BLOCK - Config.ROAD - 4.4
			for side: float in [-1.0, 1.0]:
				var along := from
				while along < to:
					var long := dice.randf_range(1.6, 3.4)
					var aside := middle + side * (Config.ROAD / 2 + 0.1)
					var size := Vector3(dice.randf_range(0.8, 1.5), dice.randf_range(0.25, 0.6), long * 1.5)
					heaps.append(Transform3D(Basis.from_scale(size), Vector3(corner.x + aside, 0, corner.y + along)))
					heaps.append(Transform3D(Basis.from_scale(Vector3(size.z, size.y, size.x)), Vector3(corner.x + along, 0, corner.y + aside)))
					along += long
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _heap
	many.instance_count = heaps.size()
	for i in heaps.size():
		many.set_instance_transform(i, heaps[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	add_child(node)


static var _tree: Mesh
static var _trunks := {} # height -> shape


static func _tree_mesh() -> Mesh:
	if _tree:
		return _tree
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
	_tree = kit.build()
	return _tree


func _trees(key: Vector2i, trees: Array) -> void:
	var origin := Vector3(key.x * 50.0 + 25.0, 0, key.y * 50.0 + 25.0)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _tree_mesh()
	many.instance_count = trees.size()
	var body := StaticBody3D.new()
	body.position = origin
	for i in trees.size():
		var tree: Dictionary = trees[i]
		var at := Vector3(tree.at.x, 0, tree.at.y) - origin
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, tree.at.x * 3.7).scaled(Vector3.ONE * tree.height), at))
		var size := roundi(tree.height)
		if not _trunks.has(size):
			var shape := CylinderShape3D.new()
			shape.radius = 0.035 * size
			shape.height = 4.0
			_trunks[size] = shape
		var id := body.create_shape_owner(body)
		body.shape_owner_set_transform(id, Transform3D(Basis(), at + Vector3(0, 2, 0)))
		body.shape_owner_add_shape(id, _trunks[size])
	add_child(body)
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = many
	body.add_child(instance)


func _lamps(_plan: TownPlan) -> void:
	if plan.lamps.is_empty():
		return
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
	_note_solids(body)
	set_lamps((get_parent() as OpenWorld).lamp_power())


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
	spots.append(trunk)
	add_child(body)
	_note_solids(body)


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
	_note_solids(body)


## A field with hay on a farm, or a frozen lake
func _extras() -> void:
	var kit := MeshKit.new()
	var body := StaticBody3D.new()
	add_child(body)
	for one in plan.extras:
		var at := Vector3(one.at.x, 0, one.at.y)
		match one.kind:
			"lake":
				var ice := CylinderMesh.new()
				ice.top_radius = one.size
				ice.bottom_radius = one.size
				ice.height = 0.02
				ice.radial_segments = 40
				kit.add(ice, Transform3D(Basis.from_scale(Vector3(1, 1, 0.8)), at + Vector3(0, 0.012, 0)), Paints.ice())
				var rim := CylinderMesh.new()
				rim.top_radius = 0.55
				rim.bottom_radius = 0.7
				rim.height = 0.1
				rim.radial_segments = 14
				var water := rim.duplicate() as CylinderMesh
				water.top_radius = 0.4
				water.bottom_radius = 0.4
				for i in 3:
					# On the side towards the roads
					var to := Vector2(plan.origin - one.at).normalized().rotated((i - 1) * 0.7) * float(one.size) * 0.55
					var hole := FishHole.new()
					hole.position = at + Vector3(to.x, 0.02, to.y)
					add_child(hole)
					holes.append(hole)
					kit.add(rim, Transform3D(Basis(), hole.position + Vector3(0, 0.04, 0)), Paints.snow())
					kit.add(water, Transform3D(Basis(), hole.position + Vector3(0, 0.045, 0)), Paints.plain(Color(0.03, 0.09, 0.14), 0.1))
			"logs":
				var trunk := CylinderMesh.new()
				trunk.top_radius = 0.3
				trunk.bottom_radius = 0.34
				trunk.height = 6.0
				trunk.radial_segments = 10
				var bark := Paints.rough(Color(0.4, 0.3, 0.22), 0.9)
				for row in 3:
					for k in 4 - row:
						kit.add(trunk, Transform3D(Basis(Vector3.BACK, PI / 2), at + Vector3(0, 0.33 + row * 0.56, (k - (3 - row) / 2.0) * 0.66)), bark)
				kit.box(at + Vector3(0, 1.82, 0), Vector3(5.6, 0.14, 1.1), Paints.snow())
				MeshKit.solid(body, at + Vector3(0, 0.9, 0), Vector3(6, 1.8, 2.6))
			"hay":
				var bale := CylinderMesh.new()
				bale.top_radius = 0.75
				bale.bottom_radius = 0.75
				bale.height = 1.3
				bale.radial_segments = 16
				var turn := Basis(Vector3.UP, one.size) * Basis(Vector3.RIGHT, PI / 2)
				kit.add(bale, Transform3D(turn, at + Vector3(0, 0.72, 0)), Paints.rough(Color(0.62, 0.52, 0.32), 0.9))
				kit.box(at + Vector3(0, 1.45, 0), Vector3(0.8, 0.12, 1.1), Paints.snow(), Basis(Vector3.UP, one.size))
				MeshKit.solid(body, at + Vector3(0, 0.7, 0), Vector3(1.3, 1.4, 1.3), Basis(Vector3.UP, one.size))
			"fence":
				var wood := Paints.rough(Color(0.36, 0.28, 0.21), 0.8)
				var along := Vector3(1, 0, 0) if one.size > 0 else Vector3(0, 0, 1)
				var long := absf(one.size)
				for y: float in [0.5, 0.95]:
					kit.box(at + Vector3(0, y, 0), along * long + (Vector3.ONE - along) * 0.09, wood)
				for i in int(long / 3.0) + 1:
					kit.box(at + along * (i * 3.0 - long / 2) + Vector3(0, 0.6, 0), Vector3(0.14, 1.2, 0.14), wood)
				MeshKit.solid(body, at + Vector3(0, 0.6, 0), along * long + Vector3(0, 1.2, 0) + (Vector3(1, 0, 1) - along) * 0.12)
	if not plan.extras.is_empty():
		kit.place_in(self)
	_note_solids(body)
