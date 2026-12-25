class_name Chest
extends StaticBody3D
## Keeps things at home.

var bag := Bag.new()


func _init() -> void:
	_make()


func _make() -> void:
	collision_layer = 8 # zombies step over it, so it can't block a way
	bag.most = Config.CHEST_SIZE
	add_to_group("usable")
	add_to_group("chests")
	var kit := MeshKit.new()
	var wood := Paints.photo("planks", Color(0.45, 0.32, 0.2))
	var iron := Paints.plain(Color(0.2, 0.2, 0.22), 0.4)
	kit.box(Vector3(0, 0.24, 0), Vector3(1.0, 0.48, 0.55), wood)
	kit.box(Vector3(0, 0.53, 0), Vector3(1.06, 0.1, 0.61), wood)
	for x: float in [-0.35, 0.35]:
		kit.box(Vector3(x, 0.3, 0), Vector3(0.07, 0.58, 0.63), iron)
	kit.place_in(self)
	MeshKit.solid(self, Vector3(0, 0.29, 0), Vector3(1.0, 0.58, 0.55))


func to_dict() -> Dictionary:
	return {"at": SaveGame.numbers(position), "turn": rotation.y, "holds": bag.to_dict()}


func from_dict(data: Dictionary) -> void:
	bag.from_dict(data.holds)


func middle() -> Vector3:
	return global_position + Vector3.UP * 0.5


func can_use(_player: Player) -> bool:
	return true


func prompt(_player: Player) -> String:
	return "E: open the chest"


func time() -> float:
	return 0.0


func use(player: Player) -> void:
	Sounds.play_at(self, middle(), "door")
	player.opens.emit(self)
