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
		for part: Array in Landmarks.parts_of(plan.landmark.kind):
			_steps.append(Shapes.ready.bind(part[0], part[1]))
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
	for many: MultiMesh in [stand[0], stand[4]]:
		many.set_instance_transform(stand[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -5, 0)))
	stand[2].remove_shape_owner(stand[3])
	var tree := plan.trees[number]
	var stump := MeshInstance3D.new()
	stump.mesh = Models.of("stump", {"snow": 0.8, "color_left": 0.7})
	stump.position = Vector3(tree.at.x, 0, tree.at.y)
	stump.rotation.y = tree.at.x
	stump.scale = Vector3.ONE * tree.height * 0.085
	add_child(stump)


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
	var corners := PackedVector3Array()
	var asides := PackedVector2Array() # meters from the middle of the road, see road.gdshader
	var half := Config.ROAD / 2 + 0.5 # the snow at the edges is on it
	var i := 0
	for road in plan.roads:
		var middle := road.get_center()
		var lift := 0.022 + (i % 2) * 0.004 # crossing streets must not flicker
		var upright := road.size.y > road.size.x
		var size := Vector2(half, road.size.y / 2) if upright else Vector2(road.size.x / 2, half)
		_quad(corners, asides, middle, size, lift, Vector2(half, 0) if upright else Vector2(0, half), Vector2(0, 99) if upright else Vector2(99, 0))
		i += 1
	# At crossings the tracks of both streets meet.
	var from := plan.corner()
	for x in plan.blocks + 1 if plan.blocks > 0 else 0:
		for z in plan.blocks + 1:
			_quad(corners, asides, from + Vector2(x, z) * Config.BLOCK, Vector2(half, half) * 1.08, 0.03, Vector2(half, half) * 1.08, Vector2.ZERO)
	if corners.is_empty():
		return
	var normals := PackedVector3Array()
	normals.resize(corners.size())
	normals.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = asides
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, Paints.road())
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


static func _quad(corners: PackedVector3Array, asides: PackedVector2Array, middle: Vector2, size: Vector2, lift: float, aside: Vector2, more: Vector2) -> void:
	for way: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(Vector3(middle.x + way.x * size.x, lift, middle.y + way.y * size.y))
		asides.append(way * aside + more)


static var _heap: Mesh


## Low heaps of snow along the streets, open at every crossing
func _banks() -> void:
	if _heap == null:
		var ball := SphereMesh.new()
		ball.radial_segments = 18
		ball.rings = 9
		_heap = _lumpy(ball, 0.09, Paints.snow())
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
	_tree = _fir(21, 6, 2)
	return _tree


static var _far_tree: Mesh


static func _far_tree_mesh() -> Mesh:
	if _far_tree == null:
		_far_tree = _fir(12, 5, 1)
	return _far_tree


