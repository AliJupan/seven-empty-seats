class_name Horde
extends Node3D
## How many zombies there are and where they come from. More come every day,
## out of the forest at dusk.

var player: Player
var grid: TownGrid
var plan: TownPlan
var killed := 0
var _grown_on := 1 # the last day on which more came


func start() -> void:
	for i in Config.zombies_on(1):
		var at := _in_house() if randf() < Config.ZOMBIES_INSIDE else _outside()
		if at != Vector3.INF:
			add(at)


func update(clock: DayClock) -> void:
	if clock.day < _grown_on or clock.hour < Config.SUNSET:
		return
	_grown_on = clock.day + 1
	for i in maxi(0, Config.zombies_on(clock.day + 1) - alive()):
		var zombie := add(_from_forest())
		# They walk into town rather than stand among the trees.
		zombie.hear(_outside(), 10000.0)


func alive() -> int:
	return get_tree().get_node_count_in_group("zombies")


func add(at: Vector3) -> Zombie:
	var zombie := Zombie.new()
	zombie.player = player
	zombie.grid = grid
	zombie.position = at + Vector3.UP * 0.05
	add_child(zombie)
	return zombie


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
