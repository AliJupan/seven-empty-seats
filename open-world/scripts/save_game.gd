class_name SaveGame
## One saved game, as text in one file. It holds everything that has changed
## since the world was built from its number.

## Raise it when old saves no longer fit, such as when towns are laid out
## differently. An old save is then put aside.
const FORMAT := 3

static var path := "user://saved_game.json"


static func make(main: Node3D) -> Dictionary:
	return {
		"format": FORMAT,
		"clock": main.clock.to_dict(),
		"paid_until": main.paid_until,
		"player": main.player.to_dict(),
		"horde": main.horde.to_dict(),
		"weather": main.weather.to_dict(),
		"radio": main.radio.to_dict(),
		"events": main.events.to_dict(),
		"tracks": main.tracks.to_dict(),
		"world": main.world.to_dict(),
	}


## Before anything of the world is built. It then builds itself as it was.
static func restore(main: Node3D, data: Dictionary) -> void:
	main.clock.from_dict(data.clock)
	main.paid_until = int(data.paid_until)
	main.world.from_dict(data.world)
	main.player.from_dict(data.player)
	main.horde.from_dict(data.horde)
	if data.has("weather"):
		main.weather.from_dict(data.weather)
		main.tracks.from_dict(data.tracks)
	if data.has("radio"):
		main.radio.from_dict(data.radio)
	if data.has("events"):
		main.events.from_dict(data.events)
	else:
		main.events.start_late()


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
