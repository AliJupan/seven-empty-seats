class_name OpenWorld
extends Node3D
## The endless world. It is made of square areas, which are built ahead of
## the survivor, a little in every frame, and taken away behind them. What
## has changed in an area is kept in `states`.
##
## Areas close by are "live" as well: they have a grid of ways and zombies.

const AROUND: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const SEARCHES := 3 # ways looked for in one physics frame

var number := 0
static var default_view := Config.VIEW # tests make it 0, for one area only
var view := default_view # how far away areas are built
var places := {} # tile -> TownBuilder
var grids := {} # tile -> TownGrid, only where it is live
var states := {} # tile -> what has changed there
var seen := {} # tiles for the map
var rumors := {} # tiles with a rare place one has read about
var clock: DayClock
var horde: Horde
var homestead := Homestead.new()
var slowest := 0.0 # milliseconds, for the debug view
var _tasks := {} # tile -> [task, grid]
var _going: Array[TownBuilder] = []
var _next := 0.0
var _lamps := -1.0
var _far := Node3D.new() # ground and mountains, always around the survivor
var _frame := -1
var _used := 0
var _big := {}
var _big_for := -1


func _ready() -> void:
	homestead.world = self
	add_child(_far)
	Backdrop.fill(_far)


func _exit_tree() -> void:
	for task: Array in _tasks.values():
		WorkerThreadPool.wait_for_task_completion(task[0])
	_tasks.clear()


# What is where. This needs nothing to be built.

static func tile_of(at: Vector3) -> Vector2i:
	return Vector2i((Vector2(at.x, at.z) / Config.TILE).round())


static func middle_of(tile: Vector2i) -> Vector3:
	return Vector3(tile.x, 0, tile.y) * Config.TILE


## How far a point is from an area. 0 inside it
static func gap_to(at: Vector3, tile: Vector2i) -> float:
	var off := (Vector2(at.x, at.z) - Vector2(tile) * Config.TILE).abs() - Vector2.ONE * Config.TILE / 2
	return off.max(Vector2.ZERO).length()


func kind_of(tile: Vector2i) -> String:
	if tile == Vector2i.ZERO:
		return "town"
	var roll := _roll([number, tile.x, tile.y])
	for kind: String in Config.KINDS:
		roll -= Config.KINDS[kind]
		# The next town is a journey away.
		if roll < 0 and not (kind == "town" and maxi(absi(tile.x), absi(tile.y)) < 2):
			return kind
	return "forest"


func road_between(a: Vector2i, b: Vector2i) -> bool:
	for tile: Vector2i in [a, b]:
		if kind_of(tile) in ["town", "village"]:
			return true
	var first := a if a < b else b
	var second := b if a < b else a
	return _roll([number, first.x, first.y, second.x, second.y, "road"]) < Config.ROAD_CHANCE


func exits_of(tile: Vector2i) -> Array[Vector2i]:
	var exits: Array[Vector2i] = []
	for way in AROUND:
		if road_between(tile, tile + way):
			exits.append(way)
	return exits


func name_of(tile: Vector2i) -> String:
	var first := ["Stein", "Kalt", "Ober", "Tannen", "Silber", "Raben", "Winter", "Hoch", "Wolfs", "Eis", "Birken", "Nebel"]
	var last := {"town": ["stadt", "berg", "burg"], "village": ["dorf", "bach", "heim"], "farm": ["hof"], "lake": ["see"], "forest": ["wald"]}[kind_of(tile)] as Array
	return first[int(_roll([number, tile.x, tile.y, "a"]) * first.size())] + last[int(_roll([number, tile.x, tile.y, "b"]) * last.size())]


func _roll(of: Array) -> float:
	return float(posmod(hash(of), 100003)) / 100003.0


func plan_of(tile: Vector2i) -> TownPlan:
	var own := number if tile == Vector2i.ZERO else hash([number, tile.x, tile.y, "plan"])
	return TownPlan.new(own, kind_of(tile), tile, exits_of(tile), landmark_of(tile))


