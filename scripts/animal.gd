class_name Animal
extends CharacterBody3D
## A deer or a hare. It hears the survivor from afar and runs, so one has to
## sneak up on it. What it leaves is meat.

enum State { GRAZE, FLEE, DEAD }

var kind := "deer"
var state := State.GRAZE
var lives := 1.0
var grid: OpenWorld
var home := Vector2i.ZERO # the area it is counted in
var _turn := randf() * TAU
var _timer := randf_range(0.0, 5.0)
var _walking := false
var _hop := 0.0
var _model := MeshInstance3D.new()

static var _meshes := {}


func _init(what: String) -> void:
	kind = what
	lives = Config.ANIMALS[kind].lives
	collision_layer = 2
	collision_mask = 0
	add_to_group("animals")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 1.5, 1.4) if kind == "deer" else Vector3(0.35, 0.45, 0.5)
	shape.shape = box
	shape.position.y = box.size.y / 2
	add_child(shape)
	_model.mesh = _mesh(kind)
	add_child(_model)
	rotation.y = _turn


static func _mesh(what: String) -> Mesh:
	if _meshes.has(what):
		return _meshes[what]
	var kit := MeshKit.new()
	if what == "deer":
		var fur := Paints.plain(Color(0.42, 0.29, 0.19))
		var pale := Paints.plain(Color(0.72, 0.62, 0.5))
		Figure._ball(kit, Vector3(0, 0.95, 0.05), Vector3(0.42, 0.5, 1.15), fur)
		kit.box(Vector3(0, 1.25, -0.55), Vector3(0.17, 0.6, 0.2), fur, Basis(Vector3.RIGHT, -0.5))
		Figure._ball(kit, Vector3(0, 1.55, -0.78), Vector3(0.2, 0.22, 0.4), fur)
		Figure._ball(kit, Vector3(0, 1.0, 0.6), Vector3(0.2, 0.22, 0.12), pale)
		for side: float in [-1.0, 1.0]:
			for z: float in [-0.32, 0.4]:
				kit.box(Vector3(side * 0.13, 0.4, z), Vector3(0.075, 0.8, 0.09), fur)
			kit.box(Vector3(side * 0.13, 1.68, -0.66), Vector3(0.14, 0.05, 0.05), fur, Basis(Vector3.BACK, side * 0.4))
			kit.box(Vector3(side * 0.12, 1.86, -0.68), Vector3(0.03, 0.4, 0.03), pale, Basis(Vector3.BACK, -side * 0.45))
			kit.box(Vector3(side * 0.24, 1.98, -0.72), Vector3(0.025, 0.22, 0.025), pale, Basis(Vector3.BACK, side * 0.5))
	elif what == "wolf":
		Wolf.shape_of(kit)
	else:
		var fur := Paints.plain(Color(0.6, 0.55, 0.5))
		Figure._ball(kit, Vector3(0, 0.18, 0.04), Vector3(0.22, 0.27, 0.4), fur)
		Figure._ball(kit, Vector3(0, 0.33, -0.18), Vector3(0.15, 0.16, 0.19), fur)
		Figure._ball(kit, Vector3(0, 0.2, 0.25), Vector3(0.09, 0.09, 0.09), Paints.plain(Color(0.92, 0.92, 0.92)))
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(side * 0.04, 0.48, -0.13), Vector3(0.045, 0.2, 0.03), fur, Basis(Vector3.RIGHT, 0.25))
	_meshes[what] = kit.build()
	return _meshes[what]


func hear(at: Vector3, loudness: float) -> void:
	if state != State.DEAD and global_position.distance_to(at) < loudness * Config.ANIMAL_EARS:
		_flee(at)


func _flee(from: Vector3) -> void:
	state = State.FLEE
	_timer = Config.ANIMAL_FLEES
	_turn = atan2(from.x - global_position.x, from.z - global_position.z) + randf_range(-0.5, 0.5)


func hurt(from: Vector3, blows := 1.0) -> void:
	if state == State.DEAD:
		return
	lives -= blows
	if lives > 0.01:
		_flee(from)
		return
	state = State.DEAD
	collision_layer = 0
	remove_from_group("animals")
	add_to_group("usable")
	_model.rotation.z = PI / 2
	_model.position.y = 0.1 if kind == "hare" else 0.2
	Sounds.play_at(self, global_position, "fall")


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_timer -= delta
	var speed := 0.0
	if state == State.FLEE:
		speed = Config.ANIMALS[kind].speed
		if _timer <= 0:
			state = State.GRAZE
	else:
		if _timer <= 0:
			_walking = not _walking
			_timer = randf_range(1.0, 3.0) if _walking else randf_range(3.0, 9.0)
			_turn += randf_range(-1.5, 1.5)
		speed = 0.8 if _walking else 0.0
	if speed > 0:
		var step := Basis(Vector3.UP, _turn) * Vector3(0, 0, -speed * delta)
		var ahead := global_position + step * (0.8 / maxf(step.length(), 0.001))
		if grid.is_free(ahead) and grid.home_at(ahead).is_empty():
			global_position += step
		else:
			_turn += 0.5 + randf() * 0.4
	_hop += speed * delta * 2.2
	_model.position.y = absf(sin(_hop)) * 0.05 * minf(speed, 5.0)
	rotation.y = lerp_angle(rotation.y, _turn, 1.0 - exp(-9.0 * delta))


# Once it is dead, it can be used.

func middle() -> Vector3:
	return global_position + Vector3.UP * 0.3


func can_use(_player: Player) -> bool:
	return state == State.DEAD


func prompt(_player: Player) -> String:
	return "Hold E: take the meat and the hide" if Config.HIDES.has(kind) else "Hold E: take the meat"


func time() -> float:
	return Config.MEAT_TIME


## Only now it counts as hunted, so that a save before this loses nothing.
func use(player: Player) -> void:
	var taken := 0
	while taken < Config.ANIMALS[kind].meat and player.bag.add("meat"):
		taken += 1
	if taken == 0:
		player.says.emit("Your backpack is full")
		return
	player.says.emit("Found: %d x Raw meat" % taken if taken > 1 else "Found: Raw meat")
	if Config.HIDES.has(kind):
		player.gain({"hide": Config.HIDES[kind]}, global_position)
	_count_as_hunted(player)
	queue_free()


func _count_as_hunted(player: Player) -> void:
	var there := grid.state(home)
	there.hunted = int(there.get("hunted", 0)) + 1
	there.hunted_at = player.now
