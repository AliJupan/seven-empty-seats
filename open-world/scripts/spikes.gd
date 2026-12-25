class_name Spikes
extends Area3D
## Nails through planks. A zombie that walks into them takes a blow.

var left := Config.SPIKES_LAST
var player: Player


func _init() -> void:
	collision_layer = 0
	collision_mask = 2
	add_to_group("spikes")
	var kit := MeshKit.new()
	var wood := Paints.photo("planks", Color(0.45, 0.33, 0.22))
	var iron := Paints.plain(Color(0.5, 0.52, 0.56), 0.35)
	var nail := CylinderMesh.new()
	nail.top_radius = 0.0
	nail.bottom_radius = 0.018
	nail.height = 0.2
	nail.radial_segments = 5
	for i in 3:
		kit.box(Vector3(0, 0.03, (i - 1) * 0.32), Vector3(1.2, 0.05, 0.16), wood)
		for k in 6:
			kit.add(nail, Transform3D(Basis(), Vector3(k * 0.2 - 0.5, 0.15, (i - 1) * 0.32)), iron)
	kit.place_in(self)
	MeshKit.solid(self, Vector3(0, 0.4, 0), Vector3(1.0, 0.8, 0.8))
	body_entered.connect(_step_on)


func to_dict() -> Dictionary:
	return {"at": SaveGame.numbers(position), "turn": rotation.y, "left": left}


func from_dict(data: Dictionary) -> void:
	left = int(data.left)


func _step_on(body: Node3D) -> void:
	var zombie := body as Zombie
	if zombie == null or zombie.state == Zombie.State.DEAD or left <= 0:
		return
	left -= 1
	var knew := zombie.target
	zombie.hurt(zombie.global_position - Vector3.FORWARD.rotated(Vector3.UP, zombie._turn))
	zombie.target = knew # a nail doesn't tell it where you are
	if zombie.state == Zombie.State.DEAD:
		player.killed += 1
	Sounds.play_at(self, global_position, "hit")
	Noises.make(get_tree(), global_position, Config.NOISE_SEARCH, zombie)
	if left <= 0:
		queue_free()
