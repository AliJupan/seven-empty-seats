class_name Ladder
extends Node3D
## One end of the ladder between two floors.

var room := Rect2()
var up := false # leads up from here
var _far := Vector3.ZERO # the other end, seen from the house


func _init(inside: Rect2, other_end: Vector3, leads_up: bool) -> void:
	room = inside
	_far = other_end
	up = leads_up
	add_to_group("usable")
	add_to_group("ladders")


func middle() -> Vector3:
	return global_position + Vector3.UP


func other_end() -> Vector3:
	return (get_parent() as Node3D).global_transform * _far


func can_use(player: Player) -> bool:
	return room.has_point(Vector2(player.global_position.x, player.global_position.z)) and absf(player.global_position.y - global_position.y) < 1.5


func prompt(_player: Player) -> String:
	return "Hold E: climb up" if up else "Hold E: climb down"


func time() -> float:
	return Config.LADDER_TIME


func use(player: Player) -> void:
	player.global_position = other_end()
	player.velocity = Vector3.ZERO
	Sounds.play_at(self, middle(), "door")
	Noises.make(get_tree(), player.global_position, Config.NOISE_DOOR * player.hands())
