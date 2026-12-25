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
var plate := 0 # blows the iron plate still takes
var passable := false # there is room to climb through. Set by the grid
var _glass := MeshInstance3D.new()
var _glass_shape := CollisionShape3D.new()
var _board_shape := CollisionShape3D.new()
var _planks: Array[MeshInstance3D] = []
var _iron: MeshInstance3D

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
		kit.box(Vector3.ZERO, Vector3(width + 0.4, 0.24, 0.05), Paints.photo("planks", Color(0.52, 0.39, 0.26)))
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(side * (width / 2 + 0.1), 0, -0.03), Vector3(0.035, 0.035, 0.02), Paints.plain(Color(0.2, 0.2, 0.22), 0.4))
		_meshes[key] = kit.build()
	return _meshes[key]


## Iron in front of everything, with a slit at the height of the eyes
static func _plate(width: float, high: float) -> Mesh:
	var key := "plate %.2f %.2f" % [width, high]
	if not _meshes.has(key):
		var kit := MeshKit.new()
		var iron := Paints.plain(Color(0.36, 0.38, 0.42), 0.45)
		var rust := Paints.plain(Color(0.42, 0.27, 0.18), 0.7)
		var gap := high * 0.62
		kit.box(Vector3(0, (gap - 0.05) / 2, 0), Vector3(width + 0.24, gap - 0.05, 0.03), iron)
		kit.box(Vector3(0, (high + gap + 0.05) / 2, 0), Vector3(width + 0.24, high - gap - 0.05, 0.03), iron)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(side * (width / 2 + 0.02), high / 2, -0.02), Vector3(0.1, high, 0.03), rust)
			for y: float in [0.1, 0.5, 0.9]:
				kit.box(Vector3(side * (width / 2 + 0.02), high * y, -0.04), Vector3(0.04, 0.04, 0.02), iron)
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
	return is_closed_up() or glass > 0 or (door_is_there() and not door.is_open)


## Boards or iron, so that nobody opens it
func is_closed_up() -> bool:
	return boards > 0 or plate > 0


## Whether a long weapon fits through: between boards, or through the slit of
## an iron plate. A door behind boards has no gap.
func has_slit() -> bool:
	return plate > 0 or (boards > 0 and not door_is_there())


## A spear or a round goes through the pane as well.
func pierce() -> void:
	if glass > 0:
		glass = 0
		_glass.visible = false
		_glass_shape.set_deferred("disabled", true)
		Sounds.play_at(self, middle(), "glass")
		changed.emit()


## How much a zombie would rather go another way
func weight() -> float:
	var own := 1.0
	if is_window:
		own = Config.WAY_WINDOW if glass > 0 else Config.WAY_BROKEN
	elif door_is_there() and not door.is_open:
		own = Config.WAY_DOOR
	return own + boards * Config.WAY_BOARD + (Config.WAY_PLATE if plate > 0 else 0.0)


## Light of a fire comes out here
func shines() -> bool:
	return not is_closed_up() and (is_window or not door_is_there() or door.is_open)


func middle() -> Vector3:
	return global_transform * Vector3(0, 1.0, 0)


## Where one stands after going through, seen from this place
func far_side(from: Vector3) -> Vector3:
	var side := -signf((global_transform.affine_inverse() * from).z)
	var at := global_transform * Vector3(0, 0, side * 0.9)
	at.y = 0.08
	return at


func is_touched() -> bool:
	if is_closed_up() or (is_window and glass < Config.GLASS_STRENGTH):
		return true
	return not is_window and (not door_is_there() or door.is_open or door.strength < Config.DOOR_STRENGTH)


func to_dict() -> Dictionary:
	return {"glass": glass, "boards": boards, "left": board_left, "plate": plate, "door": door.to_dict() if door_is_there() else null}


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
	_set_plate(int(data.get("plate", 0)))
	_set_boards(int(data.boards))
	board_left = int(data.left)


