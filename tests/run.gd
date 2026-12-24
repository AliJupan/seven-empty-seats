extends SceneTree
## Run with: godot --headless --path . -s res://tests/run.gd

var failed := 0
var passed := 0


func _initialize() -> void:
	_clock()
	_stamina()
	_plan()
	await _world()
	print("passed %d, failed %d" % [passed, failed])
	quit(1 if failed else 0)


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAILED: " + what)


func _clock() -> void:
	var clock := DayClock.new()
	check(clock.day == 1 and clock.text() == "08:00", "a game starts on day 1 at eight")
	check(clock.daylight() == 1.0 and not clock.is_night(), "it is light then")
	clock.advance(Config.DAY_MINUTES * 60.0)
	check(clock.day == 2 and absf(clock.hour - 8.0) < 0.001, "a day takes its full time")
	clock.hour = 23.0
	check(clock.daylight() == 0.0 and clock.is_night(), "it is dark at eleven")
	var copy := DayClock.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(clock.to_dict())))
	check(copy.day == 2 and copy.hour == 23.0, "the time survives saving")


func _stamina() -> void:
	var stamina := Stamina.new()
	var ran := 0.0
	while stamina.update(true, 0.1):
		ran += 0.1
	check(absf(ran - Config.STAMINA) < 0.3, "running lasts as long as planned, not %.1f" % ran)
	check(not stamina.update(true, 0.1), "out of breath")
	for i in 40:
		stamina.update(false, 0.1)
	check(stamina.update(true, 0.1), "and rested again")


func _plan() -> void:
	for seed_number in 20:
		var plan := TownPlan.new(seed_number)
		check(plan.houses.size() > 35, "enough houses in town %d" % seed_number)
		var rooms: Array[Rect2] = []
		for house in plan.houses:
			rooms.append(Rect2(house.at - house.size / 2, house.size))
		var clear := true
		for i in rooms.size():
			for j in i:
				clear = clear and not rooms[i].intersects(rooms[j])
			for road in plan.roads:
				clear = clear and not rooms[i].intersects(road)
			for tree in plan.trees:
				clear = clear and TownPlan.doorstep(plan.houses[i]).distance_to(tree.at) > 2.0
		check(clear, "nothing stands in the way in town %d" % seed_number)
	check(str(TownPlan.new(5).houses) == str(TownPlan.new(5).houses), "the same seed gives the same town")


func _world() -> void:
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	await _frames(3)
	var there: int = main.horde.alive()
	check(there == Config.zombies_on(1), "the first day's zombies are there: %d" % there)
	for zombie: Zombie in get_nodes_in_group("zombies"):
		check(zombie.global_position.distance_to(main.player.global_position) > Config.ZOMBIE_CLEAR_START - 2.0, "none beside the start")
		zombie.free()
	await _frames(20)
	var player: Player = main.player
	check(player.is_on_floor(), "the player stands on the ground")

	var from := player.global_position
	Input.action_press("forward")
	await _frames(60)
	var walked := player.global_position.distance_to(from)
	check(absf(walked - Config.WALK_SPEED) < 0.7, "walks at walking speed, not %.2f" % walked)
	Input.action_press("run")
	from = player.global_position
	await _frames(60)
	var ran := player.global_position.distance_to(from)
	check(ran > Config.RUN_SPEED * 0.85, "runs faster, not %.2f" % ran)
	Input.action_release("run")
	Input.action_release("forward")
	await _frames(20)

	# Every door: shut it keeps you out, open it lets you in.
	var into := 0
	var kept_out := 0
	var tried := 0
	for house: Dictionary in main.plan.houses.slice(0, 12):
		tried += 1
		for open: bool in [false, true]:
			var step := TownPlan.doorstep(house)
			player.global_position = Vector3(step.x, 0.15, step.y)
			player.velocity = Vector3.ZERO
			player.look.x = house.turn
			await _frames(4)
			if open:
				player.door_in_reach().use(player.global_position)
				await _frames(45)
			Input.action_press("forward")
			await _frames(75)
			Input.action_release("forward")
			var at := Vector2(player.global_position.x, player.global_position.z)
			var inside := Rect2(house.at - house.size / 2, house.size).has_point(at)
			if open and inside:
				into += 1
			if not open and not inside:
				kept_out += 1
	check(kept_out == tried, "shut doors keep you out: %d of %d" % [kept_out, tried])
	check(into == tried, "open doors let you in: %d of %d" % [into, tried])
	await _zombies(main)


## An open stretch of street, far from any wall
const STREET := Vector3(0, 0.1, 22)