## One tree of height 1, repeated everywhere. Each branch is a photo on a card
## that is folded like a roof and hangs down.
static func _fir(rings: int, each: int, bends: int) -> Mesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var kit := MeshKit.new()
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.002
	trunk.bottom_radius = 0.027
	trunk.height = 1.0
	trunk.radial_segments = 8 if bends > 1 else 4
	trunk.rings = 1
	kit.add(trunk, Transform3D(Basis(), Vector3(0, 0.47, 0)), Paints.photo("bark", Color(0.24, 0.19, 0.16), 6.0))
	var mesh := kit.build()
	var corners := PackedVector3Array()
	var normals := PackedVector3Array()
	var spots := PackedVector2Array()
	for ring in rings:
		var up := pow(float(ring) / (rings - 1), 0.9)
		var y := lerpf(0.12, 0.965, up)
		var long := lerpf(0.225, 0.035, pow(up, 0.9))
		var many := each if up < 0.8 else maxi(3, each - 2)
		for i in many:
			var turn := Basis(Vector3.UP, ring * 2.4 + (i + dice.randf_range(-0.2, 0.2)) * TAU / many)
			var reach := long * dice.randf_range(0.82, 1.12)
			var wide := reach * (0.36 if bends > 1 else 0.6) + 0.012
			var tilt := (lerpf(-0.45, -0.1, up) if up < 0.85 else lerpf(-0.1, 1.2, (up - 0.85) / 0.15)) + dice.randf_range(-0.12, 0.12) # lower ones hang, the top ones stand
			var spine: Array[Vector3] = []
			for k in bends + 1:
				var along := float(k) / bends
				spine.append(Vector3(0, tilt * reach * along - 0.16 * reach * along * along, -reach * along))
			for k in bends:
				for side: float in [-1.0, 1.0]:
					var drop := Vector3(side * wide, -wide * 0.75, 0)
					var four := [spine[k], spine[k + 1], spine[k + 1] + drop, spine[k] + drop]
					var places := [Vector2(float(k) / bends, 0.5), Vector2(float(k + 1) / bends, 0.5), Vector2(float(k + 1) / bends, 0.5 + side * 0.5), Vector2(float(k) / bends, 0.5 + side * 0.5)]
					for n: int in ([0, 1, 2, 0, 2, 3] if side > 0 else [0, 2, 1, 0, 3, 2]):
						corners.append(turn * (four[n] as Vector3) + Vector3(0, y, 0))
						normals.append((turn * Vector3(side * 0.35, 0.75, -0.55)).normalized())
						spots.append(places[n])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = spots
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, Paints.needles())
	return mesh


## A round shape with dents, as if it had grown by chance
static func _lumpy(from: PrimitiveMesh, deep: float, paint: Material) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.frequency = 1.1
	var arrays := from.get_mesh_arrays()
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in corners.size():
		var at := corners[i]
		var e := 0.03
		var here := noise.get_noise_3dv(at * 2.0)
		var slope := Vector3(noise.get_noise_3dv((at + Vector3(e, 0, 0)) * 2.0), noise.get_noise_3dv((at + Vector3(0, e, 0)) * 2.0), noise.get_noise_3dv((at + Vector3(0, 0, e)) * 2.0)) - Vector3.ONE * here
		corners[i] = at * (1.0 + here * deep * 3.0)
		normals[i] = (normals[i] - slope / e * deep * 0.45).normalized()
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, paint)
	return mesh


func _trees(key: Vector2i, trees: Array) -> void:
	var origin := Vector3(key.x * 50.0 + 25.0, 0, key.y * 50.0 + 25.0)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _tree_mesh()
	many.instance_count = trees.size()
	var afar := MultiMesh.new() # simpler ones
	afar.transform_format = MultiMesh.TRANSFORM_3D
	afar.mesh = _far_tree_mesh()
	afar.instance_count = trees.size()
	var body := StaticBody3D.new()
	body.position = origin
	for i in trees.size():
		var tree: Dictionary = trees[i]
		var at := Vector3(tree.at.x, 0, tree.at.y) - origin
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, tree.at.x * 3.7).scaled(Vector3.ONE * tree.height), at))
		afar.set_instance_transform(i, many.get_instance_transform(i))
		var size := roundi(tree.height)
		if not _trunks.has(size):
			var shape := CylinderShape3D.new()
			shape.radius = 0.035 * size
			shape.height = 4.0
			_trunks[size] = shape
		var id := body.create_shape_owner(body)
		body.shape_owner_set_transform(id, Transform3D(Basis(), at + Vector3(0, 2, 0)))
		body.shape_owner_add_shape(id, _trunks[size])
		_stands[tree.number] = [many, i, body, id, afar]
	add_child(body)
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = many
	instance.visibility_range_end = Config.TREES_CLOSE
	body.add_child(instance)
	var far := MultiMeshInstance3D.new()
	far.multimesh = afar
	far.visibility_range_begin = Config.TREES_CLOSE
	body.add_child(far)


