class_name Trunk
extends Chest
## The back of a car, where things can be kept. The car saves it.


func _make() -> void:
	collision_layer = 0
	bag.most = Config.TRUNK_SIZE
	add_to_group("usable")


func middle() -> Vector3:
	return global_position + Vector3.UP * 1.0


func prompt(_player: Player) -> String:
	return "E: open the trunk"
