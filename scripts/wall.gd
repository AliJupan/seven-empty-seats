class_name Wall
extends Opening
## A piece of wall the survivor has built, one with a slit to strike through,
## or a gate: a frame with a door in it. Zombies treat it like any other thing that is in their way.

var kind := "wall"
var left := Config.WALL_STRENGTH # blows. A gate is as strong as its door
var world: OpenWorld
var _model: MeshInstance3D

static var _looks := {}


func _init(what := "wall") -> void:
	kind = what
	super(0.0, Config.DOOR_HEIGHT if kind == "gate" else Homestead.HIGH, Config.DOOR_WIDTH if kind == "gate" else Homestead.SIDE, false)
	add_to_group("built")
	_model = MeshInstance3D.new()
	add_child(_model)
	_show()
	if kind == "gate":
		for side: float in [-0.8, 0.8]:
			MeshKit.solid(self, Vector3(side, 1.2, 0), Vector3(0.4, 2.4, 0.14))
		MeshKit.solid(self, Vector3(0, 2.3, 0), Vector3(1.2, 0.2, 0.14))
	else:
		MeshKit.solid(self, Vector3(0, 1.2, 0), Vector3(2.0, 2.4, 0.14))


## A new gate comes with its door.
func complete() -> void:
	if kind == "gate":
		hang_door()


func join(to: OpenWorld) -> void:
	world = to
	world.homestead.join(self)


func _exit_tree() -> void:
	if world:
		world.homestead.forget(self)


func edge() -> Vector3i:
	return Homestead.edge_of(global_position, global_rotation.y)


func _show() -> void:
	var state := "gate" if kind == "gate" else "whole" if left > Config.WALL_STRENGTH * 0.5 else "broken"
	if kind == "slit":
		state = "slit " + state
	if not _looks.has(state):
		_looks[state] = _build(state)
	_model.mesh = _looks[state]


static func _build(state: String) -> Mesh:
	var kit := MeshKit.new()
	var wood := Paints.photo("planks", Color(0.47, 0.35, 0.23))
	var dark := Paints.photo("planks", Color(0.36, 0.26, 0.17))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * 0.95, 1.2, 0), Vector3(0.14, 2.4, 0.16), dark)
	if state == "gate":
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(side * 0.75, 1.18, 0), Vector3(0.28, 2.34, 0.08), wood)
			kit.box(Vector3(side * 0.63, 1.12, 0), Vector3(0.07, 2.24, 0.14), dark)
		kit.box(Vector3(0, 2.3, 0), Vector3(1.8, 0.16, 0.12), dark)
	elif state.begins_with("slit"):
		for i in 7:
			var gone := state == "slit broken" and i in [1, 4]
			kit.box(Vector3(-0.77 + i * 0.257, 0.4 if gone else 0.57, 0), Vector3(0.245, 0.75 if gone else 1.12, 0.07), wood, Basis(Vector3.BACK, 0.05 if gone else 0.0))
			kit.box(Vector3(-0.77 + i * 0.257, 1.86, 0), Vector3(0.245, 0.96 - i % 3 * 0.03, 0.07), wood)
		for y: float in [0.5, 1.09, 1.42, 2.1]:
			kit.box(Vector3(0, y, -0.06), Vector3(1.9, 0.12, 0.06), dark)
	else:
		for i in 7:
			if state == "broken" and i in [1, 4]:
				kit.box(Vector3(-0.77 + i * 0.257, 0.45, 0.02), Vector3(0.24, 0.8, 0.06), wood, Basis(Vector3.BACK, 0.12))
				continue
			kit.box(Vector3(-0.77 + i * 0.257, 1.17 - i % 2 * 0.02, 0), Vector3(0.245, 2.32 - i % 3 * 0.03, 0.07), wood, Basis(Vector3.BACK, 0.06 if state == "broken" and i == 3 else 0.0))
		for y: float in [0.5, 1.85]:
			kit.box(Vector3(0, y, -0.06), Vector3(1.9, 0.14, 0.06), dark)
	kit.box(Vector3(0, 0.03, 0.12), Vector3(1.9, 0.1, 0.22), Paints.snow(), Basis(Vector3.RIGHT, 0.3))
	return kit.build()


func holds() -> bool:
	return super() if kind == "gate" else left > 0


func weight() -> float:
	return super() if kind == "gate" else Config.WAY_WALL + (Config.WAY_PLATE if plate > 0 else 0.0)


func shines() -> bool:
	return kind == "gate" and super()


func has_slit() -> bool:
	return super() if kind == "gate" else kind == "slit"


func _plate_side() -> float:
	return super() if kind == "gate" else -0.12


func _offer() -> void:
	if kind == "gate":
		super()


func takes_door() -> bool:
	return kind == "gate"


func bash() -> void:
	if kind == "gate" or plate > 0:
		super()
		return
	left -= 1
	Sounds.play_at(self, middle(), "bash")
	_show()
	if left <= 0:
		Sounds.play_at(self, middle(), "timber")
		world.homestead.tear_down(self)


## For a wall, boards mend it.
func why_no_board(bag: Bag) -> String:
	if kind == "gate" or takes_plate(bag):
		return super(bag)
	if left >= Config.WALL_STRENGTH:
		return "The wall is whole"
	return "You need a plank" if bag.count("planks") == 0 else "You need nails" if bag.count("nails") == 0 else "You need a hammer" if bag.count("hammer") == 0 else ""


func add_board(player: Player) -> void:
	if kind == "gate" or takes_plate(player.bag):
		super(player)
		return
	if why_no_board(player.bag) != "":
		return
	player.bag.take("planks")
	player.bag.take("nails")
	left = mini(left + Config.WALL_MENDS, Config.WALL_STRENGTH)
	Sounds.play_at(self, middle(), "nail")
	Noises.make(get_tree(), middle(), Config.NOISE_NAIL * player.hands())
	_show()


func board_hint(bag: Bag) -> String:
	return super(bag) if kind == "gate" or takes_plate(bag) else "Hold B: mend the wall (%d%%)" % (left * 100 / Config.WALL_STRENGTH)


func to_dict() -> Dictionary:
	var out := super()
	out.merge({"thing": kind, "at": SaveGame.numbers(position), "turn": rotation.y, "strength": left})
	return out


func from_dict(data: Dictionary) -> void:
	left = int(data.strength)
	if kind == "gate" and data.door != null:
		hang_door()
	super(data)
	_show()
