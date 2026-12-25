class_name Door
extends AnimatableBody3D
## A door on its hinge. It opens away from whoever uses it.

const SPEED := 4.0

var frame: Opening # what it hangs in
var is_open := false
var strength := Config.DOOR_STRENGTH
var _goal := 0.0
var _angle := 0.0
var _shut_turn := 0.0


func _init() -> void:
	sync_to_physics = false
	add_to_group("doors")
	add_to_group("usable")
	var size := Vector3(Config.DOOR_WIDTH - 0.06, Config.DOOR_HEIGHT - 0.05, 0.08)
	var middle := Vector3(Config.DOOR_WIDTH / 2, Config.DOOR_HEIGHT / 2, 0)
	var kit := MeshKit.new()
	var wood := Paints.photo("boards", Color(0.36, 0.25, 0.17))
	kit.box(middle, size, wood)
	for y: float in [0.55, 1.5]:
		kit.box(Vector3(middle.x, y, 0), Vector3(0.8, 0.65, 0.11), Paints.plain(Color(0.29, 0.2, 0.14)))
	kit.box(Vector3(Config.DOOR_WIDTH - 0.17, 1.05, 0), Vector3(0.06, 0.06, 0.24), Paints.plain(Color(0.7, 0.62, 0.4), 0.35))
	kit.place_in(self)
	MeshKit.solid(self, middle, size)


func _ready() -> void:
	_shut_turn = rotation.y - _angle


func middle() -> Vector3:
	return global_transform * Vector3(Config.DOOR_WIDTH / 2, 1.0, 0)


## A blow from a zombie. The last one breaks the door for good.
func bash() -> void:
	strength -= 1
	Sounds.play_at(self, middle(), "bash")
	if strength <= 0:
		is_open = true
		remove_from_group("doors")
		remove_from_group("usable")
		queue_free()
		return
	_angle = 0.05 if strength % 2 == 0 else -0.05 # it shakes
	_goal = 0.0


func can_use(_player: Player) -> bool:
	return not frame.is_closed_up()


func prompt(_player: Player) -> String:
	return "E: close the door" if is_open else "E: open the door"


func time() -> float:
	return 0.0


func use(player: Player) -> void:
	var from := player.global_position
	Sounds.play_at(self, middle(), "door")
	Noises.make(get_tree(), middle(), Config.NOISE_DOOR * player.hands())
	is_open = not is_open
	if is_open:
		var side := (from - global_position).dot(get_parent_node_3d().global_basis * Vector3(0, 0, 1))
		_goal = PI * 0.55 if side > 0 else -PI * 0.55
	else:
		_goal = 0.0
	frame.changed.emit()


func to_dict() -> Dictionary:
	return {"strength": strength, "open": is_open, "angle": _goal}


func from_dict(data: Dictionary) -> void:
	strength = int(data.strength)
	is_open = data.open
	_goal = float(data.angle)
	_angle = _goal
	rotation.y = _shut_turn + _angle


func _physics_process(delta: float) -> void:
	if _angle == _goal:
		return
	_angle = move_toward(_angle, _goal, SPEED * delta)
	rotation.y = _shut_turn + _angle
