class_name Horde
extends Node3D
## How many zombies there are and where they come from. Every area has its
## own, which only walk about while the survivor is near. More come every day,
## out of the forest at dusk.

var player: Player
var grid: OpenWorld
var clock: DayClock
var _glow := 0.0 # until light draws some again
var _warned_on := 0
var packs: Array[Pack] = []
var big_one := false # the horde is here. No other group comes then
var next_group := randf_range(Config.GROUP_FIRST, Config.GROUP_FIRST + 1.0) * Weather.day_long()


## An area comes to life: those who were there, or new ones, and more when
## days have gone by.
func populate(tile: Vector2i) -> void:
	var state := grid.state(tile)
	var many := 0
	for one: Dictionary in state.get("zombies", []):
		var zombie := add(Vector3.ZERO, int(one.kind), one.get("sort", "plain"))
		zombie.global_position = SaveGame.vector(one.at)
		zombie.from_dict(one)
		many += 1
	state.erase("zombies")
	_bring_game(tile)
	_bring_wolves(tile)
	if int(state.get("grown", 0)) >= _dusks():
		return
	var fresh := not state.has("grown")
	state.grown = _dusks()
	if fresh:
		many += _add_guests(tile)
	for i in Config.zombies_in(grid.kind_of(tile), _dusks()) - many:
		var at := _in_house(tile) if randf() < Config.ZOMBIES_INSIDE else _outside(tile)
		if at != Vector3.INF:
			add(at, -1, "lurker" if _is_snow(at) and Config.lurks_on(_dusks(), randf()) else Config.sort_on(_dusks(), randf()))


## Where one can lie hidden: outside, and not on a road
func _is_snow(at: Vector3) -> bool:
	var plan: TownPlan = grid.places[OpenWorld.tile_of(at)].plan
	return grid.home_at(at).is_empty() and not plan.square.has_point(Vector2(at.x, at.z)) \
		and not plan.roads.any(func(road: Rect2) -> bool: return road.grow(1.0).has_point(Vector2(at.x, at.z)))


## Deer and hares, without those hunted in the last days
func _bring_game(tile: Vector2i) -> void:
	var state := grid.state(tile)
	if state.has("hunted") and clock.total() - float(state.hunted_at) > Config.GAME_BACK * Weather.day_long():
		state.erase("hunted")
	var gone := int(state.get("hunted", 0))
	var game: Dictionary = Config.GAME.get(grid.kind_of(tile), {})
	for kind: String in game:
		for i: int in game[kind]:
			if gone > 0:
				gone -= 1
				continue
			var at := _outside(tile)
			if at == Vector3.INF:
				continue
			var animal := Animal.new(kind)
			animal.grid = grid
			animal.home = tile
			animal.position = at
			add_child(animal)


## A pack, without those that died in the last days
func _bring_wolves(tile: Vector2i) -> void:
	if not grid.has_wolves(tile) or packs.any(func(pack: Pack) -> bool: return not pack.wolves.is_empty() and is_instance_valid(pack.wolves[0]) and pack.wolves[0].home == tile):
		return
	var state := grid.state(tile)
	if state.has("wolves_gone") and clock.total() - float(state.wolves_at) > Config.WOLVES_BACK * Weather.day_long():
		state.erase("wolves_gone")
	var many := Config.pack_on(clock.day) - int(state.get("wolves_gone", 0))
	var den := _outside(tile)
	for i in 20: # not right beside the survivor
		if den.distance_to(player.global_position) > Config.WOLF_SMELLS_NIGHT + 10.0:
			break
		den = _outside(tile)
	if many > 0 and den != Vector3.INF:
		add_pack(den, many, tile)


func add_pack(den: Vector3, many: int, tile: Vector2i) -> Pack:
	var pack := Pack.new(self, den)
	for i in many:
		var wolf := Wolf.new()
		wolf.grid = grid
		wolf.home = tile
		var at := den + Vector3(3, 0, 0).rotated(Vector3.UP, i * 2.4)
		wolf.position = at if grid.is_free(at) and grid.home_at(at).is_empty() else den
		pack.add(wolf)
		add_child(wolf)
	packs.append(pack)
	return pack


## Shops and the like are never empty when you first come there.
func _add_guests(tile: Vector2i) -> int:
	var many := 0
	for house in grid.places[tile].plan.houses:
		for i: int in Config.GUESTS.get(house.get("use", ""), 0):
			for tries in 30:
				var at := Vector3(house.at.x + randf_range(-4.5, 4.5), 0.05, house.at.y + randf_range(-3.5, 3.5))
				if _is_good(at):
					add(at, -1, Config.sort_on(_dusks(), randf()))
					many += 1
					break
	var rare: Dictionary = grid.places[tile].plan.landmark
	var first: Array = Config.BIG_GUARDS.get(rare.get("kind", ""), [])
	for i: int in Config.GUARDS.get(rare.get("kind", ""), 0):
		for tries in 30:
			var at := Vector3(rare.at.x, 0.05, rare.at.y) + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(3.0, 10.0)
			if rare.kind == "mine" and i < Config.MINERS: # down in the dark, the strongest beside the chest
				at = Transform3D(Basis(Vector3.UP, rare.turn), Vector3(rare.at.x, 0.05, rare.at.y)) * (Vector3(randf_range(-1.5, 1.5), 0, randf_range(-9.0, -6.0)) if i == 0 else Vector3(randf_range(-6.5, 6.5), 0, randf_range(-4.0, -0.8)))
			if _is_good(at):
				add(at, -1, first[i] if i < first.size() else Config.sort_on(_dusks() + Config.GUARDS_LATER, randf()))
				many += 1
				break
	return many


