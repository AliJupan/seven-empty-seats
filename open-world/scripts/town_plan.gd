class_name TownPlan
extends RefCounted
## Where everything in one area stands: a town, village, farm, lake or forest.
## The same numbers always give the same area.
## Only numbers in here. TownBuilder makes the 3D world from it.

var seed_number := 0
var kind := "town"
var origin := Vector2.ZERO # its middle in the world
var blocks := 0 # of houses, on each side
var half := 0.0 # from the middle to the outermost street
var extras: Array[Dictionary] = [] # kind, at, size
var houses: Array[Dictionary] = [] # at, size, turn, storeys, color, windows
var trees: Array[Dictionary] = [] # at, height
var rocks: Array[Dictionary] = [] # at, size, turn, iron
var jeep := {} # at, turn: a car that can run again
var landmark := {} # kind, at, turn, seed
var lamps: Array[Vector2] = []
var cars: Array[Dictionary] = [] # at, turn, color
var roads: Array[Rect2] = []
var square := Rect2()


func _init(number: int, what := "town", tile := Vector2i.ZERO, exits: Array[Vector2i] = [], rare := "") -> void:
	seed_number = number
	kind = what
	blocks = {"town": Config.BLOCKS, "village": 2}.get(kind, 0)
	half = Config.BLOCK * blocks / 2.0
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_number
	if blocks > 0:
		_lay_roads()
	_lay_country_roads(exits)
	if blocks > 0:
		_place_houses(dice)
		_open_places(dice)
		_place_cars(dice)
	else:
		_place_lonely(dice)
	_place_trees(dice)
	_place_rocks()
	if blocks > 0:
		_place_jeep()
	if Config.BIG_PLACES.has(rare):
		_place_big(rare)
	elif rare != "":
		_place_landmark(rare)
	_move(Vector2(tile) * Config.TILE)


## The crossing with the smallest coordinates
func corner() -> Vector2:
	return origin - Vector2(half, half)


## Some houses are shops and the like. They have one floor and are large.
func _open_places(dice: RandomNumberGenerator) -> void:
	var uses: Array[String] = []
	if kind == "town":
		uses = Config.TOWN_PLACES.duplicate()
	elif dice.randf() < Config.VILLAGE_PLACE:
		uses.append("market" if dice.randf() < 0.5 else "pharmacy")
	for use in uses:
		for tries in 50:
			var house: Dictionary = houses[dice.randi() % houses.size()]
			if house.has("use") or house.at.distance_to(start()) < Config.PLACES_AWAY and kind == "town":
				continue
			_turn_into(house, use)
			break


func _turn_into(house: Dictionary, use: String) -> void:
	house.use = use
	house.storeys = 1
	house.size = Vector2(11, 9)


## Everything was laid out around zero. Now it goes to its place in the world.
func _move(to: Vector2) -> void:
	origin = to
	if to == Vector2.ZERO:
		return
	for list: Array in [houses, trees, cars, extras, rocks]:
		for thing: Dictionary in list:
			thing.at += to
	if not landmark.is_empty():
		landmark.at += to
	if not jeep.is_empty():
		jeep.at += to
	for i in lamps.size():
		lamps[i] += to
	for i in roads.size():
		roads[i].position += to
	if square.has_area():
		square.position += to


## From the outermost street, or the middle, to the edge of the area
func _lay_country_roads(exits: Array[Vector2i]) -> void:
	var wide := Config.ROAD
	var end := Config.TILE / 2
	for way in exits:
		var from := Vector2(way) * (half + wide / 2 if blocks > 0 else -wide / 2)
		var to := Vector2(way) * end
		var aside := Vector2(absi(way.y), absi(way.x)) * wide / 2
		roads.append(Rect2(from.min(to) - aside, (to - from).abs() + aside * 2))


## Farms, huts in the forest and by the lake
func _place_lonely(dice: RandomNumberGenerator) -> void:
	var corners: Array[Vector2] = [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]
	var first := dice.randi() % 4
	var many := {"farm": 2, "lake": 1}.get(kind, 1 if dice.randf() < Config.HUT_CHANCE else 0) as int
	for i in many:
		var side := corners[(first + i) % 4]
		houses.append({
			"at": side * Vector2(dice.randf_range(14, 20), dice.randf_range(12, 17)),
			"size": Vector2(dice.randf_range(8, 11), dice.randf_range(7, 9)),
			"turn": 0.0 if side.y < 0 else PI, # towards the road
			"storeys": 2 if kind == "farm" and i == 0 else 1,
			"color": dice.randi() % 5,
			"seed": dice.randi(),
		})
	if kind == "forest" and many > 0 and dice.randf() < Config.SAWMILL_CHANCE:
		_turn_into(houses[0], "sawmill")
		for i in 2:
			extras.append({"kind": "logs", "at": houses[0].at + corners[first] * Vector2(i * 8.0, 10.0), "size": 0.0})
	var free := corners[(first + 2) % 4]
	if kind == "lake":
		extras.append({"kind": "lake", "at": free * 62.0, "size": 48.0})
	elif kind == "farm":
		var middle := free * Vector2(42, 36)
		var gate := signf(free.x)
		for y: float in [-24.0, 24.0]:
			extras.append({"kind": "fence", "at": middle + Vector2(0, y), "size": 60.0})
		extras.append({"kind": "fence", "at": middle + Vector2(gate * 30, 0), "size": -48.0})
		for i in 9:
			extras.append({"kind": "hay", "at": middle + Vector2(dice.randf_range(-24, 24), dice.randf_range(-18, 18)), "size": dice.randf() * PI})
	if not roads.is_empty() and dice.randf() < 0.6:
		var road: Rect2 = roads[dice.randi() % roads.size()]
		var upright := road.size.y > road.size.x
		var at := road.get_center() + (Vector2(2.3, dice.randf_range(-30, 30)) if upright else Vector2(dice.randf_range(-30, 30), 2.3))
		cars.append({"at": at, "turn": (0.0 if upright else PI / 2) + dice.randf_range(-0.4, 0.4), "color": dice.randi() % 4, "seed": dice.randi()})


