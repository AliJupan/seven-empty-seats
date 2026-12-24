class_name Tracks
extends MultiMeshInstance3D
## Footprints in the snow. Zombies that come across them follow them. Roads
## are trodden already and take none, and a blizzard covers them.

var prints: Array[Dictionary] = [] # at, turn, worn. The oldest first
var first := 0 # the number of the oldest: numbers only ever go up
var player: Player
var world: OpenWorld
var _worn := 0.0 # goes up with time, and faster in a blizzard
var _last := Vector3.INF
var _left := false


func _init() -> void:
	var foot := SphereMesh.new()
	foot.radius = 0.5
	foot.height = 1.0
	foot.radial_segments = 10
	foot.rings = 4
	foot.material = Paints.plain(Color(0.6, 0.69, 0.82))
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = foot
	multimesh.instance_count = Config.PRINTS_MOST
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -100000.0, Vector3.ONE * 200000.0)


func update(delta: float, storm: float) -> void:
	_worn += delta * lerpf(1.0, Config.PRINTS_STORM, storm)
	var changed := false
	while not prints.is_empty() and _worn - float(prints[0].worn) > Config.PRINTS_LAST:
		prints.pop_front()
		first += 1
		changed = true
	var at := player.global_position
	if player.car or _last == Vector3.INF or _last.distance_to(at) > 3.0: # the start, or through a window
		_last = at
	elif _last.distance_to(at) > Config.PRINTS_EVERY and player.is_on_floor():
		var way := at - _last
		_last = at
		if _takes_prints(at):
			_left = not _left
			var turn := atan2(-way.x, -way.z)
			var side := Basis(Vector3.UP, turn) * Vector3(-0.12 if _left else 0.12, 0, 0)
			prints.append({"at": Vector3(at.x, 0.0, at.z) + side, "turn": turn, "worn": _worn})
			if prints.size() > Config.PRINTS_MOST:
				prints.pop_front()
				first += 1
			changed = true
	if changed:
		_draw_all()


func _takes_prints(at: Vector3) -> bool:
	if at.y > 0.5 or not world.home_at(at).is_empty():
		return false
	var place: TownBuilder = world.places.get(OpenWorld.tile_of(at))
	return place != null and not place.plan.roads.any(func(road: Rect2) -> bool: return road.has_point(Vector2(at.x, at.z)))


## The number of the newest footprint close to a point, or -1
func near(at: Vector3) -> int:
	for i in range(prints.size() - 1, -1, -1):
		if prints[i].at.distance_squared_to(at) < Config.PRINTS_FELT * Config.PRINTS_FELT:
			return first + i
	return -1


## Where that footprint and those after it lead: a few further on. INF at the end
func after(number: int) -> Vector3:
	var i := number - first + 1
	return prints[mini(i + 3, prints.size() - 1)].at if i >= 0 and i < prints.size() else Vector3.INF


func _draw_all() -> void:
	multimesh.visible_instance_count = prints.size()
	for i in prints.size():
		var one := prints[i]
		var turn := Basis(Vector3.UP, one.turn) * Basis.from_scale(Vector3(0.12, 0.016, 0.3))
		multimesh.set_instance_transform(i, Transform3D(turn, one.at))


func to_dict() -> Dictionary:
	return {"prints": prints.map(func(one: Dictionary) -> Array:
		return [snappedf(one.at.x, 0.01), snappedf(one.at.z, 0.01), snappedf(one.turn, 0.01), snappedf(_worn - one.worn, 0.1)])}


func from_dict(data: Dictionary) -> void:
	prints.clear()
	for one: Array in data.prints:
		prints.append({"at": Vector3(one[0], 0, one[1]), "turn": float(one[2]), "worn": _worn - float(one[3])})
	_draw_all()
