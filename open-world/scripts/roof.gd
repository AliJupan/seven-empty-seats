class_name Roof
extends StaticBody3D
## Two by two meters of boards under snow, on top of walls.

var world: OpenWorld

static var _mesh: Mesh


func _init() -> void:
	add_to_group("built")
	if _mesh == null:
		var kit := MeshKit.new()
		var wood := Paints.photo("planks", Color(0.44, 0.33, 0.22))
		for i in 5:
			kit.box(Vector3(-0.8 + i * 0.4, 0.06, 0), Vector3(0.38, 0.06, 2.0), wood)
		for z: float in [-0.7, 0.7]:
			kit.box(Vector3(0, -0.02, z), Vector3(2.0, 0.12, 0.1), Paints.photo("planks", Color(0.34, 0.25, 0.16)))
		kit.box(Vector3(0, 0.15, 0), Vector3(2.0, 0.13, 2.0), Paints.snow())
		_mesh = kit.build()
	var model := MeshInstance3D.new()
	model.mesh = _mesh
	add_child(model)
	MeshKit.solid(self, Vector3(0, 0.1, 0), Vector3(2.0, 0.2, 2.0))


func join(to: OpenWorld) -> void:
	world = to
	world.homestead.join(self)


func _exit_tree() -> void:
	if world:
		world.homestead.forget(self)


## Reached from below
func middle() -> Vector3:
	return global_position + Vector3.DOWN * 1.4


func to_dict() -> Dictionary:
	return {"thing": "roof", "at": SaveGame.numbers(position), "turn": rotation.y}


func from_dict(_data: Dictionary) -> void:
	pass
