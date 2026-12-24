class_name TownPlan
extends RefCounted
## Where everything in the town stands. The same seed gives the same town.
## Only numbers in here. TownBuilder makes the 3D world from it.

var seed_number := 0
var houses: Array[Dictionary] = [] # at, size, turn, storeys, color, windows
var trees: Array[Dictionary] = [] # at, height
var lamps: Array[Vector2] = []
var cars: Array[Dictionary] = [] # at, turn, color
var roads: Array[Rect2] = []
var square := Rect2()


func _init(number: int) -> void:
	seed_number = number
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_number
	_lay_roads()
	_place_houses(dice)
	_place_cars(dice)
	_place_trees(dice)


static func half_town() -> float:
	return Config.BLOCK * Config.BLOCKS / 2.0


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
	var half := half_town()
	var wide := Config.ROAD
	for i in Config.BLOCKS + 1:
		var middle := i * Config.BLOCK - half
		roads.append(Rect2(middle - wide / 2, -half - wide / 2, wide, half * 2 + wide))
		roads.append(Rect2(-half - wide / 2, middle - wide / 2, half * 2 + wide, wide))
		for j in Config.BLOCKS:
			var along := (j + 0.5) * Config.BLOCK - half
			if (i + j) % 2 == 0:
				lamps.append(Vector2(middle + wide / 2 + 0.6, along))
			else:
				lamps.append(Vector2(along, middle + wide / 2 + 0.6))


func _place_houses(dice: RandomNumberGenerator) -> void:
	var half := half_town()
	for bx in Config.BLOCKS:
		for bz in Config.BLOCKS:
			var middle := Vector2(bx + 0.5, bz + 0.5) * Config.BLOCK - Vector2(half, half)
			if bx == Config.BLOCKS / 2 and bz == Config.BLOCKS / 2:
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
	var half := half_town()
	for i in 16:
		var line := dice.randi_range(0, Config.BLOCKS) * Config.BLOCK - half
		var along := dice.randf_range(-half, half)
		var aside := 2.3 if dice.randf() < 0.5 else -2.3
		var upright := dice.randf() < 0.5
		var at := Vector2(line + aside, along) if upright else Vector2(along, line + aside)
		if at.distance_to(start()) < 10.0 or cars.any(func(c: Dictionary) -> bool: return c.at.distance_to(at) < 9.0):
			continue
		cars.append({"at": at, "turn": (0.0 if upright else PI / 2) + dice.randf_range(-0.25, 0.25), "color": dice.randi() % 4, "seed": dice.randi()})


func _place_trees(dice: RandomNumberGenerator) -> void:
	var half := half_town()
	var tries := 0
	var wanted := Config.YARD_TREES
	while wanted > 0 and tries < 5000:
		tries += 1
		var at := Vector2(dice.randf_range(-half, half), dice.randf_range(-half, half))
		if is_free(at, 1.6):
			trees.append({"at": at, "height": dice.randf_range(4, 8)})
			wanted -= 1
	# The forest around the town is thin at first and then closes up.
	for i in Config.FOREST_TREES:
		var away := half + 12.0 + pow(dice.randf(), 0.7) * 70.0
		var along := dice.randf_range(-away, away)
		var at := [Vector2(along, -away), Vector2(along, away), Vector2(-away, along), Vector2(away, along)][i % 4] as Vector2
		trees.append({"at": at, "height": dice.randf_range(6, 13)})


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
