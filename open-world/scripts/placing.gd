class_name Placing
extends Node3D
## Picking a place before something is built: a see-through picture of it that
## follows where you look, green where it can stand and red where it can't.
## What it is made of is only used up when it is finished.

const SIZES := {"chest": Vector3(1.06, 0.6, 0.62), "spikes": Vector3(1.2, 0.25, 0.85), "snare": Vector3(0.7, 0.6, 0.12), "campfire": Vector3(1.1, 0.5, 1.1),
	"wall": Vector3(1.7, 2.1, 0.12), "slit": Vector3(1.7, 2.1, 0.12), "gate": Vector3(1.7, 2.1, 0.12), "roof": Vector3(1.8, 0.1, 1.8), "bed": Vector3(1.0, 0.5, 2.0), "planter": Vector3(2.0, 0.5, 1.0),
	"lure": Vector3(0.6, 1.2, 0.6), "lamp": Vector3(0.6, 1.8, 0.6)}
const GREEN := Color(0.1, 0.8, 0.3, 0.75)
const RED := Color(0.95, 0.15, 0.1, 0.75)

var id := ""
var builds := false # from materials. Otherwise it is ready in the backpack
var why := "" # it can't stand here
var fixed := false # the place is chosen, and the work goes on
var turn := 0.0 # turned by hand, on top of where you look
var player: Player
var _doorway: Opening = null
var _paint := StandardMaterial3D.new()
var _hammer := 0.0


func _init(who: Player, what: String, from_materials: bool) -> void:
	player = who
	id = what
	builds = from_materials
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# The picture is the thing itself, without anything that works.
	var thing := make(id)
	for part in thing.get_children():
		if part is MeshInstance3D and part.visible:
			thing.remove_child(part)
			add_child(part)
			part.material_override = _paint
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	thing.free()


static func make(what: String) -> Node3D:
	match what:
		"chest": return Chest.new()
		"snare": return Snare.new()
		"door": return Door.new()
		"campfire": return Campfire.new()
		"wall", "slit", "gate": return Wall.new(what)
		"roof": return Roof.new()
		"bed": return Bunk.new()
		"planter": return Planter.new()
		"lure": return Lure.new()
		"lamp": return Lamp.new()
	return Spikes.new()


func seconds() -> float:
	return Config.BUILD_TIME[id] * player.pace() if builds else Config.PLACE_TIME


func hint() -> String:
	if fixed:
		return "Building: %s  ·  Right click: stop" % Items.ALL[id].name if builds else ""
	var keys := "Left click: %s  ·  %sRight click: cancel" % ["build it here" if builds else "put it here", "" if id == "door" else "Wheel or R: turn  ·  "]
	return Items.ALL[id].name + "\n" + (why if why != "" else keys)


## Follows the look, until the place is chosen
func follow() -> void:
	if fixed:
		return
	if id == "door":
		_find_doorway()
	else:
		_find_ground()
	_paint.albedo_color = GREEN if why == "" else RED


func fix() -> void:
	if fixed:
		return
	follow()
	if why != "":
		player.says.emit(why)
		return
	fixed = true


## Knocks while the work goes on
func hammer(delta: float) -> void:
	_hammer -= delta
	if not builds or _hammer > 0:
		return
	_hammer = 0.5
	Sounds.play_at(player, global_position + Vector3.UP * 0.3, "stone" if id == "campfire" else "nail")
	Noises.make(get_tree(), global_position, Config.NOISE_CRAFT * player.hands())


## Puts the real thing there. False when what it is made of is gone.
func finish() -> bool:
	if builds:
		if not Recipes.spend(id, player.bag):
			return false
	elif not player.bag.take(id):
		return false
	if id == "door":
		_doorway.hang_door()
		return true
	var thing := make(id)
	if "player" in thing:
		thing.player = player
	if thing is Snare:
		thing.set_up(player.now)
	if thing is Wall:
		thing.complete()
	if thing is Campfire:
		thing.left = Config.FIRE_TIME # with the wood it was built with
	player.stand(thing, global_position, global_rotation.y)
	return true


