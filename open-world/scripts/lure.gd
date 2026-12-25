class_name Lure
extends StaticBody3D
## An alarm clock on a post with tins around it. Wound up, it rings after a
## moment and calls everyone around to itself instead of to you. They beat on
## it until it breaks.

var rings := 0.0 # seconds it still rings
var waits := 0.0 # seconds until it begins
var strength := Config.LURE_STRENGTH # seconds that one zombie needs to break it
var _next := 0.0
var _beaten := 0.0
var _model: MeshInstance3D


func _init() -> void:
	collision_layer = 8 # zombies step over it, so it can't block a way
	add_to_group("usable")
	add_to_group("built")
	add_to_group("lures")
	var kit := MeshKit.new()
	var wood := Paints.photo("planks", Color(0.45, 0.33, 0.22))
	var tin := Paints.plain(Color(0.6, 0.62, 0.66), 0.35)
	var red := Paints.plain(Color(0.7, 0.16, 0.12), 0.45)
	kit.box(Vector3(0, 0.55, 0), Vector3(0.1, 1.1, 0.1), wood)
	kit.box(Vector3(0, 0.05, 0), Vector3(0.6, 0.08, 0.1), wood)
	kit.box(Vector3(0, 0.05, 0), Vector3(0.1, 0.08, 0.6), wood)
	kit.box(Vector3(0, 0.98, 0), Vector3(0.7, 0.05, 0.05), wood)
	Figure._ball(kit, Vector3(0, 1.22, 0), Vector3(0.3, 0.3, 0.14), red)
	Figure._ball(kit, Vector3(0, 1.22, -0.05), Vector3(0.23, 0.23, 0.08), Paints.plain(Color(0.92, 0.9, 0.82)))
	for side: float in [-1.0, 1.0]:
		Figure._ball(kit, Vector3(side * 0.1, 1.38, 0), Vector3(0.13, 0.1, 0.13), tin)
		Figure._tube(kit, Vector3(side * 0.3, 0.72, 0), Vector3(side * 0.3, 0.88, 0), 0.055, 0.055, tin)
	_model = kit.place_in(self)
	MeshKit.solid(self, Vector3(0, 0.6, 0), Vector3(0.4, 1.2, 0.4))


func is_on() -> bool:
	return rings > 0


## Whether it calls louder than you to someone at that place
func calls(at: Vector3) -> bool:
	return is_on() and waits <= 0 and at.distance_to(global_position) < Config.NOISE_LURE * Noises.muffle


func to_dict() -> Dictionary:
	return {"thing": "lure", "at": SaveGame.numbers(position), "turn": rotation.y, "rings": rings, "waits": waits, "strength": strength}


func from_dict(data: Dictionary) -> void:
	rings = float(data.rings)
	waits = float(data.waits)
	strength = float(data.strength)


func middle() -> Vector3:
	return global_position + Vector3.UP * 0.9


func can_use(_player: Player) -> bool:
	return true


func prompt(_player: Player) -> String:
	return ("E: stop the alarm" if is_on() else "E: wind up the alarm. It rings after %d seconds" % Config.LURE_WAITS) + "  (%d%%)" % ceili(strength / Config.LURE_STRENGTH * 100)


func time() -> float:
	return 0.0


func use(_player: Player) -> void:
	Sounds.play_at(self, middle(), "click")
	if is_on():
		rings = 0.0
		return
	rings = Config.LURE_RINGS
	waits = Config.LURE_WAITS
	_next = 0.0


func _physics_process(delta: float) -> void:
	_model.rotation.z = 0.0
	if not is_on():
		return
	if waits > 0:
		waits -= delta
		return
	rings -= delta
	_model.rotation.z = 0.04 * sin(rings * 70.0)
	_next -= delta
	if _next <= 0:
		_next = 1.2
		Sounds.play_at(self, middle(), "alarm")
		Noises.make(get_tree(), global_position, Config.NOISE_LURE)
	var around := 0
	for zombie: Zombie in get_tree().get_nodes_in_group("zombies"):
		if zombie.global_position.distance_to(global_position) < Config.LURE_TOUCH and zombie.state in [Zombie.State.HUNT, Zombie.State.LOOK]:
			around += 1
			if _beaten <= 0:
				_beaten = 0.5
				zombie.figure.strike(0.2)
				Sounds.play_at(self, middle(), "bash")
	_beaten -= delta
	strength -= around * delta
	if strength <= 0:
		Sounds.play_at(self, middle(), "timber")
		for group: String in ["usable", "built", "lures"]:
			remove_from_group(group)
		queue_free()