func _lamps(_plan: TownPlan) -> void:
	if plan.lamps.is_empty():
		return
	var body := StaticBody3D.new()
	add_child(body)
	for at in plan.lamps:
		var foot := Vector3(at.x, 0, at.y)
		var post := Models.put(self, "lamp", Transform3D(Basis(Vector3.UP, at.x), foot), {"snow": 1.0})
		post.set_surface_override_material(1, _bulb)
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
	_note_solids(body)
	set_lamps((get_parent() as OpenWorld).lamp_power())


func _car(car: Dictionary) -> void:
	var body := Breakable.new("car", Vector3(1.75, 1.5, 4.2))
	body.transform = Transform3D(Basis(Vector3.UP, car.turn), Vector3(car.at.x, 0, car.at.y))
	car_shape(body.kit, [Color(0.32, 0.38, 0.44), Color(0.5, 0.48, 0.42), Color(0.24, 0.33, 0.3), Color(0.55, 0.57, 0.6)][car.color], false)
	body.finish()
	if car.seed % 3 == 0: # someone meant to come back for this one
		body._model.free()
		body._model = Models.put(body, "covered_car", Transform3D(Basis(Vector3.UP, PI if car.seed % 2 else 0.0), Vector3.ZERO), {"snow": 1.0, "color_left": 0.6})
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
	var paint := Paints.lacquer(color)
	var dark := Paints.plain(Color(0.035, 0.037, 0.04), 0.6)
	var steel := Paints.plain(Color(0.5, 0.51, 0.53), 0.3)
	var down := -0.24 if stripped else 0.0
	# From front to back: z, half width, height of the edge under the windows
	var hull: Array[PackedVector3Array] = []
	for part: Array in [[-2.12, 0.66, 0.46, 0.66], [-2.1, 0.74, 0.4, 0.72], [-2.0, 0.81, 0.34, 0.8], [-1.6, 0.86, 0.32, 0.87], [-0.95, 0.87, 0.3, 0.93], [-0.3, 0.88, 0.3, 0.95], [0.8, 0.88, 0.3, 0.96], [1.5, 0.87, 0.31, 0.97], [1.95, 0.82, 0.34, 0.95], [2.09, 0.76, 0.4, 0.9], [2.13, 0.68, 0.58, 0.8]]:
		var w: float = part[1]
		var low: float = part[2] + down
		var top: float = part[3] + down
		var tall := top - low
		var half := [Vector2(0.0, low), Vector2(w * 0.86, low), Vector2(w * 0.97, low + tall * 0.12), Vector2(w, low + tall * 0.4), Vector2(w * 0.985, low + tall * 0.72), Vector2(w * 0.94, top - 0.05), Vector2(w * 0.86, top), Vector2(w * 0.45, top + 0.025), Vector2(0.0, top + 0.035)]
		var row := PackedVector3Array()
		for spot: Vector2 in half:
			row.append(Vector3(spot.x, spot.y, part[0]))
		for i in range(half.size() - 2, -1, -1):
			row.append(Vector3(-half[i].x, half[i].y, part[0]))
		hull.append(row)
	kit.skin(hull, paint)
	for end: Array in [[hull[-1], 0.012], [hull[0], -0.012]]: # nose and tail are closed
		var middle := PackedVector3Array()
		for spot: Vector3 in end[0]:
			middle.append(Vector3(spot.x * 0.6, (end[0][0].y + end[0][8].y) / 2, spot.z + end[1]))
		var closes: Array[PackedVector3Array] = [end[0], middle]
		kit.skin(closes, paint, end[1] < 0)
	# Windows all around, and posts and a roof over them
	var cabin: Array[PackedVector3Array] = []
	for level: Array in [[0.93, 0.8, -0.95, 1.72], [1.15, 0.75, -0.62, 1.52], [1.36, 0.67, -0.3, 1.28], [1.43, 0.6, -0.12, 1.12]]:
		cabin.append(_loop(level[1], level[2], level[3], level[0] + down))
	if not stripped:
		kit.skin(cabin, Paints.plain(Color(0.05, 0.06, 0.075), 0.08), true)
	else:
		kit.round_box(Vector3(0, 1.0 + down, 0.35), Vector3(1.4, 0.1, 2.2), 0.04, dark)
	var roof: Array[PackedVector3Array] = []
	for level: Array in [[1.34, 0.68, -0.33, 1.31], [1.41, 0.655, -0.24, 1.25], [1.455, 0.58, -0.1, 1.1], [1.475, 0.35, 0.2, 0.8], [1.48, 0.01, 0.49, 0.51]]:
		roof.append(_loop(level[1], level[2], level[3], level[0] + down))
	kit.skin(roof, paint, true)
	for side: float in [-1.0, 1.0]:
		for post: Array in [[-0.91, 0.76, -0.2, 0.62], [0.42, 0.8, 0.44, 0.67], [1.68, 0.76, 1.21, 0.62]]:
			var foot := Vector3(side * post[1], 0.94 + down, post[0])
			var head := Vector3(side * post[3], 1.4 + down, post[2])
			kit.round_box((foot + head) / 2, Vector3(0.05, foot.distance_to(head), 0.08), 0.02, paint, Basis(Quaternion(Vector3.UP, (head - foot).normalized())))
		for z: float in [-0.52, 0.45, 1.38]: # the gaps around the doors
			kit.box(Vector3(side * 0.875, 0.66 + down, z), Vector3(0.012, 0.52, 0.012), dark)
		if stripped:
			kit.round_box(Vector3(side * 0.8, 0.64 + down, 0.0), Vector3(0.18, 0.5, 1.8), 0.05, dark)
			continue
		for z: float in [0.3, 1.2]:
			kit.round_box(Vector3(side * 0.885, 0.82, z), Vector3(0.025, 0.03, 0.16), 0.01, steel)
		kit.round_box(Vector3(side * 0.92, 1.0, -0.62), Vector3(0.18, 0.12, 0.08), 0.035, paint)
		kit.round_box(Vector3(side * 0.6, 0.67, -2.08), Vector3(0.3, 0.13, 0.1), 0.04, Paints.plain(Color(0.75, 0.78, 0.8), 0.1))
		kit.round_box(Vector3(side * 0.6, 0.78, 2.07), Vector3(0.28, 0.14, 0.1), 0.04, Paints.plain(Color(0.3, 0.03, 0.03), 0.15))
	if stripped:
		kit.round_box(Vector3(0, 0.95 + down, -1.45), Vector3(1.35, 0.06, 0.95), 0.02, dark)
	else:
		kit.round_box(Vector3(0, 0.64, -2.1), Vector3(0.82, 0.13, 0.06), 0.02, dark) # grille
		for z: float in [-2.12, 2.12]:
			kit.round_box(Vector3(0, 0.43, z), Vector3(1.6, 0.17, 0.14), 0.06, dark)
		kit.round_box(Vector3(0, 0.62, 2.14), Vector3(0.5, 0.12, 0.02), 0.01, Paints.plain(Color(0.7, 0.7, 0.66)))
		for x: float in [-0.8, 0.8]:
			for z: float in [-1.35, 1.32]:
				_wheel(kit, Vector3(x, 0.33, z), signf(x), dark, steel)
	# Snow on the roof, the hood and the trunk
	kit.add(_drift(), Transform3D(Basis.from_scale(Vector3(1.24, 0.22, 1.5)), Vector3(0, 1.47 + down, 0.5)), Paints.snow())
	if not stripped:
		kit.add(_drift(), Transform3D(Basis.from_scale(Vector3(1.6, 0.2, 1.25)), Vector3(0, 0.92, -1.4)), Paints.snow())
		kit.add(_drift(), Transform3D(Basis.from_scale(Vector3(1.45, 0.16, 0.5)), Vector3(0, 0.97, 1.86)), Paints.snow())


