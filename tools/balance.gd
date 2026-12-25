extends SceneTree
## Measures how hard the game is, with a computer player who reacts like a
## person. godot --headless --fixed-fps 60 --path . -s res://tools/balance.gd
## With "-- fights", "-- sieges" or "-- food" only that part, and with
## "-- fights brute" only those with a brute.

const STREET := Vector3(0, 0.1, 22)
const REACTS := 0.25 # seconds until the computer player sees a strike coming
const THINKS := 15 # frames between two decisions
const TRIES := 10

var main: Node3D
var player: Player


func _initialize() -> void:
	SaveGame.path = "user://test_balance.json"
	Rucksack.at_start = true
	Weather.calm = true
	Skills.still = true
	Settings.injuries = "injuries" in OS.get_cmdline_user_args()
	OpenWorld.default_view = 0.0
	main = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	player = main.player
	await _frames(5)
	main.world.state(Vector2i.ZERO).grown = 9999
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or "food" in only:
		_food()
		_shots()
	if only.is_empty() or "fights" in only:
		await _fights()
	if only.is_empty() or "wolves" in only:
		await _wolves()
	if only.is_empty() or "hordes" in only:
		await _hordes()
	if only.is_empty() or "sieges" in only:
		await _sieges()
	quit()


## Packs in the forest, against someone who stands their ground
func _wolves() -> void:
	main.clock.hour = 10.0
	var forest := Vector2i.ZERO
	for x in range(-4, 5):
		for y in range(-4, 5):
			if main.world.kind_of(Vector2i(x, y)) == "forest" and (forest == Vector2i.ZERO or Vector2i(x, y).length_squared() < forest.length_squared()):
				forest = Vector2i(x, y)
	var middle := OpenWorld.middle_of(forest) + Vector3(0, 0.1, 0)
	player.global_position = middle
	main.world.settle(middle)
	for i in 400:
		var at := middle + Vector3(fmod(i * 37.0, 160.0) - 80.0, 0, fmod(i * 53.0, 160.0) - 80.0)
		if main.world.places[forest].trees_near(at, 4.0).is_empty() and main.world.is_free(at) and main.world.home_at(at).is_empty():
			middle = at
			break
	for tile: Vector2i in main.world.grids:
		main.world.state(tile).grown = 9999
	for many: int in [3, 4, 5, 6]:
		var line := "%d wolves" % many
		for with: Array in [["idle", {}], ["crowbar", {}], ["axe", {}], ["spear", {}], ["crowbar", {"fighter": 10}]]:
			line += "   %s%s %s" % [with[0], "+" if with[1].size() > 0 else "", await _against_pack(middle, forest, many, with[0], with[1])]
		print(line)


