class_name Planter
extends StaticBody3D
## A bed of earth under a cloth cover, in which potatoes grow, also while
## you are away. Zombies that walk through it trample the plants.

var plants := 0
var planted_at := 0.0 # seconds since the first midnight
var player: Player
var _green: Array[MeshInstance3D] = []

static var _leaves: Mesh


func _init() -> void:
	collision_layer = 8 # zombies step over it, so it can't block a way
	add_to_group("usable")
	add_to_group("built")
	var kit := MeshKit.new()
	var wood := Paints.photo("planks", Color(0.42, 0.31, 0.2))
	for z: float in [-0.47, 0.47]:
		kit.box(Vector3(0, 0.17, z), Vector3(2.0, 0.34, 0.06), wood)
	for x: float in [-0.97, 0.97]:
		kit.box(Vector3(x, 0.17, 0), Vector3(0.06, 0.34, 0.94), wood)
	kit.box(Vector3(0, 0.14, 0), Vector3(1.9, 0.24, 0.9), Paints.rough(Color(0.2, 0.14, 0.1), 1.2))
	var cloth := Paints.plain(Color(0.8, 0.8, 0.76))
	for i in 5: # hoops, and the cloth over the back half
		var turn := Basis(Vector3.RIGHT, 0.2 + i * 0.36)
		kit.box(turn * Vector3(0, 0, -0.62) + Vector3(0, 0.3, 0.12), Vector3(2.0, 0.24, 0.02), cloth, turn)
	for x: float in [-0.95, 0.0, 0.95]:
		for i in 9:
			var turn := Basis(Vector3.RIGHT, 0.1 + i * 0.36)
			kit.box(turn * Vector3(0, 0, -0.6) + Vector3(0, 0.3, 0.12), Vector3(0.03, 0.24, 0.03), wood, turn)
	kit.place_in(self)
	MeshKit.solid(self, Vector3(0, 0.17, 0), Vector3(2.0, 0.34, 1.0))
	for i in Config.PLANTS_MOST:
		var one := MeshInstance3D.new()
		one.mesh = _plant()
		one.position = Vector3((i - 1) * 0.6, 0.26, 0.05)
		one.rotation.y = i * 1.7
		one.visible = false
		add_child(one)
		_green.append(one)
	var feet := Area3D.new()
	feet.collision_layer = 0
	feet.collision_mask = 2
	MeshKit.solid(feet, Vector3(0, 0.4, 0), Vector3(1.9, 0.8, 0.9))
	feet.body_entered.connect(_trample)
	add_child(feet)


static func _plant() -> Mesh:
	if _leaves == null:
		var kit := MeshKit.new()
		var green := Paints.plain(Color(0.24, 0.45, 0.16))
		for i in 7:
			var turn := Basis(Vector3.UP, i * 2.4) * Basis(Vector3.RIGHT, 0.5 + i % 3 * 0.22)
			kit.box(turn * Vector3(0, 0.17, 0), Vector3(0.025, 0.34, 0.025), green, turn)
			Figure._ball(kit, turn * Vector3(0, 0.32, 0), Vector3(0.17, 0.05, 0.22), green)
		_leaves = kit.build()
	return _leaves


## 0 just planted, 1 ripe
func growth() -> float:
	return clampf((player.now - planted_at) / (Config.PLANTS_TAKE * Weather.day_long()), 0.0, 1.0) if plants > 0 and player else 0.0


func _process(_delta: float) -> void:
	var grown := growth()
	for i in _green.size():
		_green[i].visible = i < plants
		_green[i].scale = Vector3.ONE * lerpf(0.2, 1.0, grown)


func _trample(body: Node3D) -> void:
	if plants == 0 or not body is Zombie or body.state == Zombie.State.DEAD:
		return
	plants -= 1
	Sounds.play_at(self, global_position, "step")
	if player and player.global_position.distance_to(global_position) < 30.0:
		player.says.emit("A zombie tramples your potatoes")


func to_dict() -> Dictionary:
	return {"thing": "planter", "at": SaveGame.numbers(position), "turn": rotation.y, "plants": plants, "since": planted_at}


func from_dict(data: Dictionary) -> void:
	plants = int(data.plants)
	planted_at = float(data.since)


func middle() -> Vector3:
	return global_position + Vector3.UP * 0.4


func can_use(by: Player) -> bool:
	return growth() >= 1.0 or (plants == 0 and by.bag.count("potato") > 0)


func prompt(_by: Player) -> String:
	return "Hold E: dig up the potatoes" if plants > 0 else "Hold E: plant potatoes"


## For when there is nothing to do here
func state() -> String:
	return "Potatoes: %d%% grown" % int(growth() * 100) if plants > 0 else "You need potatoes to plant here"


func time() -> float:
	return Config.PLANT_TIME


func use(by: Player) -> void:
	Sounds.play_at(self, middle(), "step")
	if plants > 0:
		by.gain({"potato": plants * Config.PLANTS_GIVE}, by.global_position)
		plants = 0
		return
	while plants < Config.PLANTS_MOST and by.bag.take("potato"):
		plants += 1
	planted_at = by.now
