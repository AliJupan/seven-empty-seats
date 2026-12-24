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
	root.add_child(main)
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


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
