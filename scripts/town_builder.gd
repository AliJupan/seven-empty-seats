class_name TownBuilder
extends Node3D
## Makes one area of the world in 3D from its TownPlan, step by step, so that
## the game doesn't stutter. Houses are in house_builder.gd.

var plan: TownPlan
var done := false
var lamps: Array[OmniLight3D] = []
var stoves: Array[Stove] = [] # one in each house, in the order of the plan
var openings: Array[Array] = [] # the doorway and windows of each house
var stairs: Array[Stairs] = [] # of each house, or null
var spots: Array[SearchSpot] = []
var holes: Array[FishHole] = []
var secrets: Array[Secret] = []
var _locked := {} # Secret -> SearchSpot
var broken := {} # what was taken apart, by its key
var felled := {} # numbers of trees
var _breakables := {} # key -> Breakable
var _chopped := {} # number of a tree -> blows it still takes
var _stands := {} # number of a tree -> [its MultiMesh, number in there, body, shape]
var _groves := {} # square of 4 meters -> numbers of trees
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
	for i in range(0, plan.rocks.size(), 6):
		_steps.append(_rocks.bind(plan.rocks.slice(i, i + 6)))
	# Trees in squares, so that the engine can skip those out of sight
	var squares := {}
	for i in plan.trees.size():
		var tree := plan.trees[i]
		tree.number = i
		var grove := Vector2i((tree.at / 4.0).floor())
		if not _groves.has(grove):
			_groves[grove] = []
		_groves[grove].append(i)
		var key := Vector2i((tree.at / 50.0).floor())
		if not squares.has(key):
			squares[key] = []
		squares[key].append(tree)
	for key: Vector2i in squares:
		_steps.append(_trees.bind(key, squares[key]))
	if not plan.landmark.is_empty():
		_steps.append(_landmark)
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
	for node in made.get_children():
		if node is Opening:
			ways.append(node)
		elif node is SearchSpot:
			spots.append(node)
		elif node is Breakable:
			_know(node)
	openings.append(ways)
	stairs.append(made.get_meta("stairs") if made.has_meta("stairs") else null)
	_note_solids(made)


func _know(thing: Breakable) -> void:
	thing.place = self
	_breakables[thing.key()] = thing
	_note_solids(thing)


func _note_solids(body: Node3D) -> void:
	for node in body.get_children():
		if node is CollisionShape3D and node.shape is BoxShape3D and not node.has_meta("slope"):
			solids.append([node.global_transform, node.shape.size / 2])


## Nothing in here can be used any more.
func leave() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	for house in openings:
		for opening: Opening in house:
			opening.remove_from_group("openings")
			opening.remove_from_group("usable")
	for thing: Breakable in _breakables.values():
		thing.remove_from_group("breakables")


## Takes a few things away. True when nothing is left
func vanish_a_little() -> bool:
	var count := get_child_count()
	if count > 0:
		get_child(count - 1).free()
	return count <= 1


## Only what isn't as it was built
func to_dict() -> Dictionary:
	var out := {"openings": {}, "stoves": {}, "spots": {}, "holes": {}, "secrets": secrets.map(func(one: Secret) -> bool: return one.used), "broken": broken.keys(), "felled": felled.keys()}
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
	var opened: Array = data.get("secrets", [])
	for i in mini(opened.size(), secrets.size()):
		secrets[i].used = opened[i]
	unlock()
	for key: String in data.get("broken", []):
		if _breakables.has(key):
			take_apart(_breakables[key])
	for number: float in data.get("felled", []):
		_fell(int(number))


# What the survivor takes away

func standing_trees() -> Array[Dictionary]:
	return plan.trees.filter(func(tree: Dictionary) -> bool: return not felled.has(tree.number))