## The places there is only one of: tile -> which
func big_places() -> Dictionary:
	if _big_for == number:
		return _big
	_big_for = number
	_big = {}
	for what: String in Config.BIG_PLACES:
		var rules: Dictionary = Config.BIG_PLACES[what]
		var best := Vector2i.ZERO
		var highest := -1.0
		for x in range(-rules.to, rules.to + 1):
			for y in range(-rules.to, rules.to + 1):
				var tile := Vector2i(x, y)
				if maxi(absi(x), absi(y)) < rules.from or _big.has(tile) or kind_of(tile) not in rules.kinds or _common_landmark(tile) != "":
					continue
				var roll := _roll([number, x, y, what])
				if roll > highest:
					highest = roll
					best = tile
		if best != Vector2i.ZERO:
			_big[best] = what
	return _big


## The rare place in an area, or ""
func landmark_of(tile: Vector2i) -> String:
	return big_places().get(tile, _common_landmark(tile))


func _common_landmark(tile: Vector2i) -> String:
	if maxi(absi(tile.x), absi(tile.y)) < 2 or kind_of(tile) in ["town", "village"] or _roll([number, tile.x, tile.y, "rare"]) > Config.LANDMARK_CHANCE:
		return ""
	return Config.LANDMARKS[int(_roll([number, tile.x, tile.y, "which"]) * Config.LANDMARKS.size())]


## Whether a pack of wolves lives there
func has_wolves(tile: Vector2i) -> bool:
	return tile != Vector2i.ZERO and _roll([number, tile.x, tile.y, "wolves"]) < float(Config.WOLVES.get(kind_of(tile), 0.0))


## A note tells of the nearest rare place that isn't known yet.
## The sentence, or "" when there is none. `by` begins it.
func tell_rumor(player: Player, by := "You find a note about") -> String:
	var here := tile_of(player.global_position)
	for ring in range(1, Config.RUMOR_FAR + 1):
		for x in range(-ring, ring + 1):
			for y in range(-ring, ring + 1):
				var tile := here + Vector2i(x, y)
				var what := landmark_of(tile)
				if maxi(absi(x), absi(y)) != ring or what == "" or rumors.has(tile) or seen.has(tile):
					continue
				rumors[tile] = true
				return "%s %s in the %s. It is on your map" % [by, Landmarks.name_of(what), Horde.side_of(Vector3(x, 0, y))]
	return ""


## All rare places around an area are on the map now. How many were new
func reveal(around: Vector2i, far: int) -> int:
	var many := 0
	for x in range(-far, far + 1):
		for y in range(-far, far + 1):
			var tile := around + Vector2i(x, y)
			if landmark_of(tile) != "" and not rumors.has(tile) and not seen.has(tile):
				rumors[tile] = true
				many += 1
	return many


func in_mine(at: Vector3) -> bool:
	var place: TownBuilder = places.get(tile_of(at))
	return place != null and place.done and place.in_mine(at)


# Building and taking away

func _process(delta: float) -> void:
	var at := horde.player.global_position
	_far.position = Vector3(snappedf(at.x, 4.0), 0, snappedf(at.z, 4.0))
	_next -= delta
	if _next <= 0:
		_next = 0.25
		look_around(at)
	_finish_grids()
	_build(at, Config.BUILD_BUDGET)


func look_around(at: Vector3) -> void:
	var here := tile_of(at)
	if not seen.has(here):
		seen[here] = true
		if here != Vector2i.ZERO:
			horde.player.says.emit("You reach " + name_of(here))
			if landmark_of(here) != "":
				horde.player.says.emit("There is %s somewhere around here" % Landmarks.name_of(landmark_of(here)))
	for x in range(-2, 3):
		for y in range(-2, 3):
			var tile := here + Vector2i(x, y)
			if not places.has(tile) and gap_to(at, tile) <= view:
				_begin(tile)
	for tile: Vector2i in places.keys():
		var gap := gap_to(at, tile)
		if gap > view + Config.VIEW_SPARE:
			_take_away(tile)
		elif places[tile].done and gap < Config.LIVE and not grids.has(tile) and not _tasks.has(tile):
			_begin_grid(tile)
		elif grids.has(tile) and gap > Config.LIVE + Config.VIEW_SPARE:
			horde.stow(tile)
			grids.erase(tile)
	horde.stow_strays()


func _begin(tile: Vector2i) -> void:
	var place := TownBuilder.new()
	place.process_mode = Node.PROCESS_MODE_PAUSABLE
	places[tile] = place
	add_child(place)
	place.prepare(plan_of(tile))


