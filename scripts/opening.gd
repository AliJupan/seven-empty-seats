class_name Opening
extends StaticBody3D
## A window or a doorway: what closes it, and the boards nailed across.
## Its origin is on the ground in the middle of the wall, outside is +z.

signal changed

var is_window := false
var wide := 0.0
var low := 0.0
var top := 0.0
var door: Door = null
var glass := 0 # blows it still takes
var boards := 0
var board_left := 0 # blows the outermost board still takes
var passable := false # there is room to climb through. Set by the grid
var _glass := MeshInstance3D.new()
var _glass_shape := CollisionShape3D.new()
var _board_shape := CollisionShape3D.new()
var _planks: Array[MeshInstance3D] = []

static var _meshes := {}


func _init(from: float, to: float, width: float, window: bool) -> void:
	is_window = window
	low = from
	top = to
	wide = width
	add_to_group("openings")
	var box := BoxShape3D.new()
	box.size = Vector3(wide, top - low, 0.06)
	_board_shape.shape = box
	_board_shape.position = Vector3(0, (low + top) / 2, -Config.WALL / 2 - 0.05)
	_board_shape.disabled = true
	add_child(_board_shape)
	if window:
		glass = Config.GLASS_STRENGTH
		_glass_shape.shape = box
		_glass_shape.position.y = (low + top) / 2
		add_child(_glass_shape)
		_glass.mesh = _pane(wide, top - low)
		_glass.position.y = (low + top) / 2
		add_child(_glass)


static func _pane(width: float, high: float) -> Mesh:
	var key := "pane %.2f %.2f" % [width, high]
	if not _meshes.has(key):
		var wood := Paints.plain(Color(0.33, 0.26, 0.2))
		var kit := MeshKit.new()
		kit.box(Vector3.ZERO, Vector3(width, high, 0.02), Paints.glass())
		kit.box(Vector3.ZERO, Vector3(0.05, high, 0.05), wood)
		kit.box(Vector3.ZERO, Vector3(width, 0.05, 0.05), wood)
		_meshes[key] = kit.build()
	return _meshes[key]


static func _board(width: float) -> Mesh:
	var key := "board %.2f" % width
	if not _meshes.has(key):
		var kit := MeshKit.new()
		kit.box(Vector3.ZERO, Vector3(width + 0.4, 0.24, 0.05), Paints.rough(Color(0.52, 0.39, 0.26), 0.8))
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(side * (width / 2 + 0.1), 0, -0.03), Vector3(0.035, 0.035, 0.02), Paints.plain(Color(0.2, 0.2, 0.22), 0.4))
		_meshes[key] = kit.build()
	return _meshes[key]


## Hangs a door in it, open or shut
func hang_door() -> void:
	door = Door.new()
	door.frame = self
	door.position = Vector3(-wide / 2, 0.05, 0)
	add_child(door)
	remove_from_group("usable")
	changed.emit()


## Whether a new door fits in here
func takes_door() -> bool:
	return not is_window


func door_is_there() -> bool:
	return is_instance_valid(door) and not door.is_queued_for_deletion()


## Whether something stands in the way
func holds() -> bool:
	return boards > 0 or glass > 0 or (door_is_there() and not door.is_open)


## How much a zombie would rather go another way
func weight() -> float:
	var own := 1.0
	if is_window:
		own = Config.WAY_WINDOW if glass > 0 else Config.WAY_BROKEN
	elif door_is_there() and not door.is_open:
		own = Config.WAY_DOOR
	return own + boards * Config.WAY_BOARD


## Light of a fire comes out here
func shines() -> bool:
	return boards == 0 and (is_window or not door_is_there() or door.is_open)


func middle() -> Vector3:
	return global_transform * Vector3(0, 1.0, 0)


## Where one stands after going through, seen from this place
func far_side(from: Vector3) -> Vector3:
	var side := -signf((global_transform.affine_inverse() * from).z)
	var at := global_transform * Vector3(0, 0, side * 0.9)
	at.y = 0.08
	return at


