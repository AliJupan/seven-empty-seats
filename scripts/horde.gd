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
	if int(state.get("grown", 0)) >= _dusks():
		return
	state.grown = _dusks()
	for i in Config.zombies_in(grid.kind_of(tile), _dusks()) - many:
		var at := _in_house(tile) if randf() < Config.ZOMBIES_INSIDE else _outside(tile)
		if at != Vector3.INF:
			add(at, -1, Config.sort_on(_dusks(), randf()))


## The survivor is far away. They are only numbers now.
func stow(tile: Vector2i) -> void:
	count_in(tile)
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
	_draw_to_light(clock, delta)
	for tile: Vector2i in grid.grids:
		var state := grid.state(tile)
		if int(state.get("grown", 0)) >= _dusks():
			continue
		state.grown = _dusks()
		for i in Config.zombies_in(grid.kind_of(tile), _dusks()) - _those_in(tile).size():
			var zombie := add(_from_forest(tile), -1, Config.sort_on(_dusks(), randf()))
			# They walk in rather than stand among the trees.
			var goal := _outside(tile)
			if goal != Vector3.INF:
				zombie.hear(goal, INF)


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


## How far away the fire in a house is seen
func glow_reach(place: TownBuilder, house: int, day: int) -> float:
	var all := place.openings[house]
	var open := all.filter(func(o: Opening) -> bool: return o.shines()).size()
	return lerpf(Config.GLOW_HIDDEN, Config.GLOW_OPEN, float(open) / all.size()) + day * Config.GLOW_MORE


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
	return {"warned_on": _warned_on, "glow": _glow}


func from_dict(data: Dictionary) -> void:
	_warned_on = int(data.warned_on)
	_glow = float(data.glow)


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
	return grid.is_free(at) and at.distance_to(player.global_position) > Config.ZOMBIE_CLEAR_START