func _build(at: Vector3, budget: float) -> void:
	var begun := Time.get_ticks_usec()
	var waiting := places.keys().filter(func(tile: Vector2i) -> bool: return not places[tile].done)
	waiting.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return gap_to(at, a) < gap_to(at, b))
	while Time.get_ticks_usec() - begun < budget * 1000.0:
		if not waiting.is_empty():
			if places[waiting[0]].step():
				_restore(waiting.pop_front())
		elif not _going.is_empty():
			if _going[0].vanish_a_little():
				_going.pop_front().queue_free()
		else:
			break
	slowest = maxf(slowest * 0.995, (Time.get_ticks_usec() - begun) / 1000.0)


func _begin_grid(tile: Vector2i) -> void:
	var grid := TownGrid.new(places[tile])
	_tasks[tile] = [WorkerThreadPool.add_task(grid.lay), grid]


func _finish_grids(wait := false) -> void:
	for tile: Vector2i in _tasks.keys():
		if not wait and not WorkerThreadPool.is_task_completed(_tasks[tile][0]):
			continue
		WorkerThreadPool.wait_for_task_completion(_tasks[tile][0])
		var grid: TownGrid = _tasks[tile][1]
		_tasks.erase(tile)
		if places.has(tile):
			grid.adopt()
			for wall: Wall in homestead.walls.values():
				grid.put(wall)
			for car: Car in get_tree().get_nodes_in_group("cars"):
				if car.driver == null and gap_to(car.global_position, tile) < 3.0:
					grid.park(car, car.global_transform.translated(Vector3.UP * 0.9), Car.HALF)
			grids[tile] = grid
			horde.populate(tile)


## Everything that is close, at once. For the start of a game
func settle(at: Vector3) -> void:
	look_around(at)
	for tile: Vector2i in places.keys():
		if gap_to(at, tile) < Config.LIVE:
			while not places[tile].done:
				if places[tile].step():
					_restore(tile)
	look_around(at)
	_finish_grids(true)


func _take_away(tile: Vector2i) -> void:
	if grids.has(tile):
		horde.stow(tile)
		grids.erase(tile)
	var place: TownBuilder = places[tile]
	if place.done:
		_keep(tile)
		for thing in _things_in(tile):
			if thing is Car:
				unpark(thing)
			thing.free()
	places.erase(tile)
	place.leave()
	_going.append(place)


# What has changed

func state(tile: Vector2i) -> Dictionary:
	if not states.has(tile):
		states[tile] = {}
	return states[tile]


func _things_in(tile: Vector2i) -> Array:
	var found := []
	for group: String in ["chests", "spikes", "snares", "piles", "campfires", "built", "cars"]:
		found.append_array(get_tree().get_nodes_in_group(group).filter(func(thing: Node3D) -> bool: return tile_of(thing.global_position) == tile))
	return found


func _keep(tile: Vector2i) -> void:
	var now := state(tile)
	now.merge(places[tile].to_dict(), true)
	now.time = clock.total()
	now.things = _things_in(tile).map(func(thing: Node3D) -> Dictionary: return thing.to_dict())


func _restore(tile: Vector2i) -> void:
	var before := state(tile)
	var jeep: Dictionary = places[tile].plan.jeep
	if not jeep.is_empty() and not before.has("jeep"):
		before.jeep = true
		horde.player.stand(Car.new(), Vector3(jeep.at.x, 0, jeep.at.y), jeep.turn)
	if not before.has("time"):
		return
	places[tile].from_dict(before, clock.total() - float(before.time))
	for one: Dictionary in before.things:
		var thing: Node3D = Placing.make(one.thing) if one.has("thing") else Car.new() if one.has("car") else Chest.new() if one.has("holds") else Snare.new() if one.has("ready") else Pile.new() if one.has("pile") else Campfire.new() if one.has("burns") else Spikes.new()
		thing.from_dict(one)
		if "player" in thing:
			thing.player = horde.player
		if thing is Campfire: # it went on burning
			thing.left = maxf(0.0, thing.left - (clock.total() - float(before.time)))
		if thing is Lamp:
			thing.pass_away(clock.total() - float(before.time))
		horde.player.stand(thing, SaveGame.vector(one.at), one.turn)


func to_dict() -> Dictionary:
	for tile: Vector2i in places:
		if places[tile].done:
			_keep(tile)
	for tile: Vector2i in grids:
		horde.count_in(tile)
	var kept := {}
	for tile: Vector2i in states:
		kept["%d %d" % [tile.x, tile.y]] = states[tile]
	return {"number": number, "states": kept, "seen": seen.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y]),
		"rumors": rumors.keys().map(func(t: Vector2i) -> Array: return [t.x, t.y])}