func _against_pack(at: Vector3, tile: Vector2i, many: int, weapon: String, known: Dictionary) -> String:
	var lost := 0.0
	var died := 0
	var time := 0.0
	for i in TRIES:
		_clear()
		for wolf in get_nodes_in_group("animals"):
			wolf.free()
		main.horde.packs.clear()
		player.learn(Skills.new(known))
		player.dead = false
		player.needs.food = 20.0
		player.needs.warmth = 100.0
		player.global_position = at
		player.velocity = Vector3.ZERO
		player.hold("crowbar" if weapon == "idle" else weapon)
		var pack: Pack = main.horde.add_pack(at + Vector3(0, 0, -30).rotated(Vector3.UP, randf() * TAU), many, tile)
		var full := player.health
		var seen := {}
		var frames := 0
		while frames < 60 * 120 and not player.dead and (pack.threatens() or frames < 60):
			await physics_frame
			frames += 1
			if weapon == "idle":
				continue
			var best: Wolf = null
			for wolf in pack.wolves:
				if not is_instance_valid(wolf) or wolf.state == Animal.State.DEAD:
					continue
				seen[wolf] = seen.get(wolf, 0.0) + 1.0 / 60 if wolf.act in [Wolf.Act.CROUCH, Wolf.Act.LEAP, Wolf.Act.LANDED] else randf_range(-0.25, 0.0)
				if wolf.attacks() and (best == null or wolf.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
					best = wolf
			if best == null:
				continue
			var to := best.global_position - player.global_position
			player.look.x = rotate_toward(player.look.x, player.look.x + angle_difference(player.look.x, atan2(-to.x, -to.z)), 7.0 / 60)
			if seen[best] < 0.35: # a person needs a moment
				continue
			if frames % 8 == 0 and to.length() < float(Config.WEAPONS[weapon].reach) + 0.28 and player._faces(best.global_position, 0.5):
				player.hit()
			elif frames % 8 == 0 and best.act == Wolf.Act.CROUCH and to.length() < Config.SHOVE_REACH + 0.2:
				player.shove()
		lost += full - player.health
		time += frames / 60.0
		if player.dead:
			died += 1
	return "%3.0f hp %2d/%d %2.0fs" % [lost / TRIES, died, TRIES, time / TRIES]


## The big horde against someone in a boarded house, who strikes whoever
## gets in and has four bandages. The skills are those of that day.
func _hordes() -> void:
	var number := await _open_house()
	var house: Dictionary = main.plan.houses[number]
	var room := Vector3(house.at.x, 0.1, house.at.y)
	var events: Events = main.events
	main.weather.begins = 1e12
	main.horde.next_group = 1e12
	events.next_drop = 1e12
	for day: int in [7, 14, 28]:
		for how: Array in [["closed doors", 0, 0, "axe"], ["3 boards", 3, 0, "axe"], ["3 boards and spears", 3, 0, "spear"], ["boards, iron and spears", 3, 1, "spear"]]:
			var boards: int = how[1]
			var line := "day %d, %d zombies, %s:" % [day, Events.horde_size(day), how[0]]
			for i in 6:
				_clear()
				var points := Config.SKILL_POINTS + Config.POINTS_A_NIGHT * day
				player.learn(Skills.new({"fighter": mini(10, 1 + points / 2), "runner": mini(10, 1 + points / 4), "survivor": mini(10, 1 + points / 4)}))
				player.dead = false
				player.killed = 0
				player.needs.food = 90.0
				player.needs.warmth = 100.0
				player.global_position = room
				player.velocity = Vector3.ZERO
				player.bag.counts = {"bandage": 4, "axe": 1, "spear": 3}
				player.wear = {}
				player.hold(how[3])
				for opening: Opening in main.town.openings[number]:
					if opening.is_window:
						opening.glass = Config.GLASS_STRENGTH
						opening._glass_shape.disabled = false
					elif not opening.door_is_there():
						opening.hang_door()
					opening._set_plate(0)
					opening._set_boards(boards)
					opening._set_plate(Config.PLATE_STRENGTH * int(how[2]))
				main.clock.day = day
				main.clock.hour = Config.HORDE_HOUR + 0.01
				events.night = day
				events.told = 2
				Weather.calm = false
				var frames := 0
				await _frames(3)
				while frames < 60 * 420 and not player.dead and events.is_on():
					var near: Array[Zombie] = []
					near.assign(events.those().filter(func(z: Zombie) -> bool: return _gap(z) < 5.0 and player.sees(z.global_position)))
					if how[3] == "spear": # inside there is room to swing an axe
						var wanted := "spear" if near.is_empty() else "axe"
						if player.weapon != wanted:
							player.hold(wanted)
					if near.is_empty() and how[3] == "spear" and _spear_through(events.those(), main.town.openings[number]):
						player.needs.food = 90.0
						player.needs.warmth = 100.0
						await physics_frame
						frames += 1
						continue
					if frames % THINKS == 0:
						player.needs.food = 90.0
						player.needs.warmth = 100.0
						_let_go()
						if near.is_empty():
							var back := (room - player.global_position) * Vector3(1, 0, 1)
							if back.length() > 1.0:
								player.look.x = atan2(-back.x, -back.z)
						else:
							_play(near)
						if player.health < player.most_health * 0.45:
							player.consume("bandage")
					await physics_frame
					frames += 1
				Weather.calm = true
				_let_go()
				line += "  %s after %d s, %d killed;" % ["DEAD" if player.dead else "%d hp" % player.health, frames / 60, player.killed]
			print(line)
	_clear()


## A house on one floor where nothing tall stands in front of a window
func _open_house() -> int:
	for number in main.plan.houses.size():
		if main.plan.houses[number].storeys > 1 or main.plan.houses[number].has("use"):
			continue
		var free := true
		for opening: Opening in main.town.openings[number]:
			var ray := PhysicsRayQueryParameters3D.create(opening.global_transform * Vector3(0, 1.5, -1.3), opening.global_transform * Vector3(0, 1.5, -0.3), 1)
			free = free and player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
		if free:
			return number
		await physics_frame
	return 4


## Goes to a boarded window or door where they beat on it, and strikes through
func _spear_through(all: Array, openings: Array) -> bool:
	if player.weapon != "spear":
		return false
	var best: Opening = null
	var most := 0
	for opening: Opening in openings:
		var many := all.filter(func(z: Zombie) -> bool: return z.global_position.distance_to(opening.global_position) < 1.8).size()
		if opening.has_slit() and many > most:
			most = many
			best = opening
	if best == null:
		return false
	var stand := best.global_transform * Vector3(0, 0, -1.1)
	var way := (stand - player.global_position) * Vector3(1, 0, 1)
	if way.length() > 0.5:
		player.look.x = atan2(-way.x, -way.z)
		Input.action_release("back")
		Input.action_press("forward")
		return true
	_let_go()
	var there := all.filter(func(z: Zombie) -> bool: return z.global_position.distance_to(best.global_position) < 1.8 and z.state != Zombie.State.DEAD)
	if there.is_empty():
		return true
	there.sort_custom(func(a: Zombie, b: Zombie) -> bool: return _gap(a) < _gap(b))
	var to: Vector3 = there[0].global_position - player.global_position
	player.look.x = lerp_angle(player.look.x, atan2(-to.x, -to.z), 0.2)
	if not player._in_front(3.1, 0.4).is_empty() and player.stamina.left > 1.5:
		player.hit()
	return true


func _food() -> void:
	var need := Weather.day_long() / (Config.FOOD_LASTS * 60.0) * 100.0
	var roast: float = Items.ALL.roast.food
	print("one day costs %.0f food" % need)
	for kind: String in Config.GAME:
		var meat := 0
		for animal: String in Config.GAME[kind]:
			meat += Config.GAME[kind][animal] * Config.ANIMALS[animal].meat
		print("  all game in a %s feeds %.1f days, and is back after %.0f" % [kind, meat * roast / need, Config.GAME_BACK])
	var fish := 3.0 * Config.FISH_A_DAY
	print("  a lake gives %.1f days of food each day, for %.0f s of fishing" % [fish * float(Items.ALL.fried_fish.food) / need, fish * Config.FISH_TIME / Config.FISH_CHANCE])
	print("  one snare gives %.2f days of food each day" % (roast / need / ((Config.SNARE_SHORT + Config.SNARE_LONG) / 2)))


## How many hear one shot in the middle of a town
func _shots() -> void:
	for day in [1, 5, 10]:
		var sum := 0
		for i in 20 * Config.zombies_on(day):
			var at: Vector3 = main.horde._outside(Vector2i.ZERO)
			sum += 1 if at.distance_to(Vector3.ZERO) < Config.NOISE_SHOT else 0
		print("day %d: a shot in a town brings %.0f of %d" % [day, sum / 20.0, Config.zombies_on(day)])


func _fights() -> void:
	var fighter := {"fighter": 10}
	print("doing nothing against one: " + await _fight(["plain"], "crowbar", {"idle": 1}))
	for case: Array in [
		["1 plain", ["plain"]], ["2 plain", ["plain", "plain"]], ["3 plain", ["plain", "plain", "plain"]], ["5 plain", ["plain", "plain", "plain", "plain", "plain"]],
		["1 runner", ["runner"]], ["2 runners", ["runner", "runner"]], ["3 runners", ["runner", "runner", "runner"]],
		["1 brute", ["brute"]], ["brute and 2 plain", ["brute", "plain", "plain"]],
	]:
		var only := OS.get_cmdline_user_args()
		if only.size() > 1 and only[1] != case[1][0]:
			continue
		var line := "%-18s" % case[0]
		for with: Array in [["crowbar", {}], ["knife", {}], ["machete", {}], ["axe", {}], ["bat", {}], ["sledge", {}], ["spear", {}], ["crowbar", fighter], ["axe", fighter]]:
			line += "  %s%s %s" % [with[0], "+" if with[1].size() > 0 else "", await _fight(case[1], with[0], with[1])]
		print(line)


## "lost 23, died 2/12"
func _fight(sorts: Array, weapon: String, known: Dictionary) -> String:
	var lost := 0.0
	var died := 0
	var time := 0.0
	for i in TRIES:
		_clear()
		var skills := Skills.new(known)
		player.learn(skills)
		player.dead = false
		player.needs.food = 20.0 # so that nothing heals in between
		player.needs.warmth = 100.0
		player._since_hurt = 10.0
		player.global_position = STREET
		player.velocity = Vector3.ZERO
		player.hold(weapon)
		var all: Array[Zombie] = []
		for k in sorts.size():
			all.append(main.horde.add(STREET + Vector3(randf_range(-3, 3), 0, -10 - k * randf_range(0.6, 2.0)), -1, sorts[k]))
		await _frames(2)
		var frames := 0
		while frames < 60 * 90 and not player.dead and not all.is_empty():
			# Bodies are cleared away by and by.
			for k in range(all.size() - 1, -1, -1):
				if not is_instance_valid(all[k]) or all[k].state == Zombie.State.DEAD:
					all.remove_at(k)
			if frames % 30 == 0:
				for zombie in all:
					zombie.hear(player.global_position, INF)
			if not known.has("idle") and frames % THINKS == 0:
				_play(all)
			await physics_frame
			frames += 1
		_let_go()
		lost += player.most_health - player.health
		died += 1 if player.dead else 0
		time += frames / 60.0
		player.dead = false
	_clear()
	return "%3.0f hp %2d/%d %2.0fs" % [lost / TRIES, died, TRIES, time / TRIES]


## One decision: step back from a strike, shove when there are several, else hit
func _play(all: Array[Zombie]) -> void:
	var near: Array[Zombie] = all.filter(func(z: Zombie) -> bool: return z.state != Zombie.State.DEAD)
	if near.is_empty():
		return
	near.sort_custom(func(a: Zombie, b: Zombie) -> bool: return _gap(a) < _gap(b))
	var first := near[0]
	var to := first.global_position - player.global_position
	player.look.x = lerp_angle(player.look.x, atan2(-to.x, -to.z), 0.85)
	var standing := near.filter(func(z: Zombie) -> bool: return _gap(z) < 2.6 and z.state != Zombie.State.DOWN).size()
	var strikes := near.any(func(z: Zombie) -> bool: return z.state == Zombie.State.WINDUP and z._timer < Config.ZOMBIE_WINDUP - REACTS and _gap(z) < 2.2)
	_let_go()
	if strikes and first.sort != "brute" and player._wait <= 0 and player.stamina.left > 1.2 and not player.stamina.spent:
		player.shove()
	elif strikes or (standing >= 2 and player._wait > 0.3) or player.stamina.left < 0.8 and _gap(first) < 3.5:
		Input.action_press("back")
	elif standing >= 2 and _gap(first) < Config.SHOVE_REACH:
		player.shove()
	elif _gap(first) < float(Config.WEAPONS[player.weapon].reach) - 0.1:
		player.hit()


func _gap(zombie: Zombie) -> float:
	return zombie.global_position.distance_to(player.global_position)


func _let_go() -> void:
	Input.action_release("back")
	Input.action_release("forward")


## How long a boarded house holds against those who come on one day
func _sieges() -> void:
	var house: Dictionary = main.plan.houses[4]
	var room := Vector3(house.at.x, 0.1, house.at.y)
	for day in [1, 5, 10, 20, 40]:
		for boards in [1, 3]:
			var times := []
			for i in 3:
				_clear()
				player.learn(Skills.new())
				player.global_position = room
				for opening: Opening in main.town.openings[4]:
					if opening.is_window:
						opening.glass = Config.GLASS_STRENGTH
						opening._glass_shape.disabled = false
					elif not opening.door_is_there():
						opening.hang_door()
					opening._set_boards(boards)
				var all: Array[Zombie] = []
				for k in mini(Config.GROUP_SIZE + day, 12):
					var at: Vector3 = room + Vector3(randf_range(-14, 14), 0, 9.0 if k % 2 else -9.0)
					all.append(main.horde.add(main.world.near_free(at), -1, Config.sort_on(day, randf())))
				var frames := 0
				while frames < 60 * 240 and not all.any(func(z: Zombie) -> bool: return TownPlan.room_of(house).grow(-0.4).has_point(Vector2(z.global_position.x, z.global_position.z))):
					if frames % 120 == 0:
						player.health = 100.0
						for zombie in all:
							zombie.hear(room, INF)
					await physics_frame
					frames += 1
				times.append(roundi(frames / 60.0))
			print("day %d, %d zombies, %d boards everywhere: inside after %s s" % [day, mini(Config.GROUP_SIZE + day, 12), boards, times])
	_clear()


func _clear() -> void:
	for zombie: Node in main.horde.get_children():
		if zombie is Zombie:
			zombie.free()


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