func is_touched() -> bool:
	if boards > 0 or (is_window and glass < Config.GLASS_STRENGTH):
		return true
	return not is_window and (not door_is_there() or door.is_open or door.strength < Config.DOOR_STRENGTH)


func to_dict() -> Dictionary:
	return {"glass": glass, "boards": boards, "left": board_left, "door": door.to_dict() if door_is_there() else null}


func from_dict(data: Dictionary) -> void:
	glass = int(data.glass)
	if is_window:
		_glass.visible = glass > 0
		_glass_shape.disabled = glass == 0
	if data.door == null:
		if door_is_there():
			door.free()
	elif door_is_there():
		door.from_dict(data.door)
	_set_boards(int(data.boards))
	board_left = int(data.left)


func bash() -> void:
	if boards > 0:
		board_left -= 1
		Sounds.play_at(self, middle(), "bash")
		if board_left <= 0:
			_set_boards(boards - 1)
	elif glass > 0:
		glass -= 1
		Sounds.play_at(self, middle(), "glass" if glass == 0 else "bash")
		if glass == 0:
			_glass.visible = false
			_glass_shape.set_deferred("disabled", true)
			_set_boards(0)
	elif door_is_there():
		door.bash()
		if not door_is_there():
			_set_boards(0)


## Another board, or why not
func why_no_board(bag: Bag) -> String:
	if boards >= Config.BOARDS_MOST and board_left == Config.BOARD_STRENGTH:
		return "No more boards fit here"
	if door_is_there() and door.is_open:
		return "Close the door first"
	if bag.count("planks") == 0:
		return "You need a plank"
	if bag.count("nails") == 0:
		return "You need nails"
	return ""


func board_hint() -> String:
	return "Hold B: nail on a board (%d of %d)" % [boards, Config.BOARDS_MOST]


func add_board(player: Player) -> void:
	if why_no_board(player.bag) != "":
		return
	player.bag.take("planks")
	player.bag.take("nails")
	Sounds.play_at(self, middle(), "nail")
	Noises.make(get_tree(), middle(), Config.NOISE_NAIL * player.hands())
	_set_boards(mini(boards + 1, Config.BOARDS_MOST))


func _set_boards(count: int) -> void:
	boards = count
	board_left = Config.BOARD_STRENGTH if boards > 0 else 0
	_board_shape.set_deferred("disabled", boards == 0)
	while _planks.size() > boards:
		_planks.pop_back().queue_free()
	while _planks.size() < boards:
		var plank := MeshInstance3D.new()
		plank.mesh = _board(wide)
		var share: float = [0.5, 0.82, 0.18][_planks.size()]
		plank.position = Vector3(0, lerpf(low, top, share), -Config.WALL / 2 - 0.08)
		plank.rotation.z = [0.05, -0.07, 0.04][_planks.size()]
		add_child(plank)
		_planks.append(plank)
	# E has something to do here only when it is boarded or broken.
	if boards > 0 or (is_window and glass == 0) or (not is_window and not door_is_there()):
		add_to_group("usable")
	else:
		remove_from_group("usable")
	changed.emit()


func can_use(player: Player) -> bool:
	return boards > 0 or (passable if is_window else player.bag.count("door") > 0)


func prompt(_player: Player) -> String:
	return "Hold E: pull a board off" if boards > 0 else "Hold E: climb through" if is_window else "Hold E: hang the door"


func time() -> float:
	return Config.UNBOARD_TIME if boards > 0 else Config.CLIMB_TIME


func use(player: Player) -> void:
	if boards > 0:
		if not player.bag.add("planks"):
			player.says.emit("Your backpack is full")
			return
		Sounds.play_at(self, middle(), "door")
		Noises.make(get_tree(), middle(), Config.NOISE_DOOR * player.hands())
		_set_boards(boards - 1)
	elif is_window:
		player.global_position = far_side(player.global_position)
		Noises.make(get_tree(), middle(), Config.NOISE_DOOR * player.hands())
	elif not door_is_there() and player.bag.take("door"):
		hang_door()