## The survivor is far away. They are only numbers now.
func stow(tile: Vector2i) -> void:
	count_in(tile)
	for animal: Animal in get_children().filter(func(node: Node) -> bool: return node is Animal and node.home == tile):
		animal.free()
	for zombie in _those_in(tile):
		zombie.free()


## Keeps those who are in an area among what has changed there
func count_in(tile: Vector2i) -> void:
	grid.state(tile).zombies = _those_in(tile).map(func(z: Zombie) -> Dictionary: return z.to_dict())


## Whoever ran out of the live areas stays where they are, and waits there.
func stow_strays() -> void:
	for zombie: Zombie in get_tree().get_nodes_in_group("zombies"):
		var tile := OpenWorld.tile_of(zombie.global_position)
		if grid.grids.has(tile) or zombie.global_position.distance_to(player.global_position) < 60.0:
			continue
		var state := grid.state(tile)
		if not state.has("zombies"):
			state.zombies = []
		state.zombies.append(zombie.to_dict())
		zombie.free()


func _those_in(tile: Vector2i) -> Array:
	return get_tree().get_nodes_in_group("zombies").filter(func(z: Zombie) -> bool: return OpenWorld.tile_of(z.global_position) == tile)


## On which day's number we are. The next day's comes at dusk.
func _dusks() -> int:
	return clock.day + (1 if clock.hour >= Config.SUNSET else 0)


func update(delta: float) -> void:
	packs.assign(packs.filter(func(pack: Pack) -> bool: return pack.update(delta)))
	_draw_to_light(clock, delta)
	if clock.total() > next_group and not Weather.calm and not big_one:
		if send_group() > 0:
			next_group = clock.total() + randf_range(Config.GROUP_PAUSE, Config.GROUP_PAUSE * 2) * Weather.day_long()
		else:
			next_group += 20.0 # no room for them at the moment
	for tile: Vector2i in grid.grids:
		var state := grid.state(tile)
		if int(state.get("grown", 0)) >= _dusks():
			continue
		state.grown = _dusks()
		_bring_wolves(tile)
		for i in Config.zombies_in(grid.kind_of(tile), _dusks()) - _those_in(tile).size():
			var hidden := _outside(tile) if Config.lurks_on(_dusks(), randf()) else Vector3.INF
			if hidden != Vector3.INF and _is_snow(hidden):
				add(hidden, -1, "lurker")
				continue
			var zombie := add(_from_forest(tile), -1, Config.sort_on(_dusks(), randf()))
			# They walk in rather than stand among the trees.
			var goal := _outside(tile)
			if goal != Vector3.INF:
				zombie.hear(goal, INF)


## A group comes out of the distance, passes close by and goes on. How many
func send_group() -> int:
	var here := player.global_position
	for i in 40:
		var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var from := here + way * Config.GROUP_FROM
		if not is_meadow(from):
			continue
		var near := here + way.rotated(Vector3.UP, PI / 2) * randf_range(Config.GROUP_NEAR, Config.GROUP_PASSES) * (1.0 if randf() < 0.5 else -1.0)
		if not is_meadow(near):
			continue
		var on := near - way * 130.0
		var many := mini(mini(Config.GROUP_SIZE + clock.day, Config.GROUP_MOST), Config.ZOMBIES_MOST + Config.GROUP_MOST - alive())
		var sent := 0
		for k in many * 3:
			var aside := Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))
			if sent == many or not is_meadow(from + aside):
				continue
			var goal := near + aside * 0.4
			add(from + aside, -1, Config.sort_on(clock.day, randf())).march(goal if is_meadow(goal) else near, [on + aside] as Array[Vector3])
			sent += 1
		if sent > 0:
			Sounds.play_at(player, from + Vector3.UP * 2, "crowd")
			var words := "Many of them are coming from the " + side_of(way)
			player.wake(words)
			player.says.emit(words)
		return sent
	return 0


## The point of the compass. North is up on the map, which is -z.
static func side_of(way: Vector3) -> String:
	var names := ["north", "northeast", "east", "southeast", "south", "southwest", "west", "northwest"]
	return names[posmod(roundi(atan2(way.x, -way.z) / (TAU / 8)), 8)]