func _find_doorway() -> void:
	why = "Stand at a doorway without a door"
	_doorway = null
	var least := Config.PLACE_FAR
	for opening: Opening in get_tree().get_nodes_in_group("openings"):
		var gap := opening.middle().distance_to(player.global_position + Vector3.UP)
		if gap < least and opening.takes_door() and not opening.door_is_there():
			least = gap
			_doorway = opening
	visible = _doorway != null
	if _doorway:
		why = "Pull the boards off first" if _doorway.is_closed_up() else ""
		global_transform = _doorway.global_transform * Transform3D(Basis(), Vector3(-_doorway.wide / 2, 0.05, 0))


## Where the middle of the screen meets the floor, but within reach
func _find_ground() -> void:
	var ground := player.global_position.y
	var eye := player.camera.global_position
	var ahead := -player.camera.global_basis.z
	var way := Basis(Vector3.UP, player.look.x) * Vector3(0, 0, -Config.PLACE_FAR)
	if ahead.y < -0.05:
		way = eye + ahead * ((eye.y - ground) / -ahead.y) - player.global_position
	way.y = 0
	# The camera looks past the survivor's shoulder. Behind them is no place.
	var forward := Basis(Vector3.UP, player.look.x) * Vector3.FORWARD
	if way.dot(forward) < Config.PLACE_NEAR:
		way += forward * (Config.PLACE_NEAR - way.dot(forward))
	var at := player.global_position + way.limit_length(Config.PLACE_FAR)
	if Homestead.snaps(id):
		global_transform = Homestead.slot(id, at, player.look.x + turn)
		why = _look_at_slot()
		return
	global_rotation = Vector3(0, player.look.x + turn, 0)
	global_position = at
	why = _look_around(at, ground)


## Turns it by hand: pieces of a house by a quarter
func turn_by(angle: float) -> void:
	turn += signf(angle) * PI / 2 if Homestead.snaps(id) else angle


## Walls, gates and roofs fit onto a grid.
func _look_at_slot() -> String:
	const NO_ROOM := "Something is in the way"
	var world := player.tracks.world
	var at := global_position
	if world.homestead.is_taken(id, global_transform):
		return "There is one already"
	if not world.home_at(at).is_empty():
		return "Build it outside, not in a house"
	if id == "roof":
		if not world.homestead.holds_up(Homestead.cell_of(at)):
			return "A roof needs a wall under it, or one under the next roof"
	else:
		var gap := global_transform.affine_inverse() * player.global_position
		if absf(gap.z) < 0.5 and absf(gap.x) < 1.35:
			return "Step back a little"
		if not player.sees(at - (at - player.global_position).normalized() * 0.2):
			return NO_ROOM
	return "" if _has_room() else NO_ROOM


func _has_room() -> bool:
	var size: Vector3 = SIZES[id]
	var box := BoxShape3D.new()
	box.size = size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = Transform3D(global_basis, global_position + Vector3.UP * (size.y / 2 + 0.06))
	query.collision_mask = 1 | 2 | 8
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _look_around(at: Vector3, ground: float) -> String:
	const NO_ROOM := "There is no room for it here"
	if not player.sees(at):
		return NO_ROOM
	var space := get_world_3d().direct_space_state
	var below := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP, at + Vector3.DOWN * 0.6, 1))
	if below.is_empty() or below.normal.y < 0.95 or absf(below.position.y - ground) > 0.3:
		return NO_ROOM
	global_position.y = below.position.y
	var world := player.tracks.world
	var indoors := not world.home_at(at).is_empty()
	if id in ["chest", "bed"] and not indoors and not world.homestead.roofed(at):
		return "A %s needs a roof over it" % id
	if id == "planter" and indoors:
		return "Potatoes need light. Build it outside"
	if id == "campfire" and indoors:
		return "Not in a house. It would burn down"
	if id == "snare" and (indoors or not Config.GAME.has(world.kind_of(OpenWorld.tile_of(at)))):
		return "No hares come here. Try the forest, a farm or a lake"
	var stairs := world.stairs_at(at)
	if stairs and stairs.needs(global_position):
		return "Keep the stairs free"
	if not _has_room():
		return NO_ROOM
	for other: Node3D in get_tree().get_nodes_in_group("spikes") + get_tree().get_nodes_in_group("snares"):
		if other.global_position.distance_to(global_position) < 0.9:
			return NO_ROOM
	return ""
