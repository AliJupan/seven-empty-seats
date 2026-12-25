class_name Secret
extends Node3D
## What one comes for to a place there is only one of: the freight car at the
## station, or the transmitter of the radio tower. It works once, takes a
## while, and wakes others.

var kind := ""
var used := false
var place: TownBuilder
var out := Vector3.ZERO # where those locked in come out, in the world
var _knock := 0.0
var _rings := 0.0


func _init(what: String) -> void:
	kind = what
	add_to_group("usable")


func middle() -> Vector3:
	return global_position


func can_use(_player: Player) -> bool:
	return not used


func prompt(player: Player) -> String:
	if kind == "freight":
		return "Hold E: break the freight car open\nSomething bangs against the door from inside"
	if player.bag.count("battery") == 0:
		return "The transmitter needs a car battery"
	return "Hold E: switch on the transmitter\nEveryone around will hear it"


func time() -> float:
	return Config.FREIGHT_TIME if kind == "freight" else Config.TOWER_TIME


func use(player: Player) -> void:
	if used or (kind == "transmitter" and not player.bag.take("battery")):
		return
	used = true
	place.unlock()
	if kind == "freight":
		Sounds.play_at(self, global_position, "timber")
		Noises.make(get_tree(), global_position, Config.NOISE_FREIGHT)
		player.says.emit("The door breaks. They come out!")
		for i in Config.FREIGHT_HOLDS:
			var zombie := player.tracks.world.horde.add(out + Vector3(i % 2 * 0.8 - 0.4, 0, 0).rotated(Vector3.UP, global_rotation.y), -1, "runner" if i % 2 else "plain")
			zombie._turn = global_rotation.y + PI
			zombie._enter(Zombie.State.DOWN, 0.6 + i * 0.9) # one after another
			zombie.target = player.global_position
			zombie._heard_late = true
		return
	_rings = Config.TOWER_RINGS
	var many := player.tracks.world.reveal(OpenWorld.tile_of(global_position), Config.TOWER_SHOWS)
	player.says.emit("The transmitter answers: %d rare places are on your map now" % many)


func _process(delta: float) -> void:
	if _rings > 0:
		_rings -= delta
		_knock -= delta
		if _knock <= 0:
			_knock = 1.3
			Sounds.play_at(self, global_position + Vector3.UP * 3.0, "alarm", 0.7)
			Noises.make(get_tree(), global_position, Config.NOISE_TOWER)
	elif kind == "freight" and not used:
		_knock -= delta
		if _knock <= 0:
			_knock = randf_range(2.5, 6.0)
			var camera := get_viewport().get_camera_3d()
			if camera and camera.global_position.distance_to(global_position) < 25.0:
				Sounds.play_at(self, global_position, "bash", 0.8)