## Where a new game starts: on the street beside the square
func start() -> Vector2:
	return Vector2(0.0, 6.0)


## The point just in front of a house's door
static func doorstep(house: Dictionary) -> Vector2:
	var out := Vector2(0, house.size.y / 2.0 + 1.0)
	return house.at + out.rotated(-house.turn)


## The number of the house at a point, or -1
func house_at(at: Vector2) -> int:
	for i in houses.size():
		if room_of(houses[i]).has_point(at):
			return i
	return -1


static func room_of(house: Dictionary) -> Rect2:
	return Rect2(house.at - house.size / 2, house.size)


func _lay_roads() -> void:
	var wide := Config.ROAD
	for i in blocks + 1:
		var middle := i * Config.BLOCK - half
		roads.append(Rect2(middle - wide / 2, -half - wide / 2, wide, half * 2 + wide))
		roads.append(Rect2(-half - wide / 2, middle - wide / 2, half * 2 + wide, wide))
		for j in blocks:
			var along := (j + 0.5) * Config.BLOCK - half
			if (i + j) % 2 == 0:
				lamps.append(Vector2(middle + wide / 2 + 0.6, along))
			else:
				lamps.append(Vector2(along, middle + wide / 2 + 0.6))


func _place_houses(dice: RandomNumberGenerator) -> void:
	for bx in blocks:
		for bz in blocks:
			var middle := Vector2(bx + 0.5, bz + 0.5) * Config.BLOCK - Vector2(half, half)
			if kind == "town" and bx == blocks / 2 and bz == blocks / 2:
				var side := Config.BLOCK - Config.ROAD
				square = Rect2(middle - Vector2(side, side) / 2, Vector2(side, side))
				continue
			for lot in 4:
				if dice.randf() > Config.HOUSE_CHANCE:
					continue
				var side := Vector2(-1 if lot % 2 == 0 else 1, -1 if lot < 2 else 1)
				houses.append({
					"at": middle + side * Config.LOT / 2 + Vector2(dice.randf_range(-1, 1), dice.randf_range(-1, 1)),
					"size": Vector2(dice.randf_range(8, 11), dice.randf_range(7, 9)),
					# The door looks at the nearer street.
					"turn": 0.0 if side.y > 0 else PI,
					"storeys": 2 if dice.randf() < 0.3 else 1,
					"color": dice.randi() % 5,
					"seed": dice.randi(),
				})


func _place_cars(dice: RandomNumberGenerator) -> void:
	for i in blocks * blocks:
		var line := dice.randi_range(0, blocks) * Config.BLOCK - half
		var along := dice.randf_range(-half, half)
		var aside := 2.3 if dice.randf() < 0.5 else -2.3
		var upright := dice.randf() < 0.5
		var at := Vector2(line + aside, along) if upright else Vector2(along, line + aside)
		if at.distance_to(start()) < 10.0 or cars.any(func(c: Dictionary) -> bool: return c.at.distance_to(at) < 9.0):
			continue
		cars.append({"at": at, "turn": (0.0 if upright else PI / 2) + dice.randf_range(-0.25, 0.25), "color": dice.randi() % 4, "seed": dice.randi()})


func _place_trees(dice: RandomNumberGenerator) -> void:
	var tries := 0
	var wanted := Config.YARD_TREES * blocks * blocks / 16
	while wanted > 0 and tries < 5000:
		tries += 1
		var at := Vector2(dice.randf_range(-half, half), dice.randf_range(-half, half))
		if is_free(at, 1.6):
			trees.append({"at": at, "height": dice.randf_range(4, 8)})
			wanted -= 1
	var end := Config.TILE / 2
	for i in Config.TREES[kind]:
		var at: Vector2
		if blocks > 0:
			# The forest around the houses is thin at first and then closes up.
			var away := half + 12.0 + pow(dice.randf(), 0.7) * (end - half - 12.0)
			var along := dice.randf_range(-away, away)
			at = [Vector2(along, -away), Vector2(along, away), Vector2(-away, along), Vector2(away, along)][i % 4]
		else:
			at = Vector2(dice.randf_range(-end, end), dice.randf_range(-end, end))
		if _is_open(at):
			trees.append({"at": at, "height": dice.randf_range(6, 13)})


