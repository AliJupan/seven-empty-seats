class_name Horde
extends Node3D
## How many zombies there are and where they come from. More come every day,
## out of the forest at dusk.

var player: Player
var grid: TownGrid
var plan: TownPlan
var town: TownBuilder
var killed := 0
var _glow := 0.0 # until light draws some again
var _warned_on := 0
var _grown_on := 1 # the last day on which more came


func start() -> void:
	for i in Config.zombies_on(1):
		var at := _in_house() if randf() < Config.ZOMBIES_INSIDE else _outside()
		if at != Vector3.INF:
			add(at)


func update(clock: DayClock, delta: float) -> void:
	_draw_to_light(clock, delta)
	if clock.day < _grown_on or clock.hour < Config.SUNSET:
		return
	_grown_on = clock.day + 1
	for i in maxi(0, Config.zombies_on(clock.day + 1) - alive()):
		var zombie := add(_from_forest())
		# They walk into town rather than stand among the trees.
		zombie.hear(_outside(), 10000.0)


## By night the light of a burning stove brings the nearest calm ones.
func _draw_to_light(clock: DayClock, delta: float) -> void:
	if not clock.is_night():
		return
	_glow -= delta
	if _glow > 0:
		return
	_glow = Config.GLOW_EVERY
	for i in town.stoves.size():
		if town.stoves[i].burns():
			var reach := glow_reach(i, clock.day)
			var at := Vector3(plan.houses[i].at.x, 0, plan.houses[i].at.y)
			if _call(at, reach, Config.GLOW_DRAWS + clock.day / 2) and _warned_on != clock.day and plan.house_at(Vector2(player.global_position.x, player.global_position.z)) == i:
				_warned_on = clock.day
				player.says.emit("The light of your fire draws them")


## How far away the fire in a house is seen
func glow_reach(house: int, day: int) -> float:
	var all := town.openings[house]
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


func add(at: Vector3, kind := -1) -> Zombie:
	var zombie := Zombie.new()
	if kind >= 0:
		zombie.kind = kind
	zombie.player = player
	zombie.grid = grid
	zombie.position = at + Vector3.UP * 0.05
	add_child(zombie)
	return zombie


func to_dict() -> Dictionary:
	return {
		"grown_on": _grown_on, "warned_on": _warned_on, "glow": _glow,
		"zombies": get_tree().get_nodes_in_group("zombies").map(func(z: Zombie) -> Dictionary: return z.to_dict()),
	}


func from_dict(data: Dictionary) -> void:
	_grown_on = int(data.grown_on)
	_warned_on = int(data.warned_on)
	_glow = float(data.glow)
	for one: Dictionary in data.zombies:
		var zombie := add(Vector3.ZERO, int(one.kind))
		zombie.global_position = SaveGame.vector(one.at)
		zombie.from_dict(one)


func _outside() -> Vector3:
	var half := TownPlan.half_town()
	for i in 200:
		var at := Vector3(randf_range(-half, half), 0, randf_range(-half, half))
		if _is_good(at) and not plan.houses.any(func(h: Dictionary) -> bool:
				return Rect2(h.at - h.size / 2, h.size).has_point(Vector2(at.x, at.z))):
			return at
	return Vector3.INF


func _in_house() -> Vector3:
	for i in 40:
		var house: Dictionary = plan.houses.pick_random()
		var at := Vector3(house.at.x + randf_range(-2, 2), 0.05, house.at.y + randf_range(-1.5, 1.5))
		if _is_good(at):
			return at
	return Vector3.INF


func _from_forest() -> Vector3:
	var far := TownPlan.half_town() + 25.0
	for i in 100:
		var along := randf_range(-far, far)
		var at := [Vector3(along, 0, -far), Vector3(along, 0, far), Vector3(-far, 0, along), Vector3(far, 0, along)].pick_random() as Vector3
		if _is_good(at):
			return at
	return Vector3(far, 0, far)


func _is_good(at: Vector3) -> bool:
	return grid.is_free(at) and at.distance_to(player.global_position) > Config.ZOMBIE_CLEAR_START