func _zombies(main: Node3D) -> void:
	var player: Player = main.player
	var horde: Horde = main.horde
	var grid: TownGrid = horde.grid

	# Ways
	var reached := 0
	for house: Dictionary in main.plan.houses:
		var inside := Vector3(house.at.x, 0, house.at.y)
		var way := grid.path(STREET, inside)
		if way.size() > 0 and way[-1].distance_to(inside) < 2.0:
			reached += 1
	check(reached == main.plan.houses.size(), "zombies can get into every house: %d of %d" % [reached, main.plan.houses.size()])

	check(horde.alive() == 0, "no other zombies disturb what follows")

	# Hearing
	_place(player, STREET, 0.0)
	var zombie := horde.add(STREET + Vector3(0, 0, -12))
	await _frames(3)
	Noises.make(self, player.global_position, Config.NOISE_WALK)
	check(zombie.state == Zombie.State.IDLE, "walking twelve meters away isn't heard")
	Noises.make(self, player.global_position, Config.NOISE_RUN)
	check(zombie.state == Zombie.State.HUNT, "running is")
	var before := player.health
	await _frames(60 * 5)
	check(player.health < before, "it comes and strikes someone who stands still")
	zombie.free()

	# Sneaking past, and standing still when it passes
	player.health = Config.HEALTH
	_place(player, STREET, 0.0)
	zombie = horde.add(STREET + Vector3(2.6, 0, -4))
	zombie._change = 1000.0
	Input.action_press("sneak")
	Input.action_press("forward")
	await _frames(60 * 4)
	Input.action_release("sneak")
	Input.action_release("forward")
	check(zombie.state == Zombie.State.IDLE and player.health == Config.HEALTH, "one can sneak past")
	zombie.free()

	# Walking backwards out of a strike
	_place(player, STREET, 0.0)
	zombie = horde.add(STREET + Vector3(0, 0, -1.1))
	await _frames(4)
	check(zombie.state == Zombie.State.WINDUP, "a strike begins with a warning")
	Input.action_press("back")
	await _frames(int(Config.ZOMBIE_WINDUP * 60) + 6)
	Input.action_release("back")
	check(player.health == Config.HEALTH, "one can step out of a strike")

	# Blows and shoves
	_place(player, STREET, 0.0)
	zombie.free()
	player.stamina.left = Config.STAMINA
	zombie = horde.add(STREET + Vector3(0, 0, -1.2))
	await _frames(2)
	player.shove()
	check(zombie.state == Zombie.State.DOWN, "a shove knocks it over")
	await _frames(30) # a shove takes longer than a blow
	var blows := 0
	while zombie.state != Zombie.State.DEAD and blows < 9:
		await _frames(int(Config.HIT_EVERY * 60) + 2)
		_place(player, zombie.global_position + Vector3(0, 0, 1.2), 0.0)
		player.hit()
		await _frames(14)
		blows += 1
	check(blows == Config.ZOMBIE_LIVES, "it takes %d blows, not %d" % [Config.ZOMBIE_LIVES, blows])
	check(player.killed == 1 and horde.alive() == 0, "and counts as put down")
	await _frames(60)
	player.stamina.left = 0.5
	player.stamina.spent = false
	player.hit()
	check(player.stamina.spent, "fighting takes breath")

	# A flashlight in the face
	_place(player, STREET, 0.0)
	await _frames(90)
	zombie = horde.add(STREET + Vector3(0, 0, -8))
	zombie._turn = PI
	zombie._change = 1000.0
	player._torch.visible = true
	await _frames(int(Config.LIGHT_TIME * 60) + 12)
	check(zombie.hunts(), "a light in its face brings it")
	player._torch.visible = false
	zombie.free()

	# Doors hold them up, and then break
	var house: Dictionary = main.plan.houses[14]
	var step := TownPlan.doorstep(house)
	var room := Vector3(house.at.x, 0.1, house.at.y)
	var doors := get_node_count_in_group("doors")
	_place(player, room, 0.0)
	player.health = 1000.0
	zombie = horde.add(Vector3(step.x, 0.1, step.y) + (Vector3(step.x, 0, step.y) - Vector3(room.x, 0, room.z)).normalized() * 3.0)
	await _frames(2)
	zombie.hear(room, 1000.0)
	await _frames(60 * 3)
	check(get_node_count_in_group("doors") == doors, "a door holds for a while")
	for i in 5:
		zombie.hear(room, 1000.0)
		await _frames(100)
	check(get_node_count_in_group("doors") == doors - 1, "and then it breaks")
	check(player.health < 1000.0, "and the zombie gets in")
	zombie.free()

	# More of them every day, at dusk
	_place(player, STREET, 0.0)
	main.clock.day = 1
	main.clock.hour = Config.SUNSET - 0.01
	await _frames(3)
	check(horde.alive() == 0, "nobody comes before dusk")
	main.clock.hour = Config.SUNSET + 0.01
	await _frames(3)
	check(horde.alive() == Config.zombies_on(2), "the next day's number comes at dusk: %d" % horde.alive())
	check(Config.zombies_on(5) > Config.zombies_on(4) and Config.zombies_on(500) == Config.ZOMBIES_MOST, "more every day, up to a limit")

	# Death
	player.health = 10.0
	player._since_hurt = 100.0
	player.hurt(18.0, STREET + Vector3(1, 0, 0))
	var day: float = main.clock.hour
	await _frames(30)
	check(player.dead and main.clock.hour == day, "death ends the game and stops the clock")

	# Starting over, the way a player does it
	main.free()
	change_scene_to_file("res://scenes/main.tscn")
	await _frames(10)
	current_scene.pauses = false
	current_scene.clock.day = 7
	current_scene.player.hurt(1000.0, Vector3.ZERO)
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	current_scene._input(enter)
	await _frames(10)
	check(current_scene.clock.day == 1 and not current_scene.player.dead, "Enter starts a new game")
	check(current_scene.horde.alive() == Config.zombies_on(1), "with a new day's zombies")
	current_scene.pauses = false


func _place(player: Player, at: Vector3, turn: float) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.look.x = turn


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
