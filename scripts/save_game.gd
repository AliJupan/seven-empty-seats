class_name SaveGame
## One saved game, as text in one file. It holds everything that has changed
## since the town was built from its number.

## Raise it when old saves no longer fit, such as when towns are laid out
## differently. An old save is then put aside.
const FORMAT := 1

static var path := "user://saved_game.json"


static func make(main: Node3D) -> Dictionary:
	var tree := main.get_tree()
	return {
		"format": FORMAT,
		"town": main.plan.seed_number,
		"clock": main.clock.to_dict(),
		"paid_until": main.paid_until,
		"player": main.player.to_dict(),
		"horde": main.horde.to_dict(),
		"openings": main.town.openings.map(func(house: Array) -> Array:
			return house.map(func(opening: Opening) -> Dictionary: return opening.to_dict())),
		"stoves": main.town.stoves.map(func(stove: Stove) -> float: return stove.left),
		"spots": tree.get_nodes_in_group("spots").map(func(spot: SearchSpot) -> Dictionary: return spot.to_dict()),
		"chests": tree.get_nodes_in_group("chests").map(func(chest: Chest) -> Dictionary:
			return {"at": numbers(chest.position), "turn": chest.rotation.y, "holds": chest.bag.to_dict()}),
		"spikes": tree.get_nodes_in_group("spikes").map(func(trap: Spikes) -> Dictionary:
			return {"at": numbers(trap.position), "turn": trap.rotation.y, "left": trap.left}),
	}


## Into a town that was just built from the same number
static func restore(main: Node3D, data: Dictionary) -> void:
	main.clock.from_dict(data.clock)
	main.paid_until = int(data.paid_until)
	for house in data.openings.size():
		for i in data.openings[house].size():
			main.town.openings[house][i].from_dict(data.openings[house][i])
	for i in data.stoves.size():
		main.town.stoves[i].left = float(data.stoves[i])
	var spots := main.get_tree().get_nodes_in_group("spots")
	for i in data.spots.size():
		spots[i].from_dict(data.spots[i])
	main.player.from_dict(data.player)
	for one: Dictionary in data.chests:
		var chest := Chest.new()
		chest.bag.from_dict(one.holds)
		main.player.stand(chest, vector(one.at), one.turn)
	for one: Dictionary in data.spikes:
		var trap := Spikes.new()
		trap.player = main.player
		trap.left = int(one.left)
		main.player.stand(trap, vector(one.at), one.turn)
	main.horde.from_dict(data.horde)


## First beside the old file, so that a crash can't leave half a save.
static func write(data: Dictionary) -> bool:
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null:
		return false
	var whole := file.store_string(JSON.stringify(data, "", true, true))
	file.close()
	return whole and DirAccess.rename_absolute(path + ".new", path) == OK


## Empty when there is nothing to go on with
static func read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary and int(json.data.get("format", 0)) == FORMAT:
		return json.data
	DirAccess.rename_absolute(path, path + ".old")
	return {}


static func erase() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func numbers(at: Vector3) -> Array:
	return [at.x, at.y, at.z]


static func vector(from: Array) -> Vector3:
	return Vector3(from[0], from[1], from[2])
