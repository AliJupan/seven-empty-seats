class_name Bunk
extends Bed
## A bed the survivor has built. It needs a roof over it.


func _init() -> void:
	super(Rect2())
	add_to_group("built")
	var kit := MeshKit.new()
	var wood := Paints.photo("planks", Color(0.42, 0.31, 0.2))
	kit.box(Vector3(0, 0.22, 0), Vector3(1.0, 0.1, 2.0), wood)
	for x: float in [-0.45, 0.45]:
		for z: float in [-0.93, 0.93]:
			kit.box(Vector3(x, 0.25, z), Vector3(0.1, 0.5, 0.1), wood)
	kit.box(Vector3(0, 0.33, 0.12), Vector3(0.94, 0.14, 1.7), Paints.plain(Color(0.45, 0.3, 0.28)))
	kit.box(Vector3(0, 0.36, -0.75), Vector3(0.7, 0.14, 0.36), Paints.plain(Color(0.78, 0.76, 0.72)))
	kit.place_in(self)
	var body := StaticBody3D.new()
	body.collision_layer = 8 # zombies step over it, so it can't block a way
	MeshKit.solid(body, Vector3(0, 0.22, 0), Vector3(1.0, 0.44, 2.0))
	add_child(body)


func middle() -> Vector3:
	return global_position + Vector3.UP * 0.5


func can_use(player: Player) -> bool:
	return absf(player.global_position.y - global_position.y) < 1.6


func use(player: Player) -> void:
	if not player.under_roof(global_position):
		player.says.emit("Without a roof over it you would freeze")
		return
	player.lie_down(global_position + Vector3.UP * 0.42, global_rotation.y)


func to_dict() -> Dictionary:
	return {"thing": "bed", "at": SaveGame.numbers(position), "turn": rotation.y}


func from_dict(_data: Dictionary) -> void:
	pass