func bash() -> void:
	if plate > 0:
		Sounds.play_at(self, middle(), "clang")
		_set_plate(plate - 1)
		if plate == 0:
			_set_boards(boards) # E has something else to do now
	elif boards > 0:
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


## B puts on an iron plate when there is one in the backpack.
func takes_plate(bag: Bag) -> bool:
	return bag.count("plate") > 0 and plate < Config.PLATE_STRENGTH and not (door_is_there() and door.is_open)


func _add_plate(player: Player) -> void:
	player.bag.take("plate")
	Sounds.play_at(self, middle(), "clang")
	Noises.make(get_tree(), middle(), Config.NOISE_NAIL * player.hands())
	_set_plate(Config.PLATE_STRENGTH)


func _set_plate(strength: int) -> void:
	var before := plate
	plate = maxi(strength, 0)
	if (before > 0) == (plate > 0):
		return
	if _iron:
		_iron.queue_free()
		_iron = null
	if plate > 0:
		_iron = MeshInstance3D.new()
		_iron.mesh = _plate(wide, top - low)
		_iron.position = Vector3(0, low, _plate_side())
		add_child(_iron)
	_board_shape.set_deferred("disabled", not is_closed_up())
	_offer()
	changed.emit()


## Behind the boards, on the inside
func _plate_side() -> float:
	return -Config.WALL / 2 - 0.14


## Another board or plate, or why not
func why_no_board(bag: Bag) -> String:
	if takes_plate(bag):
		return ""
	if boards >= Config.BOARDS_MOST and board_left == Config.BOARD_STRENGTH:
		return "No more boards fit here"
	if door_is_there() and door.is_open:
		return "Close the door first"
	if bag.count("planks") == 0:
		return "You need a plank"
	if bag.count("nails") == 0:
		return "You need nails"
	if bag.count("hammer") == 0:
		return "You need a hammer"
	return ""


func board_hint(bag: Bag) -> String:
	if takes_plate(bag):
		return "Hold B: screw on the iron plate" + (" (now %d%%)" % ceili(plate * 100.0 / Config.PLATE_STRENGTH) if plate > 0 else "")
	return "Hold B: nail on a board (%d of %d)" % [boards, Config.BOARDS_MOST]


func add_board(player: Player) -> void:
	if why_no_board(player.bag) != "":
		return
	if takes_plate(player.bag):
		_add_plate(player)
		return
	player.bag.take("planks")
	player.bag.take("nails")
	Sounds.play_at(self, middle(), "nail")
	Noises.make(get_tree(), middle(), Config.NOISE_NAIL * player.hands())
	_set_boards(mini(boards + 1, Config.BOARDS_MOST))


func _set_boards(count: int) -> void:
	boards = count
	board_left = Config.BOARD_STRENGTH if boards > 0 else 0
	_board_shape.set_deferred("disabled", not is_closed_up())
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
	_offer()
	changed.emit()


## E has something to do here only when it is boarded or broken.
func _offer() -> void:
	if is_closed_up() or (is_window and glass == 0) or (not is_window and not door_is_there()):
		add_to_group("usable")
	else:
		remove_from_group("usable")


func can_use(player: Player) -> bool:
	return is_closed_up() or (passable if is_window else player.bag.count("door") > 0)


func prompt(_player: Player) -> String:
	return "Hold E: take the iron plate off" if plate > 0 else "Hold E: pull a board off" if boards > 0 else "Hold E: climb through" if is_window else "Hold E: hang the door"


func time() -> float:
	return Config.UNBOARD_TIME if is_closed_up() else Config.CLIMB_TIME


func use(player: Player) -> void:
	if plate > 0:
		if plate > Config.PLATE_STRENGTH / 2 and not player.bag.add("plate"): # a bent one is of no use
			player.says.emit("Your backpack is full")
			return
		Sounds.play_at(self, middle(), "clang")
		Noises.make(get_tree(), middle(), Config.NOISE_DOOR * player.hands())
		_set_plate(0)
	elif boards > 0:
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
