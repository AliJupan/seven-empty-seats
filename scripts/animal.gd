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
var _model := Node3D.new()
var _beast: Beast # a realistic one, or null
var _down := 0.0 # the head while grazing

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
	if kind == "hare":
		var shape_ := MeshInstance3D.new()
		shape_.mesh = _mesh(kind)
		_model.add_child(shape_)
	else:
		_beast = Beast.new("Wolf" if kind == "wolf" else "Deer", Wolf._eyes() if kind == "wolf" else null)
		_model.add_child(_beast)
	add_child(_model)
	rotation.y = _turn


static func _mesh(what: String) -> Mesh:
	if _meshes.has(what):
		return _meshes[what]
	var kit := MeshKit.new()
	var fur := Paints.rough(Color(0.6, 0.55, 0.5), 2.0)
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
	if _beast:
		_down = move_toward(_down, 1.0 if speed == 0.0 and state == State.GRAZE and fmod(_timer, 5.0) > 1.2 else 0.0, delta * 1.5)
		var wide := clampf(speed * 0.35, 0.0, 0.75)
		var gallop := speed > 3.0
		_beast.pose(range(4).map(func(i: int) -> float: return sin(_hop * 1.6 + ((0.0 if i < 2 else 2.4) + i % 2 * 0.5 if gallop else 0.0 if i in [0, 3] else PI)) * wide), 0.0, _down)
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
	player.practise("survivor", "hunt")
	if Config.HIDES.has(kind):
		player.gain({"hide": Config.HIDES[kind]}, global_position)
	_count_as_hunted(player)
	queue_free()


func _count_as_hunted(player: Player) -> void:
	var there := grid.state(home)
	there.hunted = int(there.get("hunted", 0)) + 1
	there.hunted_at = player.now