## With dice of their own, so that everything else stays where it always was
func _place_rocks() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([seed_number, "rocks"])
	var end := Config.TILE / 2 - 3.0
	for i in Config.ROCKS[kind] * 2:
		if rocks.size() == Config.ROCKS[kind]:
			break
		var at := Vector2(dice.randf_range(-end, end), dice.randf_range(-end, end))
		if (blocks == 0 or maxf(absf(at.x), absf(at.y)) > half + 14.0) and _is_open(at):
			rocks.append({"at": at, "size": dice.randf_range(0.8, 1.3), "turn": dice.randf() * TAU, "iron": dice.randf() < Config.ROCK_IRON})


## By the side of a street, away from the other cars
func _place_jeep() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([seed_number, "jeep"])
	for i in 200:
		var line := dice.randi_range(0, blocks) * Config.BLOCK - half
		var along := (dice.randi_range(0, blocks - 1) + dice.randf_range(0.25, 0.75)) * Config.BLOCK - half
		var aside := 2.5 if dice.randf() < 0.5 else -2.5
		var upright := dice.randf() < 0.5
		var at := Vector2(line + aside, along) if upright else Vector2(along, line + aside)
		if at.distance_to(start()) > 30.0 and not cars.any(func(c: Dictionary) -> bool: return c.at.distance_to(at) < 9.0):
			jeep = {"at": at, "turn": (0.0 if upright else PI / 2) + dice.randf_range(-0.06, 0.06)}
			return


## In the widest clearing. Trees that stand there anyway are felled later.
func _place_landmark(what: String) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([seed_number, "landmark"])
	var best := Vector2.ZERO
	var widest := -1.0
	for i in 300:
		var at := Vector2(dice.randf_range(-105, 105), dice.randf_range(-105, 105))
		if not _is_open(at) or houses.any(func(house: Dictionary) -> bool: return house.at.distance_to(at) < 30.0) \
				or roads.any(func(road: Rect2) -> bool: return road.grow(14.0).has_point(at)) \
				or extras.any(func(one: Dictionary) -> bool: return one.at.distance_to(at) < (one.size + 12.0 if one.kind == "lake" else 40.0)):
			continue
		var clear := 12.0
		for list: Array in [trees, rocks]:
			for thing: Dictionary in list:
				clear = minf(clear, thing.at.distance_to(at) - (6.0 if list == rocks else 0.0))
		if clear > widest:
			widest = clear
			best = at
	landmark = {"kind": what, "at": best, "turn": dice.randf() * TAU, "seed": dice.randi()}


## A large place needs room. No trees or rocks grow there.
func _place_big(what: String) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([seed_number, "big"])
	var best := Vector2(75, 75)
	for i in 400:
		var at := Vector2(dice.randf_range(-110, 110), dice.randf_range(-110, 110))
		if houses.any(func(house: Dictionary) -> bool: return house.at.distance_to(at) < 34.0) \
				or roads.any(func(road: Rect2) -> bool: return road.grow(23.0).has_point(at)) \
				or extras.any(func(one: Dictionary) -> bool: return one.at.distance_to(at) < 32.0 + absf(one.size) / 2.0):
			continue
		best = at
		break
	landmark = {"kind": what, "at": best, "turn": dice.randi_range(0, 3) * PI / 2, "seed": dice.randi()}
	trees.assign(trees.filter(func(tree: Dictionary) -> bool: return tree.at.distance_to(best) > Config.BIG_ROOM))
	rocks.assign(rocks.filter(func(rock: Dictionary) -> bool: return rock.at.distance_to(best) > Config.BIG_ROOM))


## Room for a tree outside the towns
func _is_open(at: Vector2) -> bool:
	for road in roads:
		if road.grow(2.0).has_point(at):
			return false
	for house in houses:
		if house.at.distance_to(at) < 11.0:
			return false
	for one in extras:
		if one.kind == "lake" and one.at.distance_to(at) < one.size + 1.5:
			return false
		if one.kind == "logs" and one.at.distance_to(at) < 5.0:
			return false
		if one.kind == "fence" and absf(at.y - one.at.y) < 27.0 and absf(at.x - one.at.x) < 33.0:
			return false
	return true


## Whether nothing stands within `gap` meters
func is_free(at: Vector2, gap: float) -> bool:
	for road in roads:
		if road.grow(gap).has_point(at):
			return false
	for house in houses:
		var room := Rect2(house.at - house.size / 2, house.size).grow(gap + 0.6)
		if room.has_point(at) or doorstep(house).distance_to(at) < 3.5:
			return false
	return true