static func _drift() -> SphereMesh:
	var drift := SphereMesh.new()
	drift.radial_segments = 24
	drift.rings = 10
	return drift


## A flat loop with round corners, for the windows and the roof of a car
static func _loop(wide: float, front: float, back: float, high: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var r := minf(0.16, minf(wide, (back - front) / 2) * 0.9)
	for corner: Array in [[1, 1, 0.0], [-1, 1, 0.5], [-1, -1, 1.0], [1, -1, 1.5]]:
		var middle := Vector2(corner[0] * (wide - r), (back - r) if corner[1] > 0 else (front + r))
		for i in 4:
			var way := Vector2.from_angle((corner[2] + i / 6.0) * PI)
			out.append(Vector3(middle.x + way.x * r, high, middle.y + way.y * r))
	out.append(out[0])
	return out


static func _wheel(kit: MeshKit, at: Vector3, side: float, dark: Material, steel: Material) -> void:
	var lie := Basis(Vector3.BACK, PI / 2)
	var arch := CylinderMesh.new()
	arch.top_radius = 0.41
	arch.bottom_radius = 0.41
	arch.height = 0.17
	arch.radial_segments = 24
	arch.rings = 1
	kit.add(arch, Transform3D(lie, at + Vector3(-side * 0.005, 0.03, 0)), dark)
	var tire := TorusMesh.new()
	tire.inner_radius = 0.17
	tire.outer_radius = 0.335
	tire.rings = 26
	tire.ring_segments = 10
	kit.add(tire, Transform3D(lie * Basis.from_scale(Vector3(1, 1.25, 1)), at + Vector3(side * 0.02, 0, 0)), Paints.plain(Color(0.06, 0.06, 0.065)))
	var hub := arch.duplicate() as CylinderMesh
	hub.top_radius = 0.2
	hub.bottom_radius = 0.2
	hub.height = 0.2
	kit.add(hub, Transform3D(lie, at), steel)
	for i in 5:
		kit.box(at + Vector3(side * 0.1, 0, 0), Vector3(0.02, 0.05, 0.34), dark, Basis(Vector3.RIGHT, i * PI / 5))


## Boulders with snow on them
func _rocks(some: Array) -> void:
	for one: Dictionary in some:
		var size: float = one.size
		var rock := Breakable.new("rock", Vector3(1.5, 1.0, 1.2) * size)
		rock.iron = one.iron
		rock.transform = Transform3D(Basis(Vector3.UP, one.turn), Vector3(one.at.x, 0, one.at.y))
		rock.kit = null
		var flat := int(one.turn * 10) % 2 == 0
		var big := size * (Vector3(5.4, 8.4, 8.0) if flat else Vector3(11.5, 34.0, 18.0))
		rock._model = Models.put(rock, "rock_a" if flat else "rock_b", Transform3D(Basis.from_scale(big), Vector3(0, -0.06, 0) * size), {"snow": 1.0, "color_left": 0.25, "rust": 1.0 if one.iron else 0.0})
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
	var stone := Paints.photo("stones", Color(0.45, 0.46, 0.48))
	var wood := Paints.photo("planks", Color(0.38, 0.28, 0.2))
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
				var bark := Paints.photo("planks", Color(0.4, 0.3, 0.22))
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
				kit.add(bale, Transform3D(turn, at + Vector3(0, 0.72, 0)), Paints.photo("planks", Color(0.62, 0.52, 0.32)))
				kit.box(at + Vector3(0, 1.45, 0), Vector3(0.8, 0.12, 1.1), Paints.snow(), Basis(Vector3.UP, one.size))
				MeshKit.solid(body, at + Vector3(0, 0.7, 0), Vector3(1.3, 1.4, 1.3), Basis(Vector3.UP, one.size))
			"fence":
				var wood := Paints.photo("planks", Color(0.36, 0.28, 0.21))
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
