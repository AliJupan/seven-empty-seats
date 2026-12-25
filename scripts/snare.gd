class_name Snare
extends Node3D
## Catches a hare within a day, also while you are far away.

var ready_at := 0.0 # seconds of the clock's total
var player: Player
var _hare := MeshInstance3D.new()


func _init() -> void:
	add_to_group("usable")
	add_to_group("snares")
	var kit := MeshKit.new()
	var wood := Paints.photo("planks", Color(0.45, 0.33, 0.22))
	var wire := Paints.plain(Color(0.3, 0.3, 0.32), 0.4)
	for side: float in [-0.3, 0.3]:
		kit.box(Vector3(side, 0.3, 0), Vector3(0.05, 0.6, 0.05), wood)
	kit.box(Vector3(0, 0.58, 0), Vector3(0.7, 0.05, 0.05), wood)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.13
	ring.outer_radius = 0.15
	ring.rings = 14
	ring.ring_segments = 5
	kit.add(ring, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.38, 0)), wire)
	kit.place_in(self)
	_hare.mesh = Animal._mesh("hare")
	_hare.rotation.z = PI / 2
	_hare.position = Vector3(0.1, 0.1, 0)
	_hare.visible = false
	add_child(_hare)


## From now on it waits.
func set_up(now: float) -> void:
	ready_at = now + randf_range(Config.SNARE_SHORT, Config.SNARE_LONG) * Weather.day_long()


func to_dict() -> Dictionary:
	return {"at": SaveGame.numbers(position), "turn": rotation.y, "ready": ready_at}


func from_dict(data: Dictionary) -> void:
	ready_at = float(data.ready)


func has_caught() -> bool:
	return player != null and player.now >= ready_at


func _process(_delta: float) -> void:
	_hare.visible = has_caught()


func middle() -> Vector3:
	return global_position + Vector3.UP * 0.4


func can_use(_player: Player) -> bool:
	return true


func prompt(_player: Player) -> String:
	return "Hold E: take the hare" if has_caught() else "Hold E: take the snare with you. Nothing is in it yet"


func time() -> float:
	return Config.MEAT_TIME


func use(by: Player) -> void:
	if not has_caught():
		if by.bag.add("snare"):
			queue_free()
		else:
			by.says.emit("Your backpack is full")
		return
	if not by.bag.add("meat"):
		by.says.emit("Your backpack is full")
		return
	if randf() < Config.SNARE_BREAKS:
		by.says.emit("Found: Raw meat. The snare is broken")
		by.practise("survivor", "hunt")
		queue_free()
	else:
		by.says.emit("Found: Raw meat")
		by.practise("survivor", "hunt")
		set_up(by.now)
