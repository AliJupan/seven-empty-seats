class_name Events
extends Node3D
## The big things that happen in the world. Every seventh evening a huge
## horde comes, which is known a day before. And now and then a plane drops
## supplies, mostly far away. Its red smoke draws zombies: the sooner one is there,
## the fewer have come.

var horde: Horde
var world: OpenWorld
var clock: DayClock
var player: Player

# The horde
var night := 0 # the day on whose evening the next one comes
var from := randf() * TAU # the way they come from
var told := 0 # 1: a day before, 2: just before
var waves := 0 # still to come
var _wave_at := 0.0
var _call := 0.0

# The drop: empty, or tile, at, time (when it falls), landed, guards, spot
var drop := {}
var next_drop := randf_range(Config.DROP_FIRST, Config.DROP_FIRST + 0.8) * Weather.day_long()
var drop_known := false # the survivor has seen the plane, or heard of it on the radio
var crate: SupplyCrate = null


func _ready() -> void:
	if night == 0:
		night = next_night(clock.day, clock.hour)


## The next evening of a horde. One needs at least a day to get ready.
static func next_night(day: int, hour: float) -> int:
	var next := ceili(float(day) / Config.HORDE_EVERY) * Config.HORDE_EVERY
	return next if next > day or (next == day and hour < 1.0) else next + Config.HORDE_EVERY


static func horde_size(day: int) -> int:
	return mini(Config.HORDE_SIZE + Config.HORDE_MORE * (day / Config.HORDE_EVERY - 1), Config.HORDE_MOST)


func arrives() -> float:
	return (night - 1 + Config.HORDE_HOUR / 24.0) * Weather.day_long()


func way() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, from)


## From the first wave until the last of them are dead or gone
func is_on() -> bool:
	return told == 3


func update(delta: float) -> void:
	if Weather.calm:
		return
	_update_horde(delta)
	horde.big_one = is_on()
	_update_drop()


# The horde

func _update_horde(delta: float) -> void:
	var now := clock.total()
	var left := arrives() - now
	if told == 0 and left < Config.HORDE_WARNS * Weather.day_long():
		told = 1
		_tell("Birds flee from the %s. A huge horde will be here %s" % [Horde.side_of(way()), "tomorrow evening" if clock.day < night else "this evening"])
	elif told == 1 and left < Config.HORDE_NEAR / 24.0 * Weather.day_long():
		told = 2
		Sounds.play_at(player, player.global_position + way() * 80.0, "crowd")
		_tell("The ground trembles. The horde is close, in the %s!" % Horde.side_of(way()))
	elif told == 2 and left <= 0:
		told = 3
		waves = Config.HORDE_WAVES
		_wave_at = now
	if told != 3:
		return
	if waves > 0 and now >= _wave_at:
		if _send_wave() > 0:
			waves -= 1
			_wave_at = now + Config.HORDE_PAUSE
		else:
			_wave_at = now + 5.0 # no room for them at the moment
	_call -= delta
	if _call <= 0: # they know where you are
		_call = Config.HORDE_CALLS
		var lures := get_tree().get_nodes_in_group("lures")
		for zombie in those():
			if lures.any(func(lure: Lure) -> bool: return lure.calls(zombie.global_position)):
				continue # they hear only that now
			if zombie.global_position.distance_to(player.global_position) < 60.0 or not zombie.hunts():
				zombie.hear(player.global_position, INF)
	var morning := clock.day > night and clock.hour >= Config.SUNRISE
	if morning or (waves == 0 and those().is_empty()):
		_end_horde(morning)


func those() -> Array:
	return get_tree().get_nodes_in_group("zombies").filter(func(z: Zombie) -> bool: return z.of_horde)


func _send_wave() -> int:
	var many := mini(ceili(float(horde_size(night)) / Config.HORDE_WAVES), Config.ZOMBIES_MOST + Config.GROUP_MOST - horde.alive())
	var here := player.global_position
	for i in 40:
		var turned := way().rotated(Vector3.UP, randf_range(-0.2, 0.2) * (1.0 + i * 0.1))
		var start := here + turned * Config.GROUP_FROM
		if not horde.is_meadow(start):
			continue
		var sent := 0
		for k in maxi(many, 0) * 4:
			var at := start + Vector3(randf_range(-11, 11), 0, randf_range(-11, 11))
			if sent == many or not horde.is_meadow(at):
				continue
			var zombie := horde.add(at, -1, Config.sort_on(clock.day, randf()))
			zombie.of_horde = true
			zombie.march(world.near_free(here))
			sent += 1
		if sent > 0:
			Sounds.play_at(player, start + Vector3.UP * 2, "crowd")
			var first := waves == Config.HORDE_WAVES
			_tell("The horde is here!" if first else "The last of them are coming" if waves == 1 else "More of them are coming")
		return sent
	return 0