func from_dict(data: Dictionary) -> void:
	number = int(data.number)
	for key: String in data.states:
		var parts := key.split(" ")
		states[Vector2i(int(parts[0]), int(parts[1]))] = data.states[key]
	for tile: Array in data.seen:
		seen[Vector2i(int(tile[0]), int(tile[1]))] = true
	for tile: Array in data.get("rumors", []):
		rumors[Vector2i(int(tile[0]), int(tile[1]))] = true


# Houses and lamps

## [area, number of the house] around a point, or empty outside
func home_at(at: Vector3) -> Array:
	var place: TownBuilder = places.get(tile_of(at))
	if place == null or not place.done:
		return []
	var house := place.plan.house_at(Vector2(at.x, at.z))
	return [] if house < 0 else [place, house]


## The stairs of the house around a point, or null
func stairs_at(at: Vector3) -> Stairs:
	var home := home_at(at)
	return null if home.is_empty() else home[0].stairs[home[1]]


## Fires go on burning while you sleep.
func burn(seconds: float) -> void:
	for place: TownBuilder in places.values():
		for stove in place.stoves:
			stove.left = maxf(0.0, stove.left - seconds)
	for fire: Campfire in get_tree().get_nodes_in_group("campfires"):
		fire.burn(seconds)
	for lamp: Lamp in get_tree().get_nodes_in_group("post_lamps"):
		lamp.burn(seconds)


func set_lamps(power: float) -> void:
	if absf(power - _lamps) < 0.004 and _lamps >= 0:
		return
	_lamps = power
	for place: TownBuilder in places.values():
		place.set_lamps(power)


func lamp_power() -> float:
	return maxf(_lamps, 0.0)


## Zombies go around a car that stands, but not after one that drives.
func park(car: Car) -> void:
	for tile: Vector2i in grids:
		if gap_to(car.global_position, tile) < 3.0:
			grids[tile].park(car, car.global_transform.translated(Vector3.UP * 0.9), Car.HALF)


func unpark(car: Car) -> void:
	for tile: Vector2i in grids:
		grids[tile].unpark(car, places[tile])


# Ways, across all live areas

func is_free(at: Vector3) -> bool:
	var grid: TownGrid = grids.get(tile_of(at))
	return grid == null or grid.is_free(at)


## The closest place where one can stand
func near_free(at: Vector3) -> Vector3:
	var grid: TownGrid = grids.get(tile_of(at))
	return at if grid == null else grid.point(grid.free_near(at))


func opening_at(at: Vector3) -> Opening:
	var grid: TownGrid = grids.get(tile_of(at))
	return null if grid == null else grid.opening_at(at)


func straight(from: Vector3, to: Vector3) -> bool:
	var grid: TownGrid = grids.get(tile_of(from))
	if grid and tile_of(from) == tile_of(to):
		return grid.straight(from, to)
	var way := Vector3(to.x - from.x, 0, to.z - from.z)
	var steps := ceili(way.length() / 0.25)
	for i in range(2, steps + 1):
		var at := from + way * (float(i) / steps)
		var opening := opening_at(at)
		if (opening and (opening.is_window or opening.holds())) or not is_free(at):
			return false
	return true


## False when this frame has done enough searching. Ask again in the next.
func may_search() -> bool:
	var now := Engine.get_physics_frames()
	if now != _frame:
		_frame = now
		_used = 0
	_used += 1
	return _used <= SEARCHES


## The way, or the first part of it: up to just across the edge of this area
func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var here := tile_of(from)
	var grid: TownGrid = grids.get(here)
	if grid == null:
		return PackedVector3Array([to])
	if tile_of(to) == here:
		return grid.path(from, to)
	var inner := AABB(middle_of(here) - Vector3(1, 0, 1) * (Config.TILE / 2 - 0.6), Vector3(1, 0, 1) * (Config.TILE - 1.2))
	var way := Vector3(to.x - from.x, 0, to.z - from.z)
	var share := 1.0
	for axis: int in [0, 2]:
		if absf(way[axis]) > 0.01:
			var edge := inner.end[axis] if way[axis] > 0 else inner.position[axis]
			share = minf(share, maxf(0.0, (edge - from[axis]) / way[axis]))
	var points := grid.path(from, from + way * share)
	points.append(from + way * share + way.normalized() * 2.5)
	return points
