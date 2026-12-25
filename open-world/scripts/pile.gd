class_name Pile
extends Node3D
## Things that lie on the ground: the wood of a felled tree, or what didn't
## fit into the backpack.

var holds := {} # item -> how many
var _model: MeshInstance3D


func _init(what := {}) -> void:
	add_to_group("usable")
	add_to_group("piles")
	for id: String in what:
		if int(what[id]) > 0:
			holds[id] = int(what[id])
	_show()


func to_dict() -> Dictionary:
	return {"at": SaveGame.numbers(position), "turn": rotation.y, "pile": holds.duplicate()}


func from_dict(data: Dictionary) -> void:
	for id: String in data.pile:
		holds[id] = int(data.pile[id])
	_show()


func _show() -> void:
	if _model:
		_model.free()
	var kit := MeshKit.new()
	var logs: int = holds.get("wood", 0)
	var log_shape := CylinderMesh.new()
	log_shape.top_radius = 0.13
	log_shape.bottom_radius = 0.15
	log_shape.height = 1.0
	log_shape.radial_segments = 8
	log_shape.rings = 1
	for i in mini(logs, 6):
		var up := 0.15 if i < 3 else 0.4
		kit.add(log_shape, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, up, (i % 3 - 1) * 0.3 + (0.12 if i > 2 else 0.0))), Paints.photo("planks", Color(0.4, 0.3, 0.22)))
	for i in mini(holds.get("arrow", 0), 6): # they stick in the ground
		var lean := Basis(Vector3.UP, i * 2.4) * Basis(Vector3.RIGHT, -1.1)
		kit.box(Vector3(cos(i * 2.4) * 0.12 * i, 0.27, sin(i * 2.4) * 0.12 * i), Vector3(0.018, 0.018, 0.62), Paints.plain(Color(0.62, 0.47, 0.3)), lean)
		kit.box(Vector3(cos(i * 2.4) * 0.12 * i, 0.27, sin(i * 2.4) * 0.12 * i) + lean * Vector3(0, 0, 0.27), Vector3(0.075, 0.02, 0.12), Paints.plain(Color(0.86, 0.85, 0.8)), lean)
	_model = kit.place_in(self)
	# Everything else lies around as it is.
	var others := holds.keys().filter(func(id: String) -> bool: return id not in ["wood", "arrow"])
	for i in mini(others.size(), 8):
		var node := MeshInstance3D.new()
		node.mesh = ItemShapes.of(others[i])
		var far := 0.0 if others.size() == 1 and logs == 0 else 0.28 + 0.05 * i + (0.35 if logs > 0 else 0.0)
		var away := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * far
		node.transform = Transform3D(Basis(Vector3.UP, i * 1.7), away) * ItemShapes.lying(others[i])
		_model.add_child(node)


func put(what: Dictionary) -> void:
	for id: String in what:
		holds[id] = int(holds.get(id, 0)) + int(what[id])
	_show()


func middle() -> Vector3:
	return global_position + Vector3.UP * 0.3


func can_use(_player: Player) -> bool:
	return visible


func prompt(_player: Player) -> String:
	var some := {} # the first few of a big heap
	for id: String in holds.keys().slice(0, 4):
		some[id] = holds[id]
	return "Hold E: take " + text(some) + (" and %d more" % (holds.size() - 4) if holds.size() > 4 else "")


static func text(what: Dictionary) -> String:
	var ids: Array[String] = []
	for id: String in what:
		for i: int in what[id]:
			ids.append(id)
	return Items.list(ids)


func time() -> float:
	return 0.4


func use(player: Player) -> void:
	var taken := {}
	for id: String in Rucksack.KINDS:
		if holds.has(id) and player.put_on_pack(id):
			holds[id] -= 1
	for id: String in holds.keys():
		while holds[id] > 0 and player.bag.add(id):
			holds[id] -= 1
			taken[id] = taken.get(id, 0) + 1
		if holds[id] == 0:
			holds.erase(id)
	if not taken.is_empty():
		player.says.emit("Found: " + text(taken))
	if holds.is_empty():
		queue_free()
		return
	player.says.emit(player.no_room())
	_show()