func _end_horde(morning: bool) -> void:
	for zombie in those():
		zombie.of_horde = false
	told = 0
	waves = 0
	night += Config.HORDE_EVERY
	from = randf() * TAU
	var points := player.skills.earn(Config.HORDE_POINTS)
	player.says.emit(("The sun rises, and the horde moves on" if morning else "The horde is beaten") + (". You earn %d skill points" % points if points > 0 else ""))


func _tell(words: String) -> void:
	player.wake(words)
	player.says.emit(words)


# The drop

var close_drops := Config.DROP_CLOSE
var _plane: SupplyPlane = null


func _update_drop() -> void:
	var now := clock.total()
	if drop.is_empty():
		if now > next_drop - Config.DROP_PLANNED * Weather.day_long():
			_plan_drop()
		return
	if not drop.landed and PlaneShape.prepare():
		return
	if not drop.landed and now >= drop.time:
		drop.landed = true
		if now - float(drop.time) < 60.0:
			if drop.get("close", false) and not drop_known: # the survivor has walked on since it was planned
				var at := _close_spot()
				if at != Vector2.INF:
					drop.at = [at.x, 0.0, at.y]
			_fly()
	if not drop.landed:
		return
	if is_instance_valid(_plane) and not _plane.has_landed: # it still hangs in the sky
		return
	if crate == null:
		_put_crate()
	var tile := drop_tile()
	if world.grids.has(tile):
		_bring_guards(tile)
	if crate.is_empty_now():
		_forget_drop("")
	elif now - float(drop.time) > Config.DROP_LASTS * Weather.day_long() and crate.global_position.distance_to(player.global_position) > 60.0:
		_forget_drop("The red smoke is gone. The snow has buried the supplies" if drop_known else "")


func drop_tile() -> Vector2i:
	return OpenWorld.tile_of(SaveGame.vector(drop.at))


## Where and when. The radio knows it earlier than anyone else.
func _plan_drop() -> void:
	var near := _close_spot() if randf() < close_drops else Vector2.INF
	if near != Vector2.INF:
		_set_drop(near, true)
		return
	var here := OpenWorld.tile_of(player.global_position)
	for i in 60:
		var tile := here + Vector2i(randi_range(-Config.DROP_FAR, Config.DROP_FAR), randi_range(-Config.DROP_FAR, Config.DROP_FAR))
		var away := maxi(absi(tile.x - here.x), absi(tile.y - here.y))
		if away < 2 or world.kind_of(tile) in ["town", "village"] or world.landmark_of(tile) != "":
			continue
		var at := open_spot(world.plan_of(tile), randi())
		if at == Vector2.INF:
			continue
		_set_drop(at, false)
		return


func _set_drop(at: Vector2, close: bool) -> void:
	var time := next_drop
	var hour := fposmod(time / Weather.day_long(), 1.0) * 24.0
	if hour < Config.DROP_HOURS.x or hour > Config.DROP_HOURS.y: # one must be able to see it
		time += fposmod(Config.DROP_HOURS.x + randf() * 2.0 - hour, 24.0) / 24.0 * Weather.day_long()
	drop = {"at": [at.x, 0.0, at.y], "time": time, "landed": false, "guards": 0, "seed": randi(), "close": close}
	drop_known = false


## So near that one can watch the parachute come down
func _close_spot() -> Vector2:
	var plans := {}
	for i in 80:
		var at := player.global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(Config.DROP_NEAR.x, Config.DROP_NEAR.y)
		var tile := OpenWorld.tile_of(at)
		if world.landmark_of(tile) != "":
			continue
		if not plans.has(tile):
			plans[tile] = world.plan_of(tile)
		if is_clearing(plans[tile], Vector2(at.x, at.z)) and _is_unused(at):
			return Vector2(at.x, at.z)
	return Vector2.INF