func trees_near(at: Vector3, reach: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var here := Vector2(at.x, at.z)
	var from := Vector2i(((here - Vector2.ONE * reach) / 4.0).floor())
	var to := Vector2i(((here + Vector2.ONE * reach) / 4.0).floor())
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			for number: int in _groves.get(Vector2i(x, y), []):
				var tree := plan.trees[number]
				if not felled.has(number) and tree.at.distance_to(here) - 0.035 * tree.height < reach:
					found.append(tree)
	return found


static func blows_for(tree: Dictionary) -> int:
	return ceili(tree.height * Config.TREE_BLOWS)


static func wood_of(tree: Dictionary) -> int:
	return clampi(floori(tree.height * Config.TREE_WOOD), 1, Config.TREE_WOOD_MOST)


## Blows a tree still takes
func tree_left(tree: Dictionary) -> float:
	return _chopped.get(tree.number, blows_for(tree))


## True when that was the last blow. It then falls away from `from`.
func chop(tree: Dictionary, blow: float, from: Vector3) -> bool:
	_chopped[tree.number] = tree_left(tree) - blow
	if _chopped[tree.number] > 0.01:
		return false
	_fell(tree.number)
	var at := Vector3(tree.at.x, 0, tree.at.y)
	var away := (at - from) * Vector3(1, 0, 1)
	away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
	var falling := MeshInstance3D.new()
	falling.mesh = _tree_mesh()
	falling.position = at
	falling.scale = Vector3.ONE * float(tree.height)
	add_child(falling)
	var upright := falling.basis
	var axis := Vector3.UP.cross(away)
	var tween := falling.create_tween()
	tween.tween_method(func(share: float) -> void: falling.basis = Basis(axis, share * PI * 0.47) * upright, 0.0, 1.0, Config.TREE_FALLS).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(0.5)
	tween.tween_callback(falling.queue_free)
	_make_way(at, 0.8)
	return true


## Without the show: only the stump is left
func _fell(number: int) -> void:
	if felled.has(number) or number >= plan.trees.size():
		return
	felled[number] = true
	_chopped.erase(number)
	var stand: Array = _stands[number]
	stand[0].set_instance_transform(stand[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -5, 0)))
	stand[2].remove_shape_owner(stand[3])
	var tree := plan.trees[number]
	var stump := MeshInstance3D.new()
	stump.mesh = _stump_mesh()
	stump.position = Vector3(tree.at.x, 0, tree.at.y)
	stump.scale = Vector3(tree.height, 7.0, tree.height)
	add_child(stump)


static var _stump: Mesh


static func _stump_mesh() -> Mesh:
	if _stump == null:
		var kit := MeshKit.new()
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.029
		trunk.bottom_radius = 0.033
		trunk.height = 0.05
		trunk.radial_segments = 8
		trunk.rings = 1
		kit.add(trunk, Transform3D(Basis(), Vector3(0, 0.025, 0)), Paints.plain(Color(0.2, 0.16, 0.14)))
		var top := trunk.duplicate() as CylinderMesh
		top.bottom_radius = 0.026
		top.top_radius = 0.026
		top.height = 0.004
		kit.add(top, Transform3D(Basis(), Vector3(0, 0.051, 0)), Paints.plain(Color(0.68, 0.53, 0.36)))
		_stump = kit.build()
	return _stump


## Gone for good, except for a car, which is only stripped
func take_apart(thing: Breakable) -> void:
	broken[thing.key()] = true
	_breakables.erase(thing.key())
	if thing.kind == "car":
		thing.strip()
		return
	for node in thing.get_children():
		if node is CollisionShape3D:
			solids.erase([node.global_transform, node.shape.size / 2])
	var at := thing.global_position
	var half := thing.half.length()
	thing.free()
	_make_way(at, half + 0.5)


func _make_way(at: Vector3, half: float) -> void:
	var grid: TownGrid = (get_parent() as OpenWorld).grids.get(OpenWorld.tile_of(at))
	if grid and at.y < 1.6:
		grid.clear(at, half, self)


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
		_stands[tree.number] = [many, i, body, id]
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
	var body := Breakable.new("car", Vector3(1.75, 1.5, 4.2))
	body.transform = Transform3D(Basis(Vector3.UP, car.turn), Vector3(car.at.x, 0, car.at.y))
	car_shape(body.kit, [Color(0.32, 0.38, 0.44), Color(0.5, 0.48, 0.42), Color(0.24, 0.33, 0.3), Color(0.55, 0.57, 0.6)][car.color], false)
	body.finish()
	MeshKit.solid(body, Vector3(0, 0.6, 0), Vector3(1.75, 0.8, 4.2))
	MeshKit.solid(body, Vector3(0, 1.2, 0.15), Vector3(1.5, 0.7, 2.2))
	var trunk := SearchSpot.new("car", car.seed)
	trunk.position = Vector3(0, 0.8, 1.9)
	body.add_child(trunk)
	spots.append(trunk)
	add_child(body)
	_know(body)


## Stripped, it lies on its belly, with holes where the doors and the hood were.
static func car_shape(kit: MeshKit, color: Color, stripped: bool) -> void:
	var paint := Paints.plain(color, 0.45)
	var dark := Paints.plain(Color(0.07, 0.08, 0.1), 0.3)
	var down := -0.24 if stripped else 0.0
	kit.box(Vector3(0, 0.62 + down, 0), Vector3(1.75, 0.6, 4.2), paint)
	kit.box(Vector3(0, 1.17 + down, 0.15), Vector3(1.5, 0.55, 2.2) if not stripped else Vector3(1.1, 0.2, 1.9), dark)
	kit.box(Vector3(0, 1.46 + down, 0.15), Vector3(1.52, 0.07, 2.0), paint)
	if stripped:
		for x: float in [-0.7, 0.7]:
			for z: float in [-0.95, 1.25]:
				kit.box(Vector3(x, 1.17 + down, z), Vector3(0.09, 0.56, 0.09), paint)
		kit.box(Vector3(0, 0.925 + down, -1.5), Vector3(1.4, 0.02, 0.9), dark)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(side * 0.88, 0.62 + down, 0.15), Vector3(0.02, 0.4, 1.8), dark)
	else:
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
	kit.add(drift, Transform3D(Basis.from_scale(Vector3(1.4, 0.26, 1.9)), Vector3(0, 1.48 + down, 0.15)), Paints.snow())
	if not stripped:
		kit.add(drift, Transform3D(Basis.from_scale(Vector3(1.5, 0.22, 1.2)), Vector3(0, 0.91, -1.5)), Paints.snow())


