class_name Bed
extends Node3D
## Sleeping makes the night pass quickly.

var room := Rect2()


func _init(inside: Rect2) -> void:
	room = inside
	add_to_group("usable")
	add_to_group("beds")


func middle() -> Vector3:
	return global_position


func can_use(player: Player) -> bool:
	return room.has_point(Vector2(player.global_position.x, player.global_position.z)) and absf(player.global_position.y - global_position.y) < 1.6


func prompt(_player: Player) -> String:
	return "Hold E: sleep"


func time() -> float:
	return 0.8


func use(player: Player) -> void:
	player.lie_down(global_position, global_rotation.y)