## Nothing the survivor has built or parked is there
func _is_unused(at: Vector3) -> bool:
	if world.grids.has(OpenWorld.tile_of(at)):
		for i in 8:
			if not horde.is_meadow(at + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 8) * 2.5):
				return false
	for group: String in ["chests", "spikes", "snares", "piles", "campfires", "built", "cars"]:
		for one in get_tree().get_nodes_in_group(group):
			if one is Node3D and one.global_position.distance_to(at) < 8.0:
				return false
	return true


## A clearing with nothing in the way
static func open_spot(plan: TownPlan, number: int) -> Vector2:
	var dice := RandomNumberGenerator.new()
	dice.seed = number
	for i in 300:
		var at := plan.origin + Vector2(dice.randf_range(-100, 100), dice.randf_range(-100, 100))
		if is_clearing(plan, at):
			return at
	return Vector2.INF


static func is_clearing(plan: TownPlan, at: Vector2) -> bool:
	return plan.is_free(at, 4.0) and plan._is_open(at) \
			and plan.trees.all(func(tree: Dictionary) -> bool: return tree.at.distance_squared_to(at) > 20.0) \
			and plan.rocks.all(func(rock: Dictionary) -> bool: return rock.at.distance_squared_to(at) > 12.0) \
			and plan.extras.all(func(one: Dictionary) -> bool: return one.at.distance_to(at) > 6.0)


## The plane passes over the survivor on its way.
func _fly() -> void:
	var goal := SaveGame.vector(drop.at)
	var side := Horde.side_of((goal - player.global_position) * Vector3(1, 0, 1))
	drop_known = true
	_plane = SupplyPlane.new(player.global_position, goal)
	add_child(_plane)
	var close := goal.distance_to(player.global_position) <= Config.DROP_NEAR.y + 5.0
	_tell("A plane! It drops supplies %s the %s. It is on your map" % ["close by, in" if close else "in", side])


func _put_crate() -> void:
	crate = SupplyCrate.new(int(drop.seed))
	crate.position = SaveGame.vector(drop.at)
	if drop.has("spot"):
		crate.spot.from_dict(drop.spot)
	add_child(crate)
	if is_instance_valid(_plane): # its cloth still sinks down
		crate.arrive(_plane)
	var off := (player.global_position - crate.position) * Vector3(1, 0, 1)
	if off.length() < 1.6: # nobody gets stuck in it
		player.global_position += (off.normalized() if off.length() > 0.1 else Vector3.BACK) * 1.8 - off


## Whoever was drawn by the smoke before the survivor came
func _bring_guards(tile: Vector2i) -> void:
	var hours := (clock.total() - float(drop.time)) / Weather.day_long() * 24.0
	var wanted := mini(Config.DROP_GUARDS + int(hours * Config.DROP_GUARDS_HOUR), Config.DROP_GUARDS_MOST)
	var near := crate.global_position.distance_to(player.global_position) < Config.DROP_GUARDS_WALK
	while int(drop.guards) < wanted:
		drop.guards = int(drop.guards) + 1
		var middle := crate.global_position
		for i in 30:
			var at := middle + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * (randf_range(55.0, 75.0) if near else randf_range(5.0, 18.0))
			if OpenWorld.tile_of(at) == tile and horde.is_meadow(at) and at.distance_to(player.global_position) > (60.0 if near and i < 20 else Config.ZOMBIE_CLEAR_START):
				var zombie := horde.add(at, -1, Config.sort_on(clock.day, randf()))
				if near: # they walk in, and one sees them come
					zombie.march(world.near_free(middle + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))))
				break


func _forget_drop(words: String) -> void:
	if words != "":
		player.says.emit(words)
	crate.queue_free()
	crate = null
	drop = {}
	drop_known = false
	next_drop = clock.total() + randf_range(Config.DROP_PAUSE, Config.DROP_PAUSE * 1.7) * Weather.day_long()


func to_dict() -> Dictionary:
	if crate and not drop.is_empty():
		drop.spot = crate.spot.to_dict()
	return {"night": night, "from": from, "told": told, "waves": waves, "wave_at": _wave_at,
		"drop": drop.duplicate(true), "next_drop": next_drop, "drop_known": drop_known}


func from_dict(data: Dictionary) -> void:
	night = int(data.night)
	from = float(data.from)
	told = int(data.told)
	waves = int(data.waves)
	_wave_at = float(data.wave_at)
	drop = data.drop
	next_drop = float(data.next_drop)
	drop_known = data.drop_known


## In a game from before there were events, nothing comes at once.
func start_late() -> void:
	next_drop = clock.total() + randf_range(0.4, 1.2) * Weather.day_long()