## Outside, free, and in an area that is awake
func is_meadow(at: Vector3) -> bool:
	return grid.grids.has(OpenWorld.tile_of(at)) and grid.is_free(at) and grid.home_at(at).is_empty()


## Time that went by in sleep
func pass_time(delta: float) -> void:
	_draw_to_light(clock, delta)


## By night the light of a burning stove brings the nearest calm ones.
func _draw_to_light(now: DayClock, delta: float) -> void:
	if not now.is_night():
		return
	_glow -= delta
	if _glow > 0:
		return
	_glow = Config.GLOW_EVERY
	for fire: Campfire in get_tree().get_nodes_in_group("campfires"):
		if fire.burns() and _call(fire.global_position, campfire_reach(now.day, not grid.homestead.shines(fire.global_position)), Config.GLOW_DRAWS + now.day / 2) and _warned_on != now.day and fire.global_position.distance_to(player.global_position) < 20.0:
			_warned_on = now.day
			player.says.emit("The light of your fire draws them")
	for tile: Vector2i in grid.grids:
		var place: TownBuilder = grid.places[tile]
		for i in place.stoves.size():
			if not place.stoves[i].burns():
				continue
			var reach := glow_reach(place, i, now.day)
			var at := Vector3(place.plan.houses[i].at.x, 0, place.plan.houses[i].at.y)
			if _call(at, reach, Config.GLOW_DRAWS + now.day / 2) and _warned_on != now.day and grid.home_at(player.global_position) == [place, i]:
				_warned_on = now.day
				player.says.emit("The light of your fire draws them")


func campfire_reach(day: int, hidden := false) -> float:
	return ((Config.GLOW_HIDDEN if hidden else Config.GLOW_CAMPFIRE) + day * Config.GLOW_MORE) * lerpf(1.0, Config.STORM_HIDES, player.storm)


## How far away the fire in a house is seen
func glow_reach(place: TownBuilder, house: int, day: int) -> float:
	var all := place.openings[house]
	var open := all.filter(func(o: Opening) -> bool: return o.shines()).size()
	return (lerpf(Config.GLOW_HIDDEN, Config.GLOW_OPEN, float(open) / all.size()) + day * Config.GLOW_MORE) * lerpf(1.0, Config.STORM_HIDES, player.storm)


## True when anyone comes
func _call(at: Vector3, reach: float, most: int) -> bool:
	var calm := get_tree().get_nodes_in_group("zombies").filter(func(z: Zombie) -> bool:
		return z.state == Zombie.State.IDLE and z.global_position.distance_to(at) < reach)
	calm.sort_custom(func(a: Zombie, b: Zombie) -> bool:
		return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	for zombie: Zombie in calm.slice(0, most):
		zombie.hear(at, INF)
	return not calm.is_empty()


func alive() -> int:
	return get_tree().get_node_count_in_group("zombies")


func add(at: Vector3, kind := -1, sort := "plain") -> Zombie:
	var zombie := Zombie.new()
	if kind >= 0:
		zombie.kind = kind
	zombie.be(sort)
	zombie.player = player
	zombie.grid = grid
	zombie.position = at + Vector3.UP * 0.05
	add_child(zombie)
	return zombie


func to_dict() -> Dictionary:
	return {"warned_on": _warned_on, "glow": _glow, "next_group": next_group}


func from_dict(data: Dictionary) -> void:
	_warned_on = int(data.warned_on)
	_glow = float(data.glow)
	next_group = float(data.get("next_group", next_group))


## Among the houses, or around the middle where there are only few
func _outside(tile: Vector2i) -> Vector3:
	var half := maxf(grid.places[tile].plan.half, 70.0)
	for i in 200:
		var at := OpenWorld.middle_of(tile) + Vector3(randf_range(-half, half), 0, randf_range(-half, half))
		if _is_good(at) and grid.home_at(at).is_empty():
			return at
	return Vector3.INF


func _in_house(tile: Vector2i) -> Vector3:
	var houses: Array[Dictionary] = grid.places[tile].plan.houses
	for i in 40 if not houses.is_empty() else 0:
		var house: Dictionary = houses.pick_random()
		var at := Vector3(house.at.x + randf_range(-2, 2), 0.05, house.at.y + randf_range(-1.5, 1.5))
		if _is_good(at):
			return at
	return _outside(tile)


func _from_forest(tile: Vector2i) -> Vector3:
	var far := Config.TILE / 2 - 30.0
	for i in 100:
		var along := randf_range(-far, far)
		var at := OpenWorld.middle_of(tile) + ([Vector3(along, 0, -far), Vector3(along, 0, far), Vector3(-far, 0, along), Vector3(far, 0, along)].pick_random() as Vector3)
		if _is_good(at):
			return at
	return OpenWorld.middle_of(tile) + Vector3(far, 0, far)


func _is_good(at: Vector3) -> bool:
	return grid.is_free(at) and not grid.homestead.walled(at) and at.distance_to(player.global_position) > Config.ZOMBIE_CLEAR_START