## Boulders with snow on them
func _rocks(some: Array) -> void:
	var grey := Paints.rough(Color(0.42, 0.44, 0.48), 0.6)
	var rusty := Paints.plain(Color(0.5, 0.27, 0.16), 0.6)
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 7
	ball.rings = 4
	for one: Dictionary in some:
		var size: float = one.size
		var rock := Breakable.new("rock", Vector3(1.5, 1.0, 1.2) * size)
		rock.iron = one.iron
		rock.transform = Transform3D(Basis(Vector3.UP, one.turn), Vector3(one.at.x, 0, one.at.y))
		rock.kit.add(ball, Transform3D(Basis.from_scale(Vector3(1.6, 1.5, 1.3) * size), Vector3(0, 0.3, 0) * size), grey)
		rock.kit.add(ball, Transform3D(Basis(Vector3.UP, 1.0).scaled(Vector3(0.9, 0.9, 0.8) * size), Vector3(0.6, 0.2, 0.25) * size), grey)
		rock.kit.add(ball, Transform3D(Basis.from_scale(Vector3(1.25, 0.5, 1.0) * size), Vector3(-0.05, 0.88, 0) * size), Paints.snow())
		if one.iron: # rusty veins tell which ones have iron
			for i in 3:
				rock.kit.box(Vector3((i - 1) * 0.36, 0.42 - absf(i - 1) * 0.1, 0.0) * size, Vector3(0.09, 0.5, 1.3 - absf(i - 1) * 0.18) * size, rusty, Basis(Vector3.BACK, (i - 1) * 0.4 + 0.2))
		rock.finish()
		rock._model.visibility_range_end = 160.0
		MeshKit.solid(rock, Vector3(0, 0.5, 0) * size, Vector3(1.35, 1.0, 1.1) * size)
		add_child(rock)
		_know(rock)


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
		var stall := Breakable.new("stall", Vector3(2.8, 2.3, 1.4))
		stall.transform = Transform3D(turn, at)
		for x: float in [-1.4, 1.4]:
			for z: float in [-0.8, 0.8]:
				stall.kit.box(Vector3(x, 1.15, z), Vector3(0.09, 2.3, 0.09), wood)
		stall.kit.box(Vector3(0, 0.5, 0.2), Vector3(2.8, 1.0, 0.9), wood)
		var tilt := Basis(Vector3.RIGHT, 0.16)
		stall.kit.box(Vector3(0, 2.35, 0), Vector3(3.2, 0.06, 2.1), Paints.plain(cloths[i % 3]), tilt)
		stall.kit.box(Vector3(0, 2.43, 0), Vector3(3.0, 0.1, 1.9), Paints.snow(), tilt)
		stall.finish()
		MeshKit.solid(stall, Vector3(0, 0.5, 0.2), Vector3(2.8, 1.0, 0.9))
		add_child(stall)
		_know(stall)
	kit.place_in(self)
	_note_solids(body)


func _landmark() -> void:
	if not Config.BIG_PLACES.has(plan.landmark.kind): # around those there are none
		for tree in trees_near(Vector3(plan.landmark.at.x, 0, plan.landmark.at.y), 7.5):
			_fell(tree.number)
	_note_solids(Landmarks.build(self, plan.landmark))


## What is behind it stays locked until it is used.
func add_secret(secret: Secret, behind: SearchSpot) -> void:
	secret.place = self
	secrets.append(secret)
	if behind:
		behind.locked = true
		_locked[secret] = behind


## Whatever changes, what was opened is open.
func unlock() -> void:
	for secret: Secret in _locked.keys():
		if secret.used:
			_locked[secret].locked = false
			_locked.erase(secret)


## Inside the mine, out of the wind and the snow
func in_mine(at: Vector3) -> bool:
	if plan.landmark.get("kind", "") != "mine":
		return false
	var here := Transform3D(Basis(Vector3.UP, plan.landmark.turn), Vector3(plan.landmark.at.x, 0, plan.landmark.at.y)).affine_inverse() * at
	return BigPlaces.HALL.has_point(Vector2(here.x, here.z))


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
