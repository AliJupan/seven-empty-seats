extends SceneTree
## Run with: godot --headless --path . -s res://tests/run.gd

var failed := 0
var passed := 0
var finished := false


func _initialize() -> void:
	SaveGame.path = "user://test_saved_game_%d.json" % OS.get_process_id() # never the player's own
	SaveGame.erase()
	OldSelf.path = "user://test_old_self_%d.json" % OS.get_process_id()
	Rucksack.at_start = true
	Weather.calm = true
	Settings.injuries = false # they come by chance. _injuries turns them on
	OpenWorld.default_view = 0.0 # only the first town, for all that isn't about the world
	_clock()
	_stamina()
	_plan()
	_survival_rules()
	_crafting()
	_skill_tree()
	_areas()
	_sound_ways()
	_injuries()
	await _events()
	await _wolves()
	await _world()
	print("passed %d, failed %d" % [passed, failed])
	finished = true
	quit(1 if failed else 0)


func _finalize() -> void:
	if FileAccess.file_exists(OldSelf.path):
		DirAccess.remove_absolute(OldSelf.path)
	if not finished:
		printerr("FAILED: the run ended before all checks were done")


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


func _injuries() -> void:
	var hurt := Injuries.new()
	var needs := Needs.new()
	check(hurt.bite(0.0) == "", "no bite gets infected when injuries are off")
	Settings.injuries = true
	check(hurt.bite(0.99) == "" and hurt.dirty == 0, "most bites are harmless")
	check(hurt.bite(0.0) != "" and hurt.dirty > 100, "some aren't, and one is told")
	check(hurt.clean() and hurt.words() == "", "a bandage in time is enough")
	hurt.bite(0.0)
	var news := hurt.update(needs, Needs.Place.INSIDE, Config.BITE_CLEAN + 1.0)
	check(hurt.fever > 0 and "medicine" in news and not hurt.clean(), "later it is a fever, and a bandage no longer helps")
	check(hurt.cure() and hurt.fever == 0, "but medicine does")
	hurt.sprain(0.0, 0.5)
	check(Config.RUN_SPEED * hurt.legs() > Config.ZOMBIE_HUNT and hurt.legs() < 0.7, "with a sprained leg one is just faster than a zombie")
	var left := hurt.leg
	check(hurt.put_splint() and hurt.leg < left and hurt.legs() > 0.8 and not hurt.put_splint(), "a splint helps, once")
	needs.warmth = 5.0
	check("numb" in hurt.update(needs, Needs.Place.OUTSIDE, Config.FROST_AFTER * 0.6) and not hurt.frost, "cold fingers are a warning")
	hurt.update(needs, Needs.Place.OUTSIDE, Config.FROST_AFTER)
	check(hurt.frost and hurt.fingers() > 1.2, "then comes frostbite")
	var copy := Injuries.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(hurt.to_dict())))
	check(copy.words() == hurt.words() and copy.frost and copy.leg > 0, "wounds survive saving")
	for i in 60:
		hurt.update(needs, Needs.Place.BY_FIRE, 1.0)
	check(not hurt.frost, "a fire heals it")
	Settings.injuries = false
	copy.update(needs, Needs.Place.OUTSIDE, 0.1)
	check(copy.words() == "", "turned off, all of them are gone")


func _sound_ways() -> void:
	Mixer.set_up()
	Mixer.set_up()
	for bus: String in ["World", "Music", "Room", "Wall", "Echo", "Wind"]:
		check(AudioServer.get_bus_index(bus) > 0, "there is a way for sound called " + bus)
	check(AudioServer.bus_count == 7, "and each only once")
	for kind: String in Sounds.LOUD:
		var least := 9.0
		for wav: AudioStreamWAV in Sounds.all_of(kind):
			var most := 0.0
			for one in Sounds.samples(wav):
				most = maxf(most, absf(one))
			least = minf(least, most)
		check(least > 0.15, "one can hear every %s, at %.2f" % [kind, least])
	for kind: String in ["moan", "growl", "alert", "lunge", "snow", "road", "shot"]:
		check(Sounds._box.kinds[kind].size() >= 4, "there are enough recordings of " + kind)
	var first := Sounds.stream("moan")
	check(Sounds.stream("moan") != first, "the same moan isn't heard twice in a row")
	for kind: String in ["howl", "crackle", "drone", "engine"]:
		var wav := Sounds.loop(kind)
		var many := wav.loop_end
		var play := wav.instantiate_playback()
		play.start(0.0)
		var heard := play.mix_audio(wav.mix_rate / AudioServer.get_mix_rate(), many + 2000)
		var jump := 0.0
		for i in range(many - 20, many + 20):
			jump = maxf(jump, absf(heard[i].x - heard[i - 1].x))
		check(wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and jump < 0.15, "%s begins again without a click: %.3f" % [kind, jump])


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
				_nearest_door(player).use(player)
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
	await _survival(main)
	await _base(main)
	await _skills(main)
	await _growing(main)
	await _sorts(main)
	await _sleeping(main)
	await _outdoors(main)
	await _weapons(main)
	await _places(main)
	await _hunting(main)
	await _gathering(main)
	await _car(main)
	await _campfire(main)
	await _homestead(main)
	await _defenses(main)
	await _quiet_ways(main)
	await _lurkers(main)
	_gear(main)
	await _by_hand(main)
	await _one_and_two(main)
	await _farming(main)
	await _wear(main)
	await _old_self(main)
	await _big_places(main)
	await _zombies(main)


func _nearest_door(player: Player) -> Door:
	var best: Door = null
	for door: Door in get_nodes_in_group("doors"):
		if best == null or door.middle().distance_to(player.global_position) < best.middle().distance_to(player.global_position):
			best = door
	return best


## Weapons for one hand and for two
func _one_and_two(main: Node3D) -> void:
	var player: Player = main.player
	player.dead = false
	player.health = player.most_health
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	_place(player, STREET, 0.0)
	player.bag.counts = {"knife": 1, "machete": 1, "bat": 1, "sledge": 1, "torch": 2, "hammer": 1}
	for id: String in Config.WEAPONS:
		check(id == "crowbar" or Items.ALL[id].has("weapon"), "%s can be held" % id)
		check(not Config.LASTS.has(id) or Config.MENDS.has(id), "and mended")

	# The free hand
	player.hold("knife")
	check(not player.two_handed(), "a knife takes one hand")
	player.raise_torch(true)
	await _frames(3)
	check(player.torch_up and player.has_torch() and player.weapon == "knife" and player.figure._in_left == "torch", "the other one holds a torch")
	player.hold("sledge")
	await _frames(3)
	check(player.two_handed() and not player.has_torch() and player.figure._in_left == "", "a sledgehammer takes both")
	player.raise_torch(true)
	check(not player.torch_up, "and leaves no hand for a torch")
	player.hold("machete")
	player.raise_torch(true)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(player.to_dict()))
	player.raise_torch(false)
	player.from_dict(kept)
	check(player.torch_up and player.weapon == "machete", "the torch is saved")
	player.bag.take("torch")
	player.bag.take("torch")
	check(not player.torch_up, "without one the hand is empty")

	# How many a swing hits
	var hurt := {}
	for id: String in ["machete", "axe", "bat", "sledge"]:
		player.bag.counts[id] = 1
		player.hold(id)
		player.stamina.rest()
		player._wait = 0.0
		_place(player, STREET, 0.0)
		var row := []
		for i in 4:
			var zombie: Zombie = main.horde.add(STREET + Vector3(i * 0.5 - 0.75, 0, -1.4))
			zombie.set_physics_process(false)
			zombie.lives = 10.0
			row.append(zombie)
		await _frames(2)
		player.hit()
		await _frames(int(Config.WEAPONS[id].lands * 60) + 6)
		hurt[id] = row.filter(func(z: Zombie) -> bool: return z.lives < 10.0).size()
		if id in ["bat", "sledge"]:
			var down := row.filter(func(z: Zombie) -> bool: return z.state == Zombie.State.DOWN).size()
			check(down == (2 if id == "sledge" else 0), "only a sledgehammer knocks them over: %d" % down)
		for zombie: Zombie in row:
			zombie.free()
	check(hurt == {"machete": 1, "axe": 2, "bat": 3, "sledge": 2}, "two hands reach more than one: %s" % hurt)

	# Shoving with the free hand
	for id: String in ["crowbar", "axe"]:
		player.hold(id)
		player._wait = 0.0
		player._shoved = 0.0
		player.stamina.rest()
		player.hit()
		player.shove()
		check(player._shoved <= 0.0, "nobody shoves in the middle of a blow")
		await _frames(int(Config.WEAPONS[id].lands * 60) + 4)
		player.shove()
		check((player._shoved > 0.0) == (id == "crowbar"), "one hand can shove right after it, two can't: " + id)
	player._wait = 0.0
	player.bag.counts = {"iron": 3, "cloth": 1}
	check(Recipes.can_make("machete", player.bag), "iron and cloth make a machete")
	player.hold("crowbar")
	player.bag.counts = {}
	player.wear = {}


## Holding the button, the hammer, putting things down and changing clothes
func _by_hand(main: Node3D) -> void:
	var player: Player = main.player
	player.dead = false
	player.health = player.most_health
	player.needs = Needs.new()
	for pile in get_nodes_in_group("piles"):
		pile.free()

	# One press fells the tree
	player.bag.counts = {"axe": 1}
	player.wear = {}
	player.hold("axe")
	var town: TownBuilder = main.town
	var tree: Dictionary = {}
	for one in town.plan.trees:
		var beside := Vector3(one.at.x, 0.1, one.at.y + 1.0)
		if not town.felled.has(one.number) and one.height > 8 and main.world.is_free(beside) and town.trees_near(beside, 3.0).size() == 1 and get_nodes_in_group("breakables").all(func(b: Breakable) -> bool: return b.global_position.distance_to(beside) > 6.0):
			tree = one
			break
	_place(player, Vector3(tree.at.x, 0.1, tree.at.y + 1.0), 0.0)
	player.stamina.rest()
	player._wait = 0.0
	await _frames(5)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	Input.parse_input_event(press)
	await _frames(int(TownBuilder.blows_for(tree) * maxf(Config.WEAPONS.axe.wait, Config.GATHER_WAIT) * 60) + 40)
	check(town.felled.has(tree.number), "holding the button down fells a tree")
	check(player.stamina.left > Config.STAMINA * 0.1, "with breath to spare")
	var release := press.duplicate()
	release.pressed = false
	Input.parse_input_event(release)
	await _frames(70)
	check(not player._swings and player._lands <= 0.0, "and letting go ends it")
	player._wait = 0.0
	await _frames(120)
	for pile in get_nodes_in_group("piles"):
		pile.free()

	# The hammer
	player.hold("crowbar")
	player.bag.counts = {"planks": 9, "nails": 9}
	player.start_placing("wall", true)
	check(player.placing == null, "nobody builds a wall without a hammer")
	var window: Opening = town.openings[2].filter(func(o: Opening) -> bool: return o.is_window)[0]
	window._set_boards(0)
	check("hammer" in window.why_no_board(player.bag), "or nails on a board")
	player.bag.counts.merge({"wood": 1, "stone": 1})
	player.craft("hammer")
	check(player.bag.count("hammer") == 1 and window.why_no_board(player.bag) == "", "a log and a stone make one")
	player.start_placing("wall", true)
	check(player.placing == null, "but not in the backpack")
	var plan: BuildMenu = main.hud.build_menu
	await _press(KEY_R)
	check(not plan.visible and not player.bag_open, "nothing opens without it")
	while player.weapon != "hammer":
		player._next_weapon()
	await _press(KEY_R)
	check(plan.visible and player.bag_open, "with the hammer in the hand, R shows what can be built")
	check(plan.cards.wall.disabled == false and plan.cards.bed.disabled and plan.cards.size() == Recipes.ALL.keys().filter(Recipes.is_built).size(), "all of it, and grey what there isn't enough for")
	await _press(KEY_R)
	check(not plan.visible and not player.bag_open, "and R closes it")
	await _press(KEY_R)
	await _press(KEY_ESCAPE)
	check(not plan.visible and not paused, "so does Esc")
	await _press(KEY_R)
	await _press(KEY_TAB)
	check(not plan.visible and main.hud.bag_screen.visible, "Tab goes on to the backpack")
	await _press(KEY_TAB)
	await _press(KEY_R)
	await _click(plan.cards.wall)
	check(player.placing != null and player.placing.id == "wall" and not plan.visible and not player.bag_open, "a click leads to the place")
	player.stop_placing()
	check(player.bag.count("hammer") == 1, "it isn't used up")
	player.hold("crowbar")

	# What one puts down stays there
	_place(player, STREET, 0.0)
	await _frames(3)
	player.bag.counts = {"beans": 2, "nails": 7, "axe": 1}
	player.put_down("beans")
	player.put_down("nails", 7)
	player.put_down("axe")
	await _frames(2)
	var piles := get_nodes_in_group("piles")
	check(piles.size() == 1 and piles[0].holds == {"beans": 1, "nails": 7, "axe": 1} and player.bag.counts == {"beans": 1}, "things that are put down lie together")
	check(piles[0].global_position.distance_to(player.global_position) < 1.5, "within reach")
	piles[0].use(player)
	await _frames(2)
	check(player.bag.counts == {"beans": 2, "nails": 7, "axe": 1} and get_node_count_in_group("piles") == 0, "and can be taken again")

	# Clothes
	player.bag.counts = {"clothes": 2, "coat": 1, "pack": 1}
	player.gear = {}
	player.grow(player.skills)
	player.dress()
	check(player.figure._worn.is_empty(), "nothing over the shirt at first")
	player.consume("clothes")
	check(player.figure._worn.keys() == ["jacket"], "warm clothes are seen on the body")
	player.consume("clothes")
	player.consume("coat")
	check("coat" in player.figure._worn and "trousers" in player.figure._worn and "jacket" not in player.figure._worn, "a coat hides the jacket")
	player.consume("pack")
	check(player.bag.most >= Config.BAG_SIZE + Config.PACK_ROOM and player.bag.size() == 0, "an army backpack has more room")
	_rucksack()
	await _pockets(player)
	player.gear = {"pack": true, "coat": true}
	player.grow_bag()
	for id: String in ["pack", "coat", "clothes", "clothes", "clothes"]:
		player.take_off(id)
	check(player.bag.counts == {"pack": 1, "coat": 1, "clothes": 2} and player.needs.clothes == 0 and player.gear.is_empty(), "everything comes off again, and only once")
	check(player.figure._worn.is_empty(), "as one sees")
	check(player.pack() == "" and player.bag.size() <= player.bag.most, "into the pockets")
	player.bag.counts = {"wood": player.bag.most, "clothes": 2}
	player.take_off("hat")
	await _frames(2)
	var dropped := get_nodes_in_group("piles")
	check(dropped.size() == 1 and dropped[0].holds == {"hat": 1} and player.worn("hat") == "", "with full pockets it is laid on the ground")
	dropped[0].free()
	player.bag.counts = {"hat": 1, "clothes": 2, "coat": 1}
	player.gear = {"rucksack": true}
	player.grow_bag()
	player.consume("hat")
	var worn_cold := -player.needs.warming(Needs.Place.OUTSIDE, false)
	check(Wear.BASICS.all(func(id: String) -> bool: return id in player.figure._parts), "the shirt, jeans, boots and hat are still on")
	for id in Wear.BASICS:
		player.take_off(id)
		player.take_off(id)
	check(Wear.BASICS.all(func(id: String) -> bool: return player.bag.count(id) == 1 and player.worn(id) == ""), "those come off too, once")
	check(player.figure._parts.keys().slice(-3) == ["hair", "under_legs", "under_feet"] and player.figure._parts.size() == Wear.BODY.size() + 3, "down to the underwear")
	var bare: Mesh = player.figure._parts.skin.mesh
	check(-player.needs.warming(Needs.Place.OUTSIDE, false) > worn_cold * 2.5, "which is cold")
	var stripped := Needs.new()
	stripped.from_dict(JSON.parse_string(JSON.stringify(player.needs.to_dict())))
	check(stripped.lacks == player.needs.lacks and stripped.layers == player.needs.layers, "and is saved")
	stripped.from_dict({"food": 50.0, "warmth": 50.0, "clothes": 2.0})
	check(stripped.lacks.is_empty() and stripped.layers == ["jacket", "trousers"], "older saves are dressed, with the layers they had")
	player.consume("clothes")
	player.consume("clothes")
	player.take_off("jacket")
	check(player.needs.layers == ["trousers"] and "jacket" not in player.figure._worn and "trousers" in player.figure._worn, "each layer comes off by itself")
	player.consume("clothes")
	check(player.needs.layers == ["trousers", "jacket"], "and goes on again")
	player.take_off("clothes")
	player.take_off("clothes")
	for id in Wear.BASICS:
		player.consume(id)
	check("shirt" in player.figure._parts and "under_legs" not in player.figure._parts and player.needs.lacks.is_empty() and player.bag.count("shirt") == 0, "dressed again")
	check(player.figure._parts.skin.mesh.surface_get_array_index_len(0) < bare.surface_get_array_index_len(0) * 0.8, "what clothes hide can't poke through them")
	player.gear = {"rucksack": true}
	player.grow_bag()
	# The same with the mouse
	player.bag.counts = {}
	main.hud.bag_screen.open(true)
	var place: ItemSlot = main.hud.bag_screen._worn.shirt
	place.picked.emit(place)
	await _frames(2)
	await _click(main.hud.bag_screen.buttons["Take off"])
	check(player.bag.counts == {"shirt": 1} and place.id == "", "a click in the backpack does it")
	main.hud.bag_screen.slots[0].used.emit(main.hud.bag_screen.slots[0])
	await _frames(2)
	check(player.bag.size() == 0 and place.id == "shirt", "and a double click puts it on")
	main.hud.bag_screen.open(false)

	# Nobody looks through a car from behind.
	for stripped_car: bool in [false, true]:
		var kit := MeshKit.new()
		TownBuilder.car_shape(kit, Color.RED, stripped_car)
		var shape := kit.build().generate_triangle_mesh()
		var open := 0
		for x: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
			for y: float in [0.55, 0.65, 0.75]:
				for from: float in [-5.0, 5.0]:
					var high := y - (0.24 if stripped_car else 0.0)
					var met := shape.intersect_segment(Vector3(x, high, from), Vector3(x, high, signf(from) * 1.9))
					open += 1 if met.is_empty() else 0
		check(open == 0, "a car is closed in front and behind: %d gaps" % open)

	# The backpack knows everything
	var ids: Array = load("res://assets/icons.res").get_meta("ids")
	check(ids == Items.ALL.keys(), "every item has its picture")
	check(Items.ALL.keys().all(func(id: String) -> bool: return ItemNotes.ABOUT.has(id)), "and a few words")
	for id in ItemShapes.BAKED: # as tools/bake_items.gd left them
		var baked := ItemShapes.of(id)
		var drawn := ItemShapes.drawn(id)
		var same := baked.get_surface_count() == drawn.get_surface_count() and baked.get_aabb().is_equal_approx(drawn.get_aabb())
		for i in baked.get_surface_count():
			same = same and baked.surface_get_material(i) != null and baked.surface_get_material(i) == drawn.surface_get_material(i)
		check(same, "the baked %s is up to date and has its paints" % id)
	var shown := []
	for kind: String in BagScreen.KINDS:
		shown.append_array(BagScreen.KINDS[kind])
	check(not shown.any(Recipes.is_built), "what is built isn't in the backpack")
	shown.append_array(BuildMenu.ALL)
	shown.sort()
	var known := Recipes.ALL.keys()
	known.sort()
	check(shown == known, "all recipes are on one of the pages, once")
	var screen: BagScreen = main.hud.bag_screen
	player.bag.counts = {"bow": 1, "nails": 13}
	screen.open(true)
	check(screen.slots[0].id == "bow" and screen.slots[1].many == 12 and screen.slots[2].many == 1, "a stack fills one place")
	screen.slots[0].used.emit(screen.slots[0])
	await _frames(2)
	check(player.weapon == "bow" and screen.slots[0].held, "a double click takes it into the hand")
	screen._show_kind("Tools")
	await _frames(2)
	check(screen.makes.hammer.disabled and screen.makes.size() == BagScreen.KINDS.Tools.size(), "what can't be made is grey")
	screen._drop_data(Vector2.ZERO, screen.slots[1])
	await _frames(2)
	check(player.bag.count("nails") == 1 and get_node_count_in_group("piles") == 1, "dragged out of the window it lands on the ground")
	screen.open(false)
	for pile in get_nodes_in_group("piles"):
		pile.free()
	player.hold("crowbar")
	player.bag.counts = {}


## The backpack as a player uses it, with keys and the mouse
func _keys(main: Node3D) -> void:
	var player: Player = main.player
	player.bag.counts = {"soup": 2}
	player.needs.food = 30.0
	await _press(KEY_1)
	check(player.bag.count("soup") == 1 and player.needs.food > 55, "1 eats")
	await _press(KEY_TAB)
	check(player.bag_open and main.hud.bag_screen.visible, "Tab opens the backpack")
	main.hud.bag_screen._pick(main.hud.bag_screen.slots[0])
	await _frames(2)
	var button: Button = main.hud.bag_screen.buttons["Eat"]
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = button.get_global_rect().get_center()
		click.global_position = click.position
		root.push_input(click, true)
		await _frames(2)
	check(player.bag.size() == 0 and player.needs.food > 80, "a click on Eat eats")
	check(player._wait <= 0, "and isn't a blow as well")
	await _press(KEY_ESCAPE)
	check(not player.bag_open and not paused, "Esc closes the backpack without pausing")


func _press(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		root.push_input(event)
		await _frames(2)


func _survival_rules() -> void:
	var needs := Needs.new()
	var minutes := 0.0
	while needs.food > 0 and minutes < 100:
		needs.update(Needs.Place.BY_FIRE, false, false, 1.0)
		minutes += 1.0 / 60.0
	check(absf(minutes - Config.FOOD_LASTS * Config.FOOD_START / 100.0) < 0.2, "food lasts as long as planned")
	check(needs.update(Needs.Place.BY_FIRE, false, false, 1.0) == Config.STARVING, "and then you starve")
	needs = Needs.new()
	var by_day := -needs.warming(Needs.Place.OUTSIDE, false)
	check(-needs.warming(Needs.Place.OUTSIDE, true) > by_day * 1.5, "nights are colder")
	check(-needs.warming(Needs.Place.INSIDE, false) < by_day / 2, "houses are warmer")
	needs.clothes = 2
	check(-needs.warming(Needs.Place.OUTSIDE, false) < by_day * 0.6, "clothes help")
	needs.warmth = 0.0
	check(needs.update(Needs.Place.OUTSIDE, true, false, 1.0) == Config.FREEZING, "the cold kills")
	check(not needs.heals(), "nobody heals in the cold")
	needs.update(Needs.Place.BY_FIRE, true, false, 40.0)
	check(needs.warmth > 50, "a fire warms you quickly")

	var bag := Bag.new()
	for i in Config.BAG_SIZE:
		check(bag.add("wood"), "there is room")
	check(not bag.add("wood"), "until it is full")
	bag.counts = {"beans": 1, "chocolate": 1, "wood": 1}
	check(bag.meal(20.0) == "chocolate" and bag.meal(60.0) == "beans", "eats what fits the hunger")
	var copy := Bag.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(bag.to_dict())))
	check(copy.count("beans") == 1 and copy.size() == 3, "a backpack survives saving")


func _crafting() -> void:
	var bag := Bag.new()
	for i in 12:
		bag.add("nails")
	check(bag.size() == 1, "small things share a place")
	bag.add("nails")
	check(bag.size() == 2, "up to a limit")
	check(not Recipes.make("planks", bag), "nothing comes from nothing")
	bag.add("wood")
	check(Recipes.make("planks", bag) and bag.count("planks") == 3 and bag.count("wood") == 0, "wood becomes planks")
	check(Recipes.spend("spikes", bag) and bag.count("planks") == 0 and bag.count("nails") == 10, "planks and nails become a trap")
	bag.counts = {"wood": Config.BAG_SIZE - 1, "cloth": 6}
	bag.most = Config.BAG_SIZE + 1
	var before := bag.to_dict()
	check(not Recipes.make("clothes", bag) and bag.to_dict() == before or bag.count("clothes") == 1, "without room nothing is lost")
	for id: String in Recipes.ALL:
		check(Items.ALL.has(id), "%s is a thing" % id)


## A house to hold: boards, breaking in, light, chests and traps
func _base(main: Node3D) -> void:
	var player: Player = main.player
	var horde: Horde = main.horde
	var number := 15
	var house: Dictionary = main.plan.houses[number]
	var openings: Array = main.town.openings[number]
	var room := Vector3(house.at.x, 0.1, house.at.y)
	var windows := openings.filter(func(o: Opening) -> bool: return o.is_window)
	var doorway: Opening = openings.filter(func(o: Opening) -> bool: return not o.is_window)[0]
	check(windows.size() >= 6, "a house has windows: %d" % windows.size())
	var ways := 0
	var all := 0
	for each: Array in main.town.openings:
		for o: Opening in each:
			all += 1
			ways += int(o.passable)
	print("ways in: %d of %d openings" % [ways, all])

	# Boards by hand, with B
	var window: Opening = windows.filter(func(o: Opening) -> bool: return o.passable)[0]
	_place(player, window.global_transform * Vector3(0, 0.1, -0.95), 0.0)
	player.bag.counts = {"hammer": 1, "planks": 4, "nails": 12}
	Input.action_press("board")
	await _frames(int(Config.BOARD_TIME * 60) * 3 + 20)
	Input.action_release("board")
	await _frames(3)
	check(window.boards == 3 and player.bag.count("planks") == 1 and player.bag.count("nails") == 9, "B nails on three boards: %d" % window.boards)
	check(not window.shines(), "and no light gets out")
	Input.action_press("use")
	await _frames(int(Config.UNBOARD_TIME * 60) + 10)
	Input.action_release("use")
	await _frames(3)
	check(window.boards == 2 and player.bag.count("planks") == 2, "E pulls one off again")
	for i in 2:
		window.use(player)

	# A boarded door stays shut
	_place(player, doorway.global_transform * Vector3(0, 0.1, -1.0), 0.0)
	player.bag.counts = {"hammer": 1, "planks": 4, "nails": 4}
	doorway.add_board(player)
	check(not doorway.door.can_use(player) and doorway.boards == 1, "a boarded door can't be opened")
	doorway.use(player)
	check(doorway.door.can_use(player), "until the board is gone")

	# Light
	var open := horde.glow_reach(main.town, number, 1)
	for o: Opening in openings:
		o._set_boards(3)
	check(horde.glow_reach(main.town, number, 1) < open / 4, "boards hide the light: %.0f m, not %.0f m" % [horde.glow_reach(main.town, number, 1), open])

	var far := horde.add(main.world.near_free(room + Vector3(0, 0, 28)))
	var night := DayClock.new()
	night.hour = 22.0
	main.town.stoves[number].left = 100.0
	horde._glow = 0.0
	horde._draw_to_light(night, 0.1)
	check(far.state == Zombie.State.IDLE, "a hidden fire draws nobody from far")
	for o: Opening in openings:
		o._set_boards(0)
	night.hour = 12.0
	horde._glow = 0.0
	horde._draw_to_light(night, 0.1)
	check(far.state == Zombie.State.IDLE, "nor does any fire by day")
	night.hour = 22.0
	horde._draw_to_light(night, 0.1)
	check(far.state == Zombie.State.HUNT, "an open one does by night")
	far.free()
	main.town.stoves[number].left = 0.0
	for zombie: Zombie in get_nodes_in_group("zombies"):
		zombie.free()

	# How long the house holds
	var bare := await _siege(main, number, 0, 5)
	for o: Opening in openings:
		_mend(o)
	var held := await _siege(main, number, 3, 5)
	print("five zombies get in after %.0f s, with three boards everywhere after %.0f s" % [bare, held])
	check(bare < 40, "an open house doesn't hold")
	check(held > bare * 2, "boards hold much longer")
	for o: Opening in openings:
		_mend(o)
	check(await _siege(main, number, 3, 1) >= 90.0, "one zombie alone gives up on three boards")

	# Through a window
	for o: Opening in openings:
		_mend(o)
	_place(player, room, 0.0)
	player.health = 1000.0
	for i in Config.GLASS_STRENGTH:
		window.bash()
	await _frames(3)
	check(not window.holds() and window.shines(), "a window breaks")
	var zombie := horde.add(window.global_transform * Vector3(0, 0, 2.5))
	await _frames(2)
	zombie.hear(room, INF)
	var climbed := false
	for i in 400:
		await _frames(1)
		climbed = climbed or zombie.state == Zombie.State.CLIMB
		if main.plan.house_at(Vector2(zombie.global_position.x, zombie.global_position.z)) == number and zombie.state != Zombie.State.CLIMB and climbed:
			break
	check(climbed and main.plan.house_at(Vector2(zombie.global_position.x, zombie.global_position.z)) == number, "and a zombie climbs in")
	zombie.free()
	_place(player, window.global_transform * Vector3(0, 0.1, -0.9), 0.0)
	window.use(player)
	await _frames(2)
	check(main.plan.house_at(Vector2(player.global_position.x, player.global_position.z)) != number, "you can climb out of it")

	# A new door
	_place(player, room, 0.0)
	doorway.door.free()
	doorway._set_boards(0)
	player.bag.counts = {"door": 1}
	check(doorway.can_use(player), "an empty doorway takes a new door")
	doorway.use(player)
	check(doorway.holds() and player.bag.size() == 0, "and it holds")
	doorway.door.free()
	doorway._set_boards(0)
	player.bag.counts = {"hammer": 1, "planks": 5, "nails": 4}
	_place(player, doorway.global_transform * Vector3(0, 0.1, -1.5), 0.0)
	player.hold("hammer")
	player.start_placing("door", true)
	await _frames(3)
	check(player.placing.why == "", "a new door is built right in the doorway")
	await _mouse(MOUSE_BUTTON_LEFT)
	await _frames(int(Config.BUILD_TIME.door * 60) + 20)
	check(doorway.door_is_there() and player.bag.counts == {"hammer": 1}, "and hangs there")

	# Chest and trap
	_place(player, room, 0.0)
	await _frames(3)
	player.bag.counts = {"hammer": 1, "planks": 12, "nails": 12, "beans": 2}
	main.hud.bag_screen.open(true)
	player.hold("hammer")
	player.start_placing("chest", true)
	check(player.placing != null and not main.hud.bag_screen.visible and not player.bag_open, "choosing what to build closes the backpack")
	check(player.bag.count("planks") == 12 and get_node_count_in_group("chests") == 0, "and nothing is built or used yet")
	var first := player.placing.global_position
	player.look.x += 1.0
	await _frames(3)
	check(player.placing.global_position.distance_to(first) > 0.8, "the picture follows the look")
	await _mouse(MOUSE_BUTTON_WHEEL_UP)
	check(player.placing.turn > 0, "the wheel turns it")
	# A wall and the way it looks from there
	var side := Basis(Vector3.UP, house.turn) * Vector3(1, 0, 0)
	_place(player, room + side * (house.size.x / 2 - 1.2), atan2(-side.x, -side.z))
	player.look.y = 0.0
	await _frames(5)
	check(player.placing.why != "", "not through a wall")
	await _mouse(MOUSE_BUTTON_LEFT)
	await _frames(20)
	check(player.placing and not player.placing.fixed and player.bag.count("planks") == 12, "a click there builds nothing")
	await _mouse(MOUSE_BUTTON_RIGHT)
	check(player.placing == null and player.bag.count("planks") == 12, "a right click cancels")
	_place(player, room, 0.0)
	player.look.y = -0.5
	player.hold("hammer")
	player.start_placing("chest", true)
	for turn in 16:
		player.look.x = turn * TAU / 16
		await _frames(45)
		if player.placing.why == "":
			break
	check(player.placing.why == "", "there is a place for a chest")
	await _frames(40)
	await _mouse(MOUSE_BUTTON_LEFT)
	var chosen := player.placing.global_position
	var turned := player.placing.global_rotation.y
	player.look.x += 1.0
	await _frames(60)
	check(get_node_count_in_group("chests") == 0 and player.work_share() > 0.2, "building takes a while")
	await _frames(int(Config.BUILD_TIME.chest * 60) - 30)
	check(get_node_count_in_group("chests") == 1 and player.placing == null, "and then a chest stands there")
	check(get_first_node_in_group("chests").global_position.distance_to(chosen) < 0.01 and absf(angle_difference(get_first_node_in_group("chests").rotation.y, turned)) < 0.01, "exactly where it was shown")
	check(player.bag.count("planks") == 7 and player.bag.count("nails") == 8, "for five planks and four nails")
	player.hold("hammer")
	player.start_placing("chest", true)
	player.placing.fixed = true
	await _frames(30)
	player._since_hurt = 10.0
	player.hurt(1.0, player.global_position + Vector3.RIGHT)
	check(player.placing == null and player.bag.count("planks") == 7, "a wound breaks it off, and nothing is lost")
	var chest: Chest = get_first_node_in_group("chests")
	chest.use(player)
	check(main.hud.bag_screen.visible and main.hud.bag_screen.chest == chest, "and opened")
	main.hud.bag_screen._move("nails", player.bag, chest.bag)
	main.hud.bag_screen._move("beans", player.bag, chest.bag)
	check(chest.bag.count("nails") == 8 and chest.bag.count("beans") == 1 and player.bag.count("beans") == 1, "things go in")
	main.hud.bag_screen._move("beans", chest.bag, player.bag)
	check(player.bag.count("beans") == 2, "and out")
	main.hud.bag_screen.open(false)
	_place(player, STREET, 0.0)
	await _frames(3)
	player.look.y = -0.6
	await _frames(20)
	player.bag.counts = {"hammer": 1, "spikes": 1, "planks": 5, "nails": 4}
	player.hold("hammer")
	player.start_placing("chest", true)
	check(player.placing.why == "A chest needs a roof over it", "a chest can't stand on the street")
	player.consume("spikes")
	await _frames(3)
	await _mouse(MOUSE_BUTTON_LEFT)
	await _frames(40)
	check(get_node_count_in_group("spikes") == 1 and player.bag.count("spikes") == 0, "a trap from the backpack is laid at once")
	zombie = horde.add(STREET + Vector3(0.5, 0, -5))
	await _frames(2)
	zombie.hear(STREET + Vector3(0.5, 0, 0), INF)
	await _frames(100)
	check(zombie.lives == Config.ZOMBIE_LIVES - 1, "and wounds who walks into it: %s lives, at %s, trap at %s, state %d, target %s" % [zombie.lives, zombie.global_position, get_nodes_in_group("spikes").map(func(s: Node3D) -> Vector3: return s.global_position), zombie.state, zombie.target])
	zombie.free()
	get_first_node_in_group("spikes").free()
	player.health = Config.HEALTH
	player.bag.counts = {}


## The plan of the world, without building it
func _areas() -> void:
	for number in [1, 77, 4242]:
		var world := OpenWorld.new()
		world.number = number
		var kinds := {}
		var same := true
		var roads := true
		var nearest := 99
		for x in range(-12, 13):
			for y in range(-12, 13):
				var tile := Vector2i(x, y)
				var kind := world.kind_of(tile)
				kinds[kind] = kinds.get(kind, 0) + 1
				if kind == "town" and tile != Vector2i.ZERO:
					nearest = mini(nearest, maxi(absi(x), absi(y)))
				same = same and kind == world.kind_of(tile)
				for way in OpenWorld.AROUND:
					roads = roads and (way in world.exits_of(tile)) == (-way in world.exits_of(tile + way))
		print("world %d: %s, next town %d areas away" % [number, kinds, nearest])
		check(kinds.size() == 5 and roads and same, "every kind of area, and roads that meet, in world %d" % number)
		check(nearest >= 2 and nearest <= 5, "the next town is a journey, but not too far")
		var clear := true
		for x in range(-3, 4):
			for y in range(-3, 4):
				var plan := world.plan_of(Vector2i(x, y))
				var again := world.plan_of(Vector2i(x, y))
				clear = clear and str(plan.houses) == str(again.houses) and str(plan.trees) == str(again.trees)
				var edge := Rect2(plan.origin - Vector2.ONE * Config.TILE / 2, Vector2.ONE * Config.TILE).grow(0.1)
				for house in plan.houses:
					var room := TownPlan.room_of(house)
					clear = clear and edge.encloses(room)
					for road in plan.roads:
						clear = clear and not road.intersects(room)
					for tree in plan.trees:
						clear = clear and not room.grow(0.5).has_point(tree.at)
				for road in plan.roads:
					clear = clear and edge.encloses(road)
					for tree in plan.trees:
						clear = clear and not road.has_point(tree.at)
		var rare := {}
		for x in range(-12, 13):
			for y in range(-12, 13):
				var what := world.landmark_of(Vector2i(x, y))
				if what == "":
					continue
				rare[what] = rare.get(what, 0) + 1
				if rare[what] > 2:
					continue
				var plan := world.plan_of(Vector2i(x, y))
				var room := plan.trees.filter(func(tree: Dictionary) -> bool: return tree.at.distance_to(plan.landmark.at) < 5.0).size()
				clear = clear and room <= 3 and plan.landmark.kind == what and OpenWorld.tile_of(Vector3(plan.landmark.at.x, 0, plan.landmark.at.y)) == Vector2i(x, y)
		print("rare places in 625 areas: ", rare)
		check(rare.size() == 6 and rare.mine == 1 and rare.station == 1 and rare.tower == 1 and world.landmark_of(Vector2i(1, 1)) == "", "all sorts of rare places, but not beside the start")
		check(clear, "areas are always the same, and nothing stands on roads or in houses")
		world.free()


## Far away and back again, with everything as it was left
func _journey() -> void:
	paused = false
	OpenWorld.default_view = Config.VIEW
	change_scene_to_file("res://scenes/main.tscn")
	await _frames(5)
	var main := current_scene
	await _click(main.menu.go)
	main.pauses = false
	var world: OpenWorld = main.world
	var player: Player = main.player
	player.health = 1000000.0
	# Traces at home
	var home: Array = world.places[Vector2i.ZERO].openings[4]
	home[0]._set_boards(2)
	home[1].door_is_there()
	var chest := Chest.new()
	chest.bag.add("beans")
	player.stand(chest, Vector3(2, 0, 8), 0.0)
	world.places[Vector2i.ZERO].stoves[4].left = 100.0
	for zombie: Zombie in get_nodes_in_group("zombies").slice(0, 10):
		zombie.free()
	var left: int = main.horde._those_in(Vector2i.ZERO).size()

	# East along the road, faster than anyone runs
	var bare := 0
	var most := 0
	var lively := 0
	for i in 60 * 45:
		player.global_position = Vector3(6 + i * 0.4, 0.1, 0.5)
		player.velocity = Vector3.ZERO
		player.needs.food = 90.0
		player.needs.warmth = 90.0
		await _frames(1)
		var tile := OpenWorld.tile_of(player.global_position)
		if not world.places.has(tile) or not world.places[tile].done:
			bare += 1
		most = maxi(most, world.places.size())
		lively = maxi(lively, main.horde.alive())
	print("a journey of %.0f m: at most %d areas and %d zombies at once, %d nodes at the end" % [player.global_position.x, most, lively, get_node_count()])
	check(bare == 0, "the world is there before you are: %d frames without" % bare)
	check(most <= 9 and not world.places.has(Vector2i.ZERO), "and what lies behind is taken away")
	check(world.seen.size() >= 4, "the map remembers")

	# Every house out here can be entered, and everything in it be reached by zombies
	var houses := 0
	var reached := 0
	for tile: Vector2i in world.grids:
		for house in world.places[tile].plan.houses:
			houses += 1
			var step := TownPlan.doorstep(house)
			var way := world.path(Vector3(step.x, 0, step.y), Vector3(house.at.x, 0, house.at.y))
			if way.size() > 0 and way[-1].distance_to(Vector3(house.at.x, 0, house.at.y)) < 2.5:
				reached += 1
	check(reached == houses, "zombies can get into every house out here: %d of %d" % [reached, houses])

	# Animals and lakes out here
	var game := {}
	for animal: Animal in get_nodes_in_group("animals"):
		game[animal.kind] = game.get(animal.kind, 0) + 1
	var lakes := 0
	for x in range(-9, 10):
		for y in range(-9, 10):
			lakes += 1 if world.kind_of(Vector2i(x, y)) == "lake" else 0
	print("animals around: %s, lakes within nine areas: %d" % [game, lakes])
	var wild := world.grids.keys().filter(func(t: Vector2i) -> bool: return Config.GAME.has(world.kind_of(t)))
	check(wild.is_empty() == game.is_empty(), "animals live where they should")

	# From one area into the next
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	var border := roundf(player.global_position.x / Config.TILE) * Config.TILE + Config.TILE / 2
	_place(player, Vector3(border - 12, 0.1, 0), 0.0)
	await _frames(240)
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	player.health = 1000000.0
	var hunter: Zombie = main.horde.add(Vector3(border + 14, 0, 0.5))
	await _frames(2)
	hunter.hear(player.global_position, INF)
	await _frames(60 * 11)
	check(player.health < 1000000.0, "a zombie follows across the border of an area")

	# Saved far from home
	var data := SaveGame.make(main)
	check(data.world.states.has("0 0") and data.world.states["0 0"].things.filter(func(one: Dictionary) -> bool: return one.has("holds")).size() == 1, "home is in the save, though it isn't built")
	check(data.world.states["0 0"].things.filter(func(one: Dictionary) -> bool: return one.has("car")).size() == 1, "and so is its car")
	print("the save is %d KB after the journey" % (JSON.stringify(data).length() / 1024))

	# Back home
	_place(player, Vector3(0, 0.1, 6), 0.0)
	await _frames(400)
	check(world.places[Vector2i.ZERO].openings[4][0].boards == 2, "the boards are still there")
	check(world.places[Vector2i.ZERO].stoves[4].left < 60.0, "the fire has burned on: %.0f" % world.places[Vector2i.ZERO].stoves[4].left)
	check(get_node_count_in_group("chests") == 1 and get_first_node_in_group("chests").bag.count("beans") == 1, "and the chest")
	check(absi(main.horde._those_in(Vector2i.ZERO).size() - left) <= 3, "and the zombies: %d, before %d" % [main.horde._those_in(Vector2i.ZERO).size(), left])
	paused = true
	SaveGame.erase()


func _skill_tree() -> void:
	Skills.still = false
	var skills := Skills.new()
	check(skills.levels.size() == 5 and skills.spent() == 0 and skills.points_left() == Config.SKILL_POINTS, "five skills start at one")
	for i in 12:
		skills.raise("fighter")
	check(skills.levels.fighter == 10 and skills.points_left() == Config.SKILL_POINTS - 9, "a skill ends at ten")
	for i in 12:
		skills.raise("quiet")
	check(skills.points_left() == 0 and skills.spent() == Config.SKILL_POINTS, "no more than the points allow")
	skills.lower("quiet")
	skills.lower("quiet")
	check(skills.points_left() == 1 and skills.levels.quiet == 1, "a point can be taken back, but nothing goes below one")
	for id: String in Config.SKILLS:
		for what: String in Config.SKILLS[id]:
			var steps := true
			var ends: Array = Config.SKILLS[id][what]
			for level in range(2, 11):
				steps = steps and signf(Skills.at_level(id, what, level) - Skills.at_level(id, what, level - 1)) == signf(ends[1] - ends[0])
			check(steps, "every level of %s changes %s" % [id, what])
		check(Skills.text(id, 1) != Skills.text(id, 2) and Skills.text(id, 9) != Skills.text(id, 10), "and says so: " + Skills.text(id, 10))
	var copy := Skills.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(skills.to_dict())))
	check(copy.levels == skills.levels and copy.points_left() == 1, "skills survive saving")
	check(not copy.practise("runner", Skills.needed(1) - 1) and copy.practise("runner", 2.0) and copy.levels.runner == 2, "doing something raises its skill")
	check(absf(copy.practice.runner - 1.0) < 0.01 and copy.points_left() == 1, "what is too much counts for the next level, and points stay")
	var again := Skills.new()
	again.from_dict(JSON.parse_string(JSON.stringify(copy.to_dict())))
	check(again.practice == copy.practice, "practice survives saving")
	again.from_dict({"levels": {"fighter": 4}, "earned": 2.0})
	check(again.levels.fighter == 4 and again.practice.fighter == 0.0 and again.points_left() == Config.SKILL_POINTS - 1, "saves without it still fit, with their points")
	check(Skills.needed(9) > Skills.needed(1) * 3, "every level takes longer")
	copy.practise("fighter", 5000.0)
	copy.practise("runner", 5000.0)
	check(copy.levels.runner == 10 and copy.levels.fighter == 10 and copy.progress("runner") == 1.0 and not copy.practise("runner", 100.0), "until ten")
	Skills.still = true
	var old := Skills.new()
	old.from_dict({"chosen": ["easy_blows", "heavy_blows", "tough", "light_feet"], "earned": 1.0})
	check(old.levels.fighter == 10 and old.levels.quiet == 4 and old.levels.runner == 1 and old.points_left() == 6, "the skills of an older save become numbers")


## Skills grow by doing. K shows how far they are.
func _growing(main: Node3D) -> void:
	var player: Player = main.player
	player.learn(Skills.new({"fighter": 5, "runner": 3, "quiet": 3, "builder": 3}))
	Skills.still = false
	main.clock.day = 2
	main.clock.hour = Config.SUNRISE - 0.05
	await _frames(3)
	check(player.skills.practice.survivor == 0, "nothing for a night that isn't over")
	main.clock.hour = Config.SUNRISE + 0.05
	await _frames(20)
	check(player.skills.practice.survivor == Config.PRACTICE.night, "a night survived counts once")
	var before := player.most_health
	player.health = 40.0
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	var foe: Zombie = main.horde.add(player.global_position + Vector3(0, 0, -1.2))
	player._strike(foe, 1.0)
	check(player.skills.practice.fighter == Config.PRACTICE.blow, "a blow that hits is practice")
	player._strike(foe, 100.0)
	check(player.skills.practice.fighter == Config.PRACTICE.blow * 2 + Config.PRACTICE.kill, "and a kill more")
	player.skills.practice.fighter = Skills.needed(5) - 1.0
	player.practise("fighter", "blow")
	check(player.skills.levels.fighter == 6 and player.most_health > before and player.health > 40 and player.health < 50, "a new level works at once, and wounds stay")
	check("Fighter is now 6" in main.hud._news.text, "and is told")
	player.bag.counts = {"wood": 1, "beans": 1}
	player.craft("planks")
	player.needs.food = 20.0
	player.consume("beans")
	check(player.skills.practice.builder == Config.PRACTICE.make and player.skills.practice.survivor == Config.PRACTICE.night + Config.PRACTICE.eat, "so do making and eating")
	_place(player, STREET, 0.0)
	player.stamina.rest()
	for keys: Array in [[[KEY_W, KEY_SHIFT], "runner"], [[KEY_W, KEY_CTRL], "quiet"]]:
		for down: bool in [true, false]:
			for key: Key in keys[0]:
				var event := InputEventKey.new()
				event.keycode = key
				event.physical_keycode = key
				event.pressed = down
				Input.parse_input_event(event)
			await _frames(90 if down else 5)
		check(player.skills.practice[keys[1]] > 0, "%s grows on the way" % keys[1])
	await _press(KEY_K)
	var menu: StartMenu = main.menu
	check(menu != null and paused, "K opens the skills and the game waits")
	check(not menu.more.fighter.visible and menu.bars.survivor.value > 0.4, "it shows how far they are, and nothing to spend")
	await _press(KEY_K)
	check(not paused and main.menu == null and player.skills.practice.builder == Config.PRACTICE.make, "K closes them again")
	# Points left from the start, or from an older game
	var older := Skills.new({"fighter": 5})
	player.learn(older)
	await _press(KEY_K)
	menu = main.menu
	await _click(menu.less["fighter"])
	check(menu.skills.levels.fighter == 5, "what was learned stays")
	await _click(menu.more["runner"])
	await _click(menu.less["runner"])
	await _click(menu.more["fighter"])
	await _press(KEY_K)
	check(player.skills.levels.fighter == 6 and player.skills.points_left() == Config.SKILL_POINTS - 5, "points that are left can still be spent")
	Skills.still = true
	player.learn(Skills.new())
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()


## The dangerous sorts of zombies
func _sorts(main: Node3D) -> void:
	var player: Player = main.player
	var horde: Horde = main.horde
	var shares := {}
	for day in [1, 5, 10, 20, 40]:
		var count := {}
		for i in 2000:
			var sort := Config.sort_on(day, i / 2000.0)
			count[sort] = count.get(sort, 0) + 1
		shares[day] = count
	print("sorts of 2000 by day: ", shares)
	check(shares[1].plain == 2000 and shares[10].size() == 5, "only plain ones at first, every sort by day 10")
	check(shares[40].plain < shares[20].plain and shares[20].plain < shares[10].plain, "and it goes on getting harder after that")
	_place(player, STREET, 0.0)
	player.health = 100000.0
	var plain := horde.add(STREET + Vector3(3, 0, -30))
	var runner := horde.add(STREET + Vector3(0, 0, -30), -1, "runner")
	var brute := horde.add(STREET + Vector3(-3, 0, -30), -1, "brute")
	await _frames(3)
	for zombie: Zombie in [plain, runner, brute]:
		zombie.pace = zombie.traits.speed
		zombie.hear(STREET, INF)
	await _frames(180)
	check(runner.global_position.z > plain.global_position.z + 2.0 and brute.global_position.z < plain.global_position.z - 1.0, "runners are faster and brutes slower")
	check(Config.ZOMBIE_HUNT * Config.SORTS.runner.speed * (1.0 + Config.ZOMBIE_SPREAD) < Config.RUN_SPEED, "but you can outrun them all")
	brute.shove(STREET)
	check(brute.state == Zombie.State.STAGGER and brute.lives == Config.SORTS.brute.lives, "a brute doesn't fall over")
	for zombie: Zombie in [plain, runner, brute]:
		zombie.free()
	# Pressed together, they must stay on the ground
	var pile := []
	for i in 12:
		pile.append(horde.add(STREET + Vector3(0, 0, -20)))
	await _frames(2)
	var highest := 0.0
	for i in 240:
		if i % 60 == 0:
			for zombie: Zombie in pile:
				zombie.hear(STREET + Vector3(0, 0, -10), INF)
		await _frames(1)
		for zombie: Zombie in pile:
			highest = maxf(highest, zombie.global_position.y)
	var last: float = pile.map(func(z: Zombie) -> float: return z.global_position.y).max()
	check(highest < 6.0 and last < 2.2, "nobody flies: up to %.1f m, and %.1f m at the end" % [highest, last])
	for zombie: Zombie in pile:
		zombie.free()
	var screamer := horde.add(STREET + Vector3(0, 0, -25), -1, "screamer")
	var far := horde.add(STREET + Vector3(0, 0, -60))
	await _frames(3)
	screamer.hear(STREET, INF)
	await _frames(60)
	check(far.state == Zombie.State.IDLE, "a screamer takes a moment")
	await _frames(60)
	check(far.hunts(), "and then calls the others")
	far.state = Zombie.State.IDLE
	screamer.state = Zombie.State.IDLE
	screamer._hoarse = 0.0
	screamer.hear(STREET, INF)
	screamer.shove(STREET)
	await _frames(120)
	check(far.state == Zombie.State.IDLE, "a shove in time keeps it quiet")
	screamer.free()
	far.free()


func _weapons(main: Node3D) -> void:
	var player: Player = main.player
	var horde: Horde = main.horde
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	player.learn(Skills.new())
	player.health = 100000.0
	player.bag.counts = {"axe": 1, "spear": 1, "pistol": 1, "rounds": 2, "planks": 2, "nails": 2, "cloth": 1}
	_place(player, STREET, 0.0)
	var need := {}
	for weapon: String in ["crowbar", "axe", "spear"]:
		player.hold(weapon)
		var zombie := horde.add(STREET + Vector3(0, 0, -(Config.WEAPONS[weapon].reach - 0.4)))
		zombie.set_physics_process(false)
		await _frames(2)
		need[weapon] = 0
		while zombie.state != Zombie.State.DEAD and need[weapon] < 9:
			player.stamina.rest()
			player.hit()
			need[weapon] += 1
			await _frames(int(Config.WEAPONS[weapon].wait * 60) + 3)
		zombie.free()
	check(need == {"crowbar": 3, "axe": 2, "spear": 3}, "blows needed: %s" % need)
	player.hold("pistol")
	var target := horde.add(STREET + Vector3(0, 0, -22))
	var witness := horde.add(STREET + Vector3(3, 0, 40))
	for zombie: Zombie in [target, witness]:
		zombie.set_physics_process(false)
	player.look = Vector2.ZERO
	await _frames(40)
	# Aim as a player does: the camera is beside the shoulder
	var to: Vector3 = target.global_position + Vector3.UP - player.camera.global_position
	player.look = Vector2(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))
	await _frames(40)
	var before: int = player.killed
	player.hit()
	check(target.state == Zombie.State.DEAD and player.killed == before + 1, "a shot puts one down from 22 meters")
	check(witness.hunts() and player.bag.count("rounds") == 1, "and is heard far away")
	await _frames(40)
	player.hit()
	await _frames(40)
	player.hit()
	check(player.bag.count("rounds") == 0, "without rounds it only clicks")
	player.bag.take("pistol")
	check(player.weapon == "crowbar", "what is gone isn't in the hand")
	player._next_weapon()
	check(player.weapon == "axe", "Q takes the next one")
	var kept := player.to_dict()
	check(kept.weapon == "axe", "the weapon is saved")
	player.bag.take("spear")
	player.craft("spear")
	check(player.bag.count("spear") == 1 and player.bag.count("planks") == 0, "a spear can be made")
	target.free()
	witness.free()
	player.hold("crowbar")
	player.killed = 0


func _hunting(main: Node3D) -> void:
	var player: Player = main.player
	var horde: Horde = main.horde
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	player.learn(Skills.new())
	player.health = 100.0
	player.bag.counts = {"spear": 1}
	player.hold("spear")
	_place(player, STREET, 0.0)
	var deer := Animal.new("deer")
	deer.grid = main.world
	deer.position = STREET + Vector3(0, 0, -9)
	horde.add_child(deer)
	await _frames(2)
	Noises.make(self, player.global_position, Config.NOISE_SNEAK)
	check(deer.state == Animal.State.GRAZE, "a deer doesn't hear you sneak")
	Noises.make(self, player.global_position, Config.NOISE_WALK)
	await _frames(60)
	check(deer.state == Animal.State.FLEE and deer.global_position.distance_to(player.global_position) > 14.0, "but it hears you walk, and is gone")
	deer.state = Animal.State.GRAZE
	deer.set_physics_process(false)
	deer.global_position = STREET + Vector3(0, 0, -Config.NOISE_SNEAK * Config.ANIMAL_EARS - 0.3)
	player.stamina.rest()
	player.hit()
	await _frames(20)
	check(deer.state == Animal.State.DEAD, "a spear reaches it from where it can't hear you")
	player.look = Vector2.ZERO
	player.global_position = STREET + Vector3(0, 0, -1.2)
	await _frames(3)
	check(player.thing_in_reach() == deer, "the meat can be taken")
	deer.use(player)
	check(player.bag.count("meat") == Config.ANIMALS.deer.meat and int(main.world.state(Vector2i.ZERO).hunted) == 1, "meat, and one deer fewer")
	main.world.state(Vector2i.ZERO).erase("hunted")
	player.place = Needs.Place.OUTSIDE
	player.craft("roast")
	check(player.bag.count("roast") == 0, "no roast without a fire")
	player.place = Needs.Place.BY_FIRE
	player.craft("roast")
	check(player.bag.count("roast") == 1 and player.bag.count("meat") == Config.ANIMALS.deer.meat - 1, "but by one")

	var hole := FishHole.new()
	main.add_child(hole)
	check(hole.why_not(player) != "", "no fish without a rod")
	player.bag.counts = {"rod": 1}
	player.now = 5000.0
	var tries := 0
	while hole.why_not(player) == "" and tries < 100:
		hole.use(player)
		tries += 1
	check(player.bag.count("fish") == Config.FISH_A_DAY, "a hole gives only so many fish a day")
	player.now += Weather.day_long() + 1.0
	check(hole.why_not(player) == "", "and more the next day")
	hole.free()

	player.bag.counts = {"snare": 1}
	await _frames(2)
	player.consume("snare")
	check(player.placing.why.begins_with("No hares") and player.bag.count("snare") == 1, "snares are for the forest")
	player.stop_placing()
	var snare := Snare.new()
	snare.player = player
	snare.set_up(player.now)
	main.add_child(snare)
	check(not snare.has_caught(), "a snare takes its time")
	player.now += Config.SNARE_LONG * Weather.day_long() + 1.0
	check(snare.has_caught(), "and then has a hare")
	var copy := Snare.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(snare.to_dict())))
	check(is_equal_approx(copy.ready_at, snare.ready_at), "a snare survives saving")
	copy.free()
	snare.use(player)
	check(player.bag.count("meat") == 1, "which is meat")
	if is_instance_valid(snare):
		snare.free()
	player.bag.counts = {}


## Trees, rocks, cars and furniture, with the mouse
func _gathering(main: Node3D) -> void:
	var player: Player = main.player
	var town: TownBuilder = main.town
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	player.learn(Skills.new())
	player.dead = false
	player.health = 100.0
	player.bag.counts = {"axe": 1}
	player.hold("axe")
	var rocks := get_nodes_in_group("breakables").filter(func(b: Breakable) -> bool: return b.kind == "rock")
	check(rocks.size() >= 6, "there are rocks around the town: %d" % rocks.size())

	var tree: Dictionary = {}
	for one in town.plan.trees:
		var beside := Vector3(one.at.x, 0.1, one.at.y + 1.0)
		if one.height > 8 and main.world.is_free(beside) and town.trees_near(beside, 3.0).size() == 1 and rocks.all(func(b: Breakable) -> bool: return b.global_position.distance_to(beside) > 6.0):
			tree = one
			break
	var at := Vector3(tree.at.x, 0, tree.at.y)
	_place(player, at + Vector3(0, 0.1, 1.0), 0.0)
	await _frames(5)
	check(player.to_gather() is Dictionary and player.to_gather().number == tree.number, "you can tell which tree is meant")
	player.look.x = PI
	check(player.to_gather() == null, "but not behind you")
	player.look.x = 0.0
	check(not main.world.is_free(at), "it stands in the way")
	var listener: Zombie = main.horde.add(main.world.near_free(at + Vector3(0, 0, 30)))
	listener.set_physics_process(false)
	var blows := 0
	while not town.felled.has(tree.number) and blows < 40:
		player.stamina.rest()
		player._wait = 0.0
		await _mouse(MOUSE_BUTTON_LEFT)
		await _frames(25)
		blows += 1
		if blows == 1:
			check(not listener.hunts(), "chopping isn't heard from 30 meters")
	check(blows == TownBuilder.blows_for(tree), "an axe takes %d blows, not %d" % [TownBuilder.blows_for(tree), blows])
	check(listener.hunts(), "a falling tree is")
	listener.free()
	check(main.world.is_free(at), "the way is free now")
	await _frames(120)
	var piles := get_nodes_in_group("piles")
	check(piles.size() == 1 and piles[0].visible and piles[0].holds.wood == TownBuilder.wood_of(tree) and TownBuilder.wood_of(tree) >= 2, "and there lies the wood")
	piles[0].use(player)
	await _frames(2)
	check(player.bag.count("wood") == TownBuilder.wood_of(tree) and get_node_count_in_group("piles") == 0, "to be taken")
	_place(player, at + Vector3(0, 0.1, 1.0), 0.0)
	Input.action_press("forward")
	await _frames(60)
	Input.action_release("forward")
	check(player.global_position.z < at.z - 0.5, "nothing invisible is left standing")

	# With the wrong and with the slow tool
	player.bag.counts = {"spear": 1}
	player.hold("spear")
	check(player.gather_blow("tree") == 0 and player.gather_blow("rock") == 0, "a spear is no use")
	player.hold("crowbar")
	check(player.gather_blow("tree") > 0 and player.gather_blow("tree") < 0.5, "a crowbar fells trees, but slowly")
	player.learn(Skills.new({"builder": 10}))
	check(player.gather_blow("rock") > 2.0, "builders work faster")
	player.learn(Skills.new())

	# Everything that can be taken apart
	for kind: String in ["rock", "car", "table", "crate", "stall"]:
		var thing: Breakable = get_nodes_in_group("breakables").filter(func(b: Breakable) -> bool: return b.kind == kind and (kind != "rock" or b.iron))[0]
		var gives := thing.gives()
		var key := thing.key()
		var where := thing.global_position
		player.bag.counts = {}
		player.bag.most = 40
		var stood := false
		for i in 16:
			var side := Vector3(sin(i * TAU / 16), 0, cos(i * TAU / 16))
			player.global_position = where + side * (0.6 + maxf(thing.half.x, thing.half.z)) + Vector3.UP * 0.05
			player.velocity = Vector3.ZERO
			player.look.x = _turn_to(player.global_position, where)
			await _frames(4)
			if player.to_gather() is Breakable and player.to_gather() == thing:
				stood = true
				break
		check(stood, "one can stand at a %s" % kind)
		var needed := ceili(thing.left / player.gather_blow(kind))
		for i in needed:
			player._land_blow()
		check(town.broken.has(key), "%d blows take a %s apart" % [needed, kind])
		check(gives.keys().all(func(id: String) -> bool: return player.bag.count(id) == gives[id]), "a %s gives %s" % [kind, gives])
		if kind != "car" and where.y < 1.0:
			check(main.world.is_free(where), "and its place is free")
	player.bag.most = 2
	player.bag.counts = {"soup": 2}
	player.gain({"stone": 2}, player.global_position)
	check(get_node_count_in_group("piles") == 1 and player.bag.count("stone") == 0, "what doesn't fit lies on the ground")
	get_first_node_in_group("piles").free()

	# Nothing of this was looted
	player.bag.most = 16
	player.bag.counts = {"wood": 3, "stone": 2, "iron": 2, "hide": 1}
	player.place = Needs.Place.BY_FIRE
	for id: String in ["cloth", "axe", "nails", "nails", "planks", "planks", "spear"]:
		player.craft(id)
	check(player.bag.count("axe") == 1 and player.bag.count("spear") == 1 and player.bag.count("nails") == 6, "tools from what nature gives: %s" % player.bag.counts)
	player.bag.counts = {}
	player.hold("crowbar")


## Finding, mending and driving a car
func _car(main: Node3D) -> void:
	var player: Player = main.player
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	player.learn(Skills.new())
	for number in 12:
		var plan := TownPlan.new(number, "town" if number % 2 else "village")
		check(not plan.jeep.is_empty(), "a car that can be mended in area %d" % number)
		if not plan.jeep.is_empty():
			check(plan.houses.all(func(h: Dictionary) -> bool: return not TownPlan.room_of(h).grow(1.0).has_point(plan.jeep.at)), "which isn't in a house")
	check(TownPlan.new(3, "forest").jeep.is_empty(), "but none in the forest")
	var cars := get_nodes_in_group("cars")
	check(cars.size() == 1, "one in the first town: %d" % cars.size())
	var car: Car = cars[0]
	check(car.needs() == "a battery, a wheel and fuel", "it needs a lot: " + car.needs())
	check(not main.world.is_free(car.global_position), "zombies go around it")
	var parts := {}
	for node in car.get_children():
		if node is CarPart:
			parts[node.what] = node
	player.bag.counts = {"battery": 1, "wheel": 1, "fuel": 2, "nails": 4}
	player.global_position = car.global_transform * Vector3(-1.6, 0.05, 0.1)
	player.look.x = _turn_to(player.global_position, car.global_position)
	await _frames(40)
	check(car.known, "seeing it puts it on the map")
	check(player.thing_in_reach() == parts.door, "one can get to its door")
	parts.door.use(player)
	check(player.car == null, "it doesn't start yet")
	for what: String in ["hood", "wheel", "tank"]:
		check(parts[what].can_use(player), "something can be done at the " + what)
		parts[what].use(player)
	check(car.runs() and player.bag.count("battery") + player.bag.count("wheel") == 0 and player.bag.count("fuel") == 1, "then it can go")
	check(not parts.wheel.can_use(player) and parts.hood.can_use(player), "what is done is done")
	var worn := car.condition
	parts.hood.use(player)
	check(car.condition > worn and player.bag.count("nails") == 0, "nails mend it")

	# On the longest street
	var road := main.plan.roads[0] as Rect2
	var start := Vector3(road.get_center().x, 0, road.end.y - 12.0)
	for breakable: Breakable in get_nodes_in_group("breakables"):
		if breakable.kind == "car" and absf(breakable.global_position.x - start.x) < 6.0:
			main.town.take_apart(breakable)
			breakable.global_position.y = -10.0
	main.world.unpark(car)
	car.global_transform = Transform3D(Basis(), start)
	player.get_in(car)
	check(player.car == car and main.world.is_free(car.global_position), "one sits in it")
	var listener: Zombie = main.horde.add(start + Vector3(24, 0, -30))
	listener.set_physics_process(false)
	var tank := car.fuel
	Input.action_press("forward")
	await _frames(300)
	check(car.speed > Config.CAR_SPEED * 0.9 and start.z - car.global_position.z > 45.0, "it is fast: %.1f" % car.speed)
	check(car.fuel < tank and tank - car.fuel < 0.2, "and drinks")
	check(listener.hunts(), "everyone hears it")
	listener.free()
	check(player.global_position.distance_to(car.global_position) < 1.0 and player.place == Needs.Place.INSIDE, "the driver comes along, out of the cold")
	player.get_out()
	check(player.car == car, "nobody jumps out at full speed")
	var victim: Zombie = main.horde.add(car.global_position + Vector3(0.3, 0, -14))
	victim.set_physics_process(false)
	var killed := player.killed
	var whole := car.condition
	await _frames(70)
	check(player.killed == killed + 1 and car.condition < whole and car.condition > whole - 8.0, "it runs zombies over, which costs a little")
	Input.action_release("forward")
	Input.action_press("back")
	await _frames(50)
	Input.action_release("back")
	await _frames(120)
	check(absf(car.speed) < 0.1, "it brakes")
	var turned := car.rotation.y
	Input.action_press("forward")
	Input.action_press("left")
	await _frames(60)
	Input.action_release("left")
	Input.action_release("forward")
	check(car.rotation.y > turned + 0.3, "A turns it to the left: %.2f" % (car.rotation.y - turned))
	car.speed = 0.0
	car._flow = Vector3.ZERO

	# What it takes for you, and when it no longer does
	var health := player.health
	player._since_hurt = 100.0
	whole = car.condition
	player.hurt(20.0, player.global_position + Vector3(2, 0, 0))
	check(player.health == health and car.condition < whole, "it takes the strikes")
	var striker: Zombie = main.horde.add(car.global_transform * Vector3(-1.5, 0, 0.1))
	whole = car.condition
	striker.hear(player.global_position, INF)
	await _frames(120)
	check(car.condition < whole, "zombies beat on it")
	striker.free()
	car.condition = 1.0
	player.hurt(20.0, player.global_position + Vector3(2, 0, 0))
	check(not car.runs(), "until it breaks down")
	player.hurt(20.0, player.global_position + Vector3(2, 0, 0))
	check(player.health < health, "then it is no shelter")
	player.health = 100.0
	car.condition = 60.0

	# A crash
	var wall := StaticBody3D.new()
	MeshKit.solid(wall, Vector3.ZERO, Vector3(20, 4, 1))
	main.add_child(wall)
	car.global_transform = Transform3D(Basis(), start)
	wall.global_position = start + Vector3(0, 0, -30)
	Input.action_press("forward")
	await _frames(240)
	Input.action_release("forward")
	check(car.condition < 50.0 and car.global_position.z > wall.global_position.z, "walls stop it, and hurt it")
	wall.free()
	await _frames(5)

	car.trunk.bag.add("beans")
	var now := player.to_dict()
	check(car.gap_to(SaveGame.vector(now.at)) > 0.3, "one is saved beside the car")
	player.get_out()
	await _frames(20)
	check(player.car == null and car.gap_to(player.global_position) > 0.25 and not player._shape.disabled, "getting out")
	check(not main.world.is_free(car.global_position), "and it stands in the way again")
	var copy := Car.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(car.to_dict())))
	check(copy.runs() and copy.known and copy.trunk.bag.count("beans") == 1 and is_equal_approx(copy.fuel, car.fuel), "a car survives saving")
	copy.free()

	# What one can fit to it
	player.bag.counts = {"ram": 1, "big_tank": 1, "chains": 1, "muffler": 1}
	var loud := car.loudness()
	whole = car.condition
	for what: String in Car.FITS:
		check(parts[what].can_use(player) and "fit the" in parts[what].prompt(player), "something can be fitted: " + parts[what].prompt(player))
		parts[what].use(player)
	check(car.fitted.size() == 4 and player.bag.size() == 0 and not parts.exhaust.can_use(player), "four things fit")
	check(car.loudness() < loud * 0.7 and car.tank() == Config.BIG_TANK, "a muffler makes it quieter, a tank holds more")
	var again := Car.new()
	again.from_dict(JSON.parse_string(JSON.stringify(car.to_dict())))
	check(again.fitted.size() == 4, "they survive saving")
	again.free()
	again = Car.new() # as it was saved before there were any
	var old := car.to_dict()
	old.erase("fitted")
	again.from_dict(old)
	check(again.fitted.is_empty(), "an older save has none")
	again.free()
	main.world.unpark(car)
	car.global_transform = Transform3D(Basis(), start)
	player.get_in(car)
	Input.action_press("forward")
	await _frames(200)
	victim = main.horde.add(car.global_position + Vector3(0.3, 0, -14))
	victim.set_physics_process(false)
	whole = car.condition
	await _frames(70)
	Input.action_release("forward")
	check(victim.state == Zombie.State.DEAD and whole - car.condition < Config.CAR_BUMP * 0.5, "with a ram that costs little: %.1f" % (whole - car.condition))
	player.get_out(true)
	await _frames(5)
	car.fuel = 0.0
	check(car.needs() == "fuel", "an empty tank")
	car.world.unpark(car)
	car.free()
	player.killed = 0
	player.bag.counts = {}
	player.look = Vector2.ZERO


## The horde every seventh evening, and the plane
func _events() -> void:
	check(Events.next_night(1, 8.0) == 7 and Events.next_night(6, 23.0) == 7 and Events.next_night(7, 10.0) == 14 and Events.next_night(8, 1.0) == 14, "every seventh evening")
	check(Events.horde_size(7) == Config.HORDE_SIZE and Events.horde_size(14) > Config.HORDE_SIZE and Events.horde_size(700) == Config.HORDE_MOST, "each one larger, up to a point")
	for number in 12:
		var plan := TownPlan.new(number, ["forest", "farm", "lake"][number % 3], Vector2i(number, 2), [Vector2i.LEFT, Vector2i.DOWN] as Array[Vector2i])
		var at := Events.open_spot(plan, number)
		check(at != Vector2.INF and OpenWorld.tile_of(Vector3(at.x, 0, at.y)) == Vector2i(number, 2) and plan.trees.all(func(t: Dictionary) -> bool: return t.at.distance_to(at) > 4.0), "a clearing for supplies in area %d" % number)
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	await _frames(3)
	var player: Player = main.player
	var events: Events = main.events
	var horde: Horde = main.horde
	var said: Array[String] = []
	player.says.connect(func(text: String) -> void: said.append(text))
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	main.world.state(Vector2i.ZERO).grown = 9999
	main.weather.begins = 1e9
	horde.next_group = 1e9
	events.next_drop = 1e9
	Weather.calm = false
	player.most_health = 1e6
	player.health = 1e6
	main.clock.day = 6
	main.clock.hour = 6.0
	await _frames(3)
	check(events.told == 0 and said.is_empty(), "nothing is known two days before")
	main.clock.hour = 8.0
	await _frames(3)
	check(events.told == 1 and said.any(func(t: String) -> bool: return "tomorrow evening" in t), "the day before one knows: %s" % [said])
	main.clock.day = 7
	main.clock.hour = 17.5
	await _frames(3)
	check(events.told == 2 and events.those().is_empty(), "two hours before it is close")
	main.clock.hour = 19.01
	await _frames(3)
	var first := events.those().size()
	check(events.is_on() and events.waves == Config.HORDE_WAVES - 1 and first >= 3, "then the first wave comes: %d" % first)
	check(events.those().all(func(z: Zombie) -> bool: return z.global_position.distance_to(player.global_position) > 60.0), "from far away")
	var data: Dictionary = JSON.parse_string(JSON.stringify(events.to_dict()))
	var copy := Events.new()
	copy.from_dict(data)
	check(copy.night == 7 and copy.told == 3 and copy.waves == events.waves, "it survives saving")
	copy.free()
	var one: Zombie = events.those()[0]
	check(one.to_dict().horde, "and so do its zombies")
	await _frames(int(60 * (Config.HORDE_PAUSE + 5)))
	check(events.waves <= Config.HORDE_WAVES - 2, "more follow")
	var close := events.those().filter(func(z: Zombie) -> bool: return z.global_position.distance_to(player.global_position) < 12.0).size()
	check(close >= first / 2, "and they find you: %d of %d" % [close, first])
	events.waves = 0
	for zombie in events.those():
		zombie.free()
	Skills.still = false
	await _frames(3)
	Skills.still = true
	check(not events.is_on() and events.night == 14 and player.skills.practice.fighter == Config.PRACTICE.horde, "whoever beats it is a better fighter")

	# Supplies from the sky
	main.clock.day = 8
	main.clock.hour = 9.0
	events.close_drops = 0.0
	events.next_drop = main.clock.total() + 5.0
	await _frames(3)
	check(not events.drop.is_empty() and not events.drop.landed and not events.drop_known, "a plane is on its way, and nobody knows")
	var goal := SaveGame.vector(events.drop.at)
	check(goal.distance_to(player.global_position) > 250.0, "to a place far away: %.0f m" % goal.distance_to(player.global_position))
	events.drop.time = main.clock.total()
	said.clear()
	await _frames(12)
	check(events.crate == null, "the crate isn't there before it has landed")
	check(JSON.parse_string(JSON.stringify(events.to_dict())).drop.landed, "whoever saves now finds it later")
	events._plane.has_landed = true
	await _frames(2)
	check(events.drop_known and events.crate != null and said.any(func(t: String) -> bool: return t.begins_with("A plane!")), "it drops them where one can see it")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(events.to_dict()))
	check(kept.drop.landed and kept.drop.spot.holds.size() >= 5, "and the crate is in the save")
	events.drop.time = main.clock.total() - Weather.day_long() / 6.0 # four hours ago
	player.global_position = goal + Vector3(0, 0.1, 40)
	main.world.settle(player.global_position)
	await _frames(5)
	check(int(events.drop.guards) == Config.DROP_GUARDS + int(4.0 * Config.DROP_GUARDS_HOUR), "the later one comes, the more are there: %d" % int(events.drop.guards))
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	for wolf in get_nodes_in_group("animals"):
		wolf.free()
	horde.packs.clear()
	player.global_position = goal + Vector3(0, 0.1, 1.4)
	player.look.x = 0.0
	player.bag.counts = {}
	await _frames(20)
	check(player.thing_in_reach() == events.crate.spot, "one can get to the crate")
	events.crate.spot.use(player)
	check(player.bag.count("medkit") >= 1 and player.bag.count("fuel") >= 1, "good things are in it")
	await _frames(3)
	check(events.drop.is_empty() and events.crate == null and events.next_drop > main.clock.total() + Weather.day_long(), "then the next one is days away")
	var started: Vector3 = player.global_position
	player.global_position = Vector3(0, 0.1, 6)
	main.world.settle(player.global_position)
	main.clock.hour = 9.0
	events.close_drops = 1.0
	events.next_drop = main.clock.total() + 5.0
	await _frames(3)
	check(events.drop.get("close", false), "some come down close by")
	player.global_position = Vector3(40, 0.1, 6)
	events.drop.time = main.clock.total()
	said.clear()
	await _frames(12)
	var gap: float = SaveGame.vector(events.drop.at).distance_to(player.global_position)
	check(gap > Config.DROP_NEAR.x - 2.0 and gap < Config.DROP_NEAR.y + 2.0, "where the survivor is by then: %.0f m" % gap)
	check(said.any(func(t: String) -> bool: return "close by" in t), "and the words say so")
	var waited := 0
	while events.crate == null and waited < 60 * 40:
		player.needs.food = 90.0
		await _frames(1)
		waited += 1
	check(events.crate != null and waited > 60 * 12, "one can watch it fall: %.0f s" % (waited / 60.0))
	await _frames(3)
	check(get_nodes_in_group("zombies").all(func(z: Zombie) -> bool: return z.global_position.distance_to(player.global_position) > Config.ZOMBIE_CLEAR_START - 3.0), "and whoever it draws comes from further off")
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	events._forget_drop("")
	events.next_drop = 1e9
	events.close_drops = 0.0
	player.global_position = started
	main.world.settle(started)
	await _frames(3)
	# Wounds
	Settings.injuries = true
	player.learn(Skills.new())
	player.needs.food = 90.0
	player.needs.warmth = 90.0
	player.injuries.fever = 1000.0
	player._since_hurt = 100.0
	player.health = 60.0
	await _frames(120)
	check(player.health < 60.0 and player.health > 59.0, "a fever costs health, slowly: %.2f" % player.health)
	player.health = 40.0
	await _frames(60)
	check(player.health == 40.0, "but it doesn't kill")
	player.bag.counts = {"medicine": 1, "splint": 1, "bandage": 1}
	player.consume("medicine")
	check(player.injuries.fever == 0 and player.bag.count("medicine") == 0, "medicine is used up")
	player.consume("splint")
	check(player.bag.count("splint") == 1, "a splint isn't wasted")
	player.health = player.most_health
	player.injuries.dirty = 100.0
	player.consume("bandage")
	check(player.injuries.dirty == 0 and player.bag.count("bandage") == 0, "a bandage cleans a bite, even in full health")
	Settings.injuries = false

	# The radio
	var radio: Radio = main.radio
	var spoken: Array[String] = []
	radio.speaks.connect(func(text: String) -> void: spoken.append(text))
	main.clock.day = 12
	main.clock.hour = 9.0
	main.weather.begins = main.clock.total() + Weather.day_long() / 4.0
	events.next_drop = main.clock.total() + Weather.day_long() / 6.0
	events.night = 14
	events.told = 0
	player.bag.counts = {"old_radio": 1, "battery": 1, "nails": 2}
	await _frames(3)
	check(spoken.is_empty() and not events.drop.is_empty() and not events.drop_known, "without a radio one hears nothing")
	player.craft("radio")
	check(player.bag.count("radio") == 1 and player.bag.count("battery") == 0, "a broken radio can be mended")
	await _frames(3)
	check(spoken.size() == 1 and "blizzard comes in 6 hours" in spoken[0] and "in 2 days" in spoken[0] and "A plane will drop" in spoken[0], "it tells what comes: %s" % [spoken])
	check(events.drop_known, "and marks the drop before it falls")
	await _frames(20)
	check(spoken.size() == 1, "once in the morning")
	main.clock.hour = Config.RADIO_EVENING + 0.1
	await _frames(3)
	check(spoken.size() == 2, "and once in the evening")
	player.consume("radio")
	check(spoken.size() == 3 and player.bag.count("radio") == 1, "and whenever one listens")
	Weather.calm = true
	main.free()
	await _frames(2)


## A pack in the nearest forest
func _wolves() -> void:
	check(Config.pack_on(1) == 0 and Config.pack_on(2) == Config.WOLVES_PACK and Config.pack_on(99) == Config.WOLVES_MOST, "packs come on the second day and grow")
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	await _frames(3)
	var world: OpenWorld = main.world
	var player: Player = main.player
	var horde: Horde = main.horde
	var forest := Vector2i.ZERO
	var packs := 0
	for x in range(-6, 7):
		for y in range(-6, 7):
			var tile := Vector2i(x, y)
			packs += 1 if world.has_wolves(tile) else 0
			if world.kind_of(tile) == "forest" and (forest == Vector2i.ZERO or tile.length_squared() < forest.length_squared()):
				forest = tile
	check(not world.has_wolves(Vector2i.ZERO) and packs > 25 and packs < 80, "packs live in the wild: %d in 169 areas" % packs)
	main.clock.day = 2
	main.clock.hour = 10.0
	var middle := OpenWorld.middle_of(forest)
	player.global_position = middle + Vector3(0, 0.1, 0)
	world.settle(player.global_position)
	var spot := Vector3.INF
	for i in 400: # a place without trees or houses near by
		var at := middle + Vector3(fmod(i * 37.0, 160.0) - 80.0, 0.1, fmod(i * 53.0, 160.0) - 80.0)
		if world.home_at(at).is_empty() and world.places[forest].trees_near(at, 4.0).is_empty() and world.is_free(at):
			spot = at
			break
	_place(player, spot, 0.0)
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	for old in horde.packs:
		for wolf in old.wolves:
			wolf.free()
	horde.packs.clear()
	for tile: Vector2i in world.grids:
		world.state(tile).grown = 9999
	horde._bring_wolves(forest)
	check(world.has_wolves(forest) == (horde.packs.size() == 1), "a pack comes only where one lives")
	for old in horde.packs:
		for wolf in old.wolves:
			wolf.free()
	horde.packs.clear()
	player.learn(Skills.new())
	var said: Array[String] = []
	player.says.connect(func(text: String) -> void: said.append(text))
	var pack := horde.add_pack(spot + Vector3(0, 0, -32), 3, forest)
	await _frames(10)
	check(pack.mode == Pack.Mode.STALK and said.any(func(text: String) -> bool: return text.begins_with("Wolves howl in the north")), "they howl first: %s" % [said])
	var seconds := 0.0
	while pack.mode == Pack.Mode.STALK and seconds < 40.0:
		await _frames(30)
		seconds += 0.5
	check(absf(seconds - Config.WOLF_CIRCLES) < 1.5 and player.health == Config.HEALTH, "and circle for %.0f seconds without harm" % seconds)
	check(pack.nearest() < 22.0, "coming closer meanwhile: %.0f m" % pack.nearest())
	var crouched := false
	seconds = 0.0
	while player.health == Config.HEALTH and seconds < 25.0:
		await _frames(2)
		seconds += 1.0 / 30
		crouched = crouched or pack.wolves.any(func(w: Wolf) -> bool: return w.act == Wolf.Act.CROUCH)
	check(player.health < Config.HEALTH and crouched, "someone who does nothing is bitten after a crouch, in %.1f s" % seconds)

	# A torch, then a campfire, then a roof
	player.bag.counts = {"torch": 1}
	player.hold("torch")
	await _frames(120)
	check(pack.mode == Pack.Mode.STALK, "a torch holds them off")
	player.health = 100.0
	await _frames(60 * 12)
	check(player.health == 100.0 and player.torch_left < Config.TORCH_LASTS - 10.0, "as long as it burns")
	player.torch_left = 0.05
	await _frames(10)
	check(player.weapon == "crowbar" and player.bag.count("torch") == 0, "then it is gone")
	var fire := Campfire.new()
	fire.left = 400.0
	player.stand(fire, spot + Vector3(1.5, 0, 0), 0.0)
	fire.player = player
	pack._bored = 0.0
	var closest := INF
	for i in 60 * 10:
		await _frames(1)
		for wolf in pack.wolves:
			closest = minf(closest, wolf.global_position.distance_to(fire.global_position))
	check(player.global_position.distance_to(spot) < 4.0, "and they don't push you around: %.1f m" % player.global_position.distance_to(spot))
	check(player.health == 100.0 and closest > Config.WOLF_FIRE - 2.5, "none comes near a fire: %.1f m" % closest)
	pack._bored = Config.WOLF_PATIENCE
	await _frames(5)
	check(pack.mode == Pack.Mode.FLEE, "and after a while they leave")
	fire.free()

	# Loud things, blows and shoves
	pack._rests = 0.0
	pack.mode = Pack.Mode.HUNT
	Noises.make(self, player.global_position, Config.NOISE_SHOT)
	check(pack.mode == Pack.Mode.FLEE, "a shot drives them away")
	pack.mode = Pack.Mode.HUNT
	var one := pack.wolves[0]
	for wolf in pack.wolves:
		wolf.set_physics_process(false)
		wolf.global_position = spot + Vector3(20 + wolf.number * 2, 0, 20)
	_place(player, spot, 0.0)
	one.global_position = spot + Vector3(0, 0, -1.4)
	one.act = Wolf.Act.CROUCH
	player.look.x = 0.0
	player._wait = 0.0
	player.stamina.rest()
	player.shove()
	check(one.act == Wolf.Act.BACK and one.global_position.distance_to(player.global_position) > 2.2, "a shove breaks off a leap")
	var kills := 0
	for wolf: Wolf in pack.wolves.duplicate():
		if kills == 2:
			break
		wolf.global_position = spot + Vector3(0, 0, -1.3)
		for blow in 2:
			player._land_blow()
		check(wolf.state == Animal.State.DEAD, "two blows kill a wolf")
		wolf.global_position = spot + Vector3(-3, 0, 0)
		kills += 1
		if kills == 1:
			check(pack.mode == Pack.Mode.HUNT, "the others go on")
	check(pack.mode == Pack.Mode.FLEE, "until half of them are dead")
	check(int(world.state(forest).wolves_gone) == 2 and get_node_count_in_group("wolves") == 1, "and the dead are missing")
	player.global_position = one.global_position + Vector3(0, 0.1, 0.8)
	player.bag.counts = {}
	await _frames(3)
	one.use(player)
	check(player.bag.count("hide") == 1 and player.bag.count("meat") == 1 and not world.state(forest).has("hunted"), "a wolf gives meat and a hide")

	# In a car nobody is bitten
	var car := Car.new()
	car.battery = true
	car.wheel = true
	car.fuel = 2.0
	player.stand(car, spot, 0.0)
	player.get_in(car)
	pack.mode = Pack.Mode.HUNT
	pack._left = 0.0
	for wolf in pack.wolves:
		wolf.set_physics_process(true)
	player.health = 100.0
	await _frames(60 * 6)
	check(player.health == 100.0, "nor bitten in a car")
	main.free()
	await _frames(2)


## A fire in the open, built with the mouse
func _campfire(main: Node3D) -> void:
	var player: Player = main.player
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	player.learn(Skills.new())
	player.dead = false
	player.bag.counts = {"hammer": 1, "stone": 4, "wood": 2, "meat": 1}
	var house: Dictionary = main.plan.houses[15]
	_place(player, Vector3(house.at.x, 0.1, house.at.y), 0.0)
	await _frames(5)
	player.hold("hammer")
	player.start_placing("campfire", true)
	check(player.placing.why.begins_with("Not in a house"), "no campfire in a house")
	_place(player, STREET, 0.0)
	player.look.y = -0.5
	await _frames(60)
	check(player.placing.why == "", "but on the street: " + player.placing.why)
	check(player.place == Needs.Place.OUTSIDE, "it is cold there")
	await _mouse(MOUSE_BUTTON_LEFT)
	await _frames(int(Config.BUILD_TIME.campfire * 60) + 20)
	check(get_node_count_in_group("campfires") == 1 and player.bag.count("stone") == 0 and player.bag.count("wood") == 1, "four stones and a piece of wood make a campfire")
	var fire: Campfire = get_first_node_in_group("campfires")
	check(fire.burns() and player.place == Needs.Place.BY_FIRE, "it burns at once, and warms you")
	player.needs.warmth = 40.0
	await _frames(60)
	check(player.needs.warmth > 40.7 and player.needs.warmth < 41.2, "less than a stove: %.1f" % player.needs.warmth)
	player.craft("roast")
	check(player.bag.count("roast") == 1, "it cooks")
	var before := fire.left
	fire.use(player)
	check(fire.left > before + Config.FIRE_TIME - 1 and player.bag.count("wood") == 0, "wood keeps it going")
	player.global_position = STREET + Vector3(0, 0, 6)
	await _frames(3)
	check(player.place == Needs.Place.OUTSIDE, "a few steps away it is cold again")

	# Seen by night, and not by day
	var horde: Horde = main.horde
	var night := DayClock.new()
	var watcher := horde.add(main.world.near_free(fire.global_position + Vector3(0, 0, -40)))
	await _frames(1)
	night.hour = 12.0
	horde._glow = 0.0
	horde._draw_to_light(night, 0.1)
	check(not watcher.hunts(), "nobody sees it by day")
	night.hour = 22.0
	horde._glow = 0.0
	horde._draw_to_light(night, 0.1)
	check(watcher.hunts(), "by night it is seen from 40 meters")
	watcher.free()

	# Fuel, and saving
	fire.left = 100.0
	player.storm = 1.0
	fire.burn(10.0)
	check(is_equal_approx(fire.left, 100.0 - 10.0 * Config.CAMPFIRE_STORM), "a blizzard eats the wood")
	player.storm = 0.0
	var copy := Campfire.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(fire.to_dict())))
	check(is_equal_approx(copy.left, fire.left), "it survives saving")
	copy.free()
	main.world.burn(1000.0)
	await _frames(3)
	check(not fire.burns() and not fire._flames.visible and not fire._light.visible, "and goes out in the end")
	player.global_position = fire.global_position + Vector3(0, 0.1, 1.2)
	await _frames(3)
	check(player.place == Needs.Place.OUTSIDE, "a dead fire doesn't warm")
	player.bag.counts = {"wood": 1}
	fire.use(player)
	check(fire.burns(), "it can be lit again")

	# An area that was left with a fire in it, 100 seconds ago
	fire.left = 300.0
	var kept := fire.to_dict()
	fire.free()
	var as_it_was: Dictionary = main.world.states.get(Vector2i.ZERO, {})
	main.world.states[Vector2i.ZERO] = {"time": main.clock.total() - 100.0, "things": [kept], "openings": {}, "stoves": {}, "spots": {}, "holes": {}}
	main.world._restore(Vector2i.ZERO)
	main.world.states[Vector2i.ZERO] = as_it_was
	fire = get_first_node_in_group("campfires")
	check(fire != null and absf(fire.left - 200.0) < 1.0, "it burns down while you are away")
	fire.free()
	player.bag.counts = {}


func _raise(player: Player, id: String, at: Vector3, turn := 0.0) -> Node3D:
	var place := Homestead.slot(id, at, turn)
	var thing := Placing.make(id)
	if thing is Wall:
		thing.complete()
	player.stand(thing, place.origin, place.basis.get_euler().y)
	return thing


## A hut of four by four meters on the street. The gate is in the north.
func _hut(player: Player) -> void:
	for x: float in [-1.0, 1.0]:
		_raise(player, "gate" if x > 0 else "wall", Vector3(x, 0, 20))
		_raise(player, "wall", Vector3(x, 0, 24))
		for z: float in [21.0, 23.0]:
			_raise(player, "wall", Vector3(x * 2, 0, z), PI / 2)
			_raise(player, "roof", Vector3(x, 0, z))


func _clear_built(main: Node3D) -> void:
	for thing in get_nodes_in_group("built"):
		if is_instance_valid(thing) and not thing.is_queued_for_deletion():
			main.world.homestead.tear_down(thing)
	await _frames(2)


## Walls, gates, roofs and beds of one's own
func _homestead(main: Node3D) -> void:
	var player: Player = main.player
	var home: Homestead = main.world.homestead
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	player.learn(Skills.new())
	player.dead = false
	player.bag.counts = {"hammer": 1, "planks": 9, "nails": 3}

	# With the mouse
	_place(player, STREET, 0.0)
	player.look.y = -0.3
	await _frames(60)
	player.hold("hammer")
	player.start_placing("roof", true)
	check(player.placing.why.begins_with("A roof needs"), "no roof in the air")
	player.hold("hammer")
	player.start_placing("wall", true)
	check(player.placing.why == "", "room for a wall: " + player.placing.why)
	await _press(KEY_R)
	await _frames(2)
	check(absf(cos(player.placing.global_rotation.y)) < 0.1, "R turns it by a quarter")
	await _press(KEY_R)
	await _mouse(MOUSE_BUTTON_LEFT)
	await _frames(int(Config.BUILD_TIME.wall * 60) + 10)
	check(home.walls.size() == 1 and player.bag.count("planks") == 6 and player.bag.count("nails") == 2, "a wall stands")
	check(player.placing != null and player.placing.id == "wall" and player.placing.why == "There is one already", "and one can go on with the next")
	player.hold("hammer")
	player.start_placing("roof", true)
	await _frames(2)
	check(player.placing.why == "", "now there is something for a roof: " + player.placing.why)
	player.stop_placing()
	var wall: Wall = home.walls.values()[0]
	check(not main.world.straight(wall.global_position + Vector3(0, 0, 2), wall.global_position + Vector3(0, 0, -2)), "it is in the way")

	# Around it when that is possible
	player.global_position = Vector3(0, 0.1, 60)
	var walker: Zombie = main.horde.add(wall.global_position + Vector3(0, 0, -3))
	await _frames(2)
	walker.hear(wall.global_position + Vector3(0, 0, 3), INF)
	await _frames(240)
	check(walker.global_position.z > wall.global_position.z + 1.5 and wall.left == Config.WALL_STRENGTH, "a zombie walks around a single wall")
	walker.free()

	# Mending, and taking it apart
	_place(player, wall.global_position + Vector3(0, 0.1, 1.0), 0.0)
	wall.left = 50
	player.bag.counts = {"hammer": 1, "planks": 1, "nails": 1}
	Input.action_press("board")
	await _frames(int(Config.BOARD_TIME * 60) + 10)
	Input.action_release("board")
	check(wall.left == 50 + Config.WALL_MENDS and player.bag.counts == {"hammer": 1}, "B mends a wall")
	await _frames(2)
	Input.action_press("take_down")
	await _frames(int(Config.TAKE_DOWN_TIME * 60) + 10)
	Input.action_release("take_down")
	check(home.walls.is_empty() and player.bag.count("planks") == 1, "X takes it apart, for some of the wood")
	check(main.world.straight(Vector3(0, 0, 24), Vector3(0, 0, 16)), "and the way is free again")

	# A whole hut
	_hut(player)
	var inside := Vector3(0.5, 0.1, 22.5)
	check(home.encloses(inside) and home.walled(inside) and not home.encloses(STREET + Vector3(0, 0, 6)), "a hut is closed in")
	_place(player, inside, 0.0)
	await _frames(3)
	check(player.place == Needs.Place.INSIDE and Mixer.sheltered, "and keeps the cold out like a house")
	var gate: Wall = get_nodes_in_group("built").filter(func(b: Node3D) -> bool: return b is Wall and b.kind == "gate")[0]
	check(not home.shines(inside), "nobody sees a light in it")
	gate.door.use(player)
	check(home.shines(inside), "unless the gate is open")
	gate.door.use(player)
	await _frames(40)
	check(main.horde.campfire_reach(1, true) < main.horde.campfire_reach(1) * 0.3, "so a fire in it is hidden")
	var bed: Bunk = Bunk.new()
	player.stand(bed, Vector3(-1.2, 0, 22), 0.0)
	player.hour = 22.0
	player.needs.food = 80.0
	player.needs.warmth = 80.0
	bed.use(player)
	check(player.sleeping, "one can sleep in it")
	player.wake("")

	# Zombies take the easiest way in
	_place(player, inside, 0.0)
	var guest: Zombie = main.horde.add(Vector3(1, 0, 14))
	await _frames(2)
	guest.hear(inside, INF)
	await _frames(300)
	check(gate.door.strength < Config.DOOR_STRENGTH and home.walls.values().all(func(w: Wall) -> bool: return w.left == Config.WALL_STRENGTH), "a zombie beats on the gate, not on the walls")
	player.health = 100.0
	guest.hear(inside, INF)
	await _frames(480)
	check(not gate.door_is_there() and home.encloses(guest.global_position), "and comes in when it breaks")
	guest.free()
	player.health = 100.0
	player.dead = false
	player.bag.counts = {"door": 1}
	gate.use(player)
	check(gate.door_is_there(), "a new door fits into the gate")
	for i in 3:
		player.bag.counts = {"hammer": 1, "planks": 1, "nails": 1}
		gate.add_board(player)
	check(gate.boards == 3, "and boards onto it")

	# Saved, and still there afterwards
	var state: Dictionary = main.world.states.get(Vector2i.ZERO, {})
	home.walls.values()[1].left = 77
	var things: Array = JSON.parse_string(JSON.stringify(main.world._things_in(Vector2i.ZERO).filter(func(t: Node3D) -> bool: return t.is_in_group("built")).map(func(t: Node3D) -> Dictionary: return t.to_dict())))
	await _clear_built(main)
	check(home.walls.is_empty() and home.roofs.is_empty() and main.world.is_free(Vector3(0.25, 0, 20.25)), "everything can be cleared away")
	main.world.states[Vector2i.ZERO] = {"time": main.clock.total(), "things": things, "openings": {}, "stoves": {}, "spots": {}, "holes": {}}
	main.world._restore(Vector2i.ZERO)
	main.world.states[Vector2i.ZERO] = state
	await _frames(3)
	check(home.walls.size() == 8 and home.roofs.size() == 4 and home.encloses(inside), "a hut survives saving")
	check(home.walls.values().any(func(w: Wall) -> bool: return w.left == 77) and home.walls.values().any(func(w: Wall) -> bool: return w.boards == 3 and w.door_is_there()), "with its damage and its boards")

	# Through a wall when the gate is stronger
	player.global_position = inside
	for one: Wall in home.walls.values():
		if one.kind == "wall":
			one.left = 2
	guest = main.horde.add(Vector3(-1, 0, 30))
	await _frames(2)
	guest.hear(inside, INF)
	await _frames(420)
	check(home.walls.size() == 7 and home.roofs.size() == 4, "a wall falls, and the others hold the roof: %d walls, %d roofs, zombie at %s, %s" % [home.walls.size(), home.roofs.size(), guest.global_position, home.walls.values().map(func(w: Wall) -> Array: return [w.position, w.left])])
	guest.free()
	for one: Wall in home.walls.values():
		home.tear_down(one)
	await _frames(2)
	check(home.roofs.is_empty(), "without walls the roof comes down")
	await _clear_built(main)
	player.health = 100.0
	player.dead = false
	player.bag.counts = {}


## Iron, slits, the alarm and lamps
func _defenses(main: Node3D) -> void:
	var player: Player = main.player
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	player.learn(Skills.new())
	player.most_health = 1e6
	player.health = 1e6
	player.dead = false
	_raise(player, "slit", Vector3(-1, 0, 20))
	var wall: Wall = main.world.homestead.walls.values()[0]
	check(wall.kind == "slit" and wall.has_slit() and wall.holds(), "a wall with a slit stands")
	_place(player, wall.global_position + Vector3(0, 0.1, 1.0), 0.0)
	var guest: Zombie = main.horde.add(wall.global_position + Vector3(0, 0, -0.8))
	guest.set_physics_process(false)
	await _frames(3)
	player.bag.counts = {"spear": 1, "crowbar": 1}
	player.hold("crowbar")
	check(player._in_front(3.0, 0.75).is_empty() and not guest._can_reach(), "a crowbar doesn't fit through")
	player.hold("spear")
	check(player._in_front(3.1, 0.4) == [guest] and player._in_front(3.1, 0.4, false).is_empty(), "a spear does, but a shove doesn't")
	var lives := guest.lives
	player.hit()
	await _frames(20)
	check(guest.lives < lives, "and it strikes")
	wall.kind = "wall"
	check(player._in_front(3.1, 0.4).is_empty(), "a wall without a slit has no gap")

	# Iron on a wall and on a window
	player.bag.counts = {"plate": 2}
	check(wall.why_no_board(player.bag) == "" and "iron" in wall.board_hint(player.bag), "an iron plate fits on a wall")
	wall.add_board(player)
	wall.bash()
	check(wall.plate == Config.PLATE_STRENGTH - 1 and wall.left == Config.WALL_STRENGTH and player.bag.count("plate") == 1, "and takes the blows")
	var copy := Wall.new("wall")
	copy.from_dict(JSON.parse_string(JSON.stringify(wall.to_dict())))
	check(copy.plate == wall.plate, "iron survives saving")
	copy.free()
	var window: Opening = main.town.openings[0].filter(func(o: Opening) -> bool: return o.is_window)[0]
	window.from_dict({"glass": 5, "boards": 1, "left": Config.BOARD_STRENGTH, "door": null})
	check(window.boards == 1 and window.plate == 0, "boards from an older save still fit")
	var price := window.weight()
	window.add_board(player)
	check(window.plate > 0 and window.weight() > price and window.has_slit() and not window.shines(), "a window takes iron as well")
	for i in Config.PLATE_STRENGTH:
		window.bash()
	check(window.plate == 0 and window.boards == 1 and window.board_left == Config.BOARD_STRENGTH, "the boards are next")
	window.pierce()
	check(window.glass == 0 and window.holds(), "a spear breaks the pane, and the boards still hold")
	window._set_plate(100)
	window.use(player)
	check(window.plate == 0 and player.bag.count("plate") == 1, "iron comes off again")
	window.from_dict({"glass": 5, "boards": 0, "left": 0, "door": null})

	# The alarm
	guest.free()
	await _clear_built(main)
	_place(player, Vector3(0, 0.1, 22), 0.0)
	var lure := Lure.new()
	player.stand(lure, Vector3(0, 0, 4), 0.0)
	guest = main.horde.add(Vector3(0, 0, 10))
	await _frames(2)
	lure.use(player)
	await _frames(60)
	check(guest.state == Zombie.State.IDLE, "one has time to get away from the alarm")
	guest.hear(player.global_position, INF)
	lure.waits = 0.1
	await _frames(20)
	check(lure.calls(guest.global_position) and guest.target.distance_to(lure.global_position) < 0.5, "then it calls louder than you")
	lure.strength = 2.0
	await _frames(420)
	check(not is_instance_valid(lure), "and they beat on it until it breaks")
	guest.free()

	# A lamp
	var lamp := Lamp.new()
	lamp.player = player
	player.stand(lamp, Vector3(0, 0, 18), 0.0)
	player.bag.counts = {"battery": 1}
	lamp.use(player)
	main.clock.hour = 22.0
	await _frames(3)
	check(lamp.shines() and player.bag.size() == 0, "a lamp shines by night on a car battery")
	var again: Lamp = Placing.make(JSON.parse_string(JSON.stringify(lamp.to_dict())).thing)
	again.from_dict(JSON.parse_string(JSON.stringify(lamp.to_dict())))
	check(absf(again.left - lamp.left) < 0.1, "and survives saving")
	again.free()
	main.clock.hour = 12.0
	await _frames(3)
	var battery := lamp.left
	await _frames(30)
	check(not lamp.shines() and lamp.left == battery, "and saves its battery by day")
	await _clear_built(main)
	player.bag.counts = {}
	player.hold("crowbar")
	player.learn(Skills.new())


## The mine, the station and the radio tower
func _big_places(main: Node3D) -> void:
	var player: Player = main.player
	var world: OpenWorld = main.world
	var tiles := {}
	for tile: Vector2i in world.big_places():
		tiles[world.big_places()[tile]] = tile
	check(tiles.size() == 3, "one of each: %s" % tiles)
	player.dead = false
	player.most_health = 1e6
	player.health = 1e6
	for what: String in tiles:
		for zombie in get_nodes_in_group("zombies"):
			zombie.free()
		var rare: Dictionary = world.plan_of(tiles[what]).landmark
		var here := Transform3D(Basis(Vector3.UP, rare.turn), Vector3(rare.at.x, 0.1, rare.at.y))
		player.process_mode = Node.PROCESS_MODE_DISABLED
		player.global_position = here.origin + (OpenWorld.middle_of(tiles[what]) - here.origin + Vector3(0.1, 0, 0)).normalized() * 55.0
		world.settle(player.global_position)
		await _frames(30)
		var grid: TownGrid = world.grids.get(tiles[what])
		var place: TownBuilder = world.places[tiles[what]]
		check(grid != null and place.done, "%s is there" % what)
		var sorts := get_nodes_in_group("zombies").filter(func(z: Zombie) -> bool: return z.global_position.distance_to(here.origin) < 17.0).map(func(z: Zombie) -> String: return z.sort)
		print("%s at %s, guarded by %s" % [what, tiles[what], sorts])
		for sort: String in Config.BIG_GUARDS[what]:
			check(sorts.count(sort) >= Config.BIG_GUARDS[what].count(sort), "%s is guarded by a %s" % [what, sort])
		var inside: Array = get_nodes_in_group("zombies").filter(func(z: Zombie) -> bool: return place.in_mine(z.global_position))
		for zombie in get_nodes_in_group("zombies"):
			zombie.free()
		var wants: Dictionary = {"mine": "miner", "station": "freight", "tower": "engineer"}
		var spot: SearchSpot = place.spots.filter(func(s: SearchSpot) -> bool: return s.kind == wants[what])[0]
		check(spot.holds.has({"mine": "pick", "station": "coat", "tower": "radio"}[what]), "%s has its reward: %s" % [what, spot.holds])
		var goal := spot.global_position
		goal.y = 0.1
		var way := grid.path(here * Vector3(0, 0, 14), goal)
		check(not way.is_empty() and way[-1].distance_to(Vector3(goal.x, 0, goal.z)) < 2.2, "one can walk to it in %s: %s" % [what, way.size()])
		match what:
			"mine":
				check(inside.size() >= Config.MINERS, "some wait inside the mine: %d" % inside.size())
				player.global_position = here * Vector3(0, 0, -3)
				main._feel_place()
				check(player.place == Needs.Place.INSIDE and player.under_roof(player.global_position), "a mine keeps the wind out")
				check(place._breakables.values().filter(func(b: Breakable) -> bool: return b.kind == "vein").size() == 8, "with iron in the walls")
			"station":
				check(not spot.can_use(player), "the freight car is locked")
				var door: Secret = place.secrets[0]
				player.global_position = here * Vector3(11.7, 0, -0.6)
				door.use(player)
				check(spot.can_use(player) and not door.can_use(player), "until one breaks it open")
				var came := get_nodes_in_group("zombies")
				check(came.size() == Config.FREIGHT_HOLDS and came.all(func(z: Zombie) -> bool: return z.state == Zombie.State.DOWN), "those inside stumble out first")
				await _frames(60 * 7)
				check(came.all(func(z: Zombie) -> bool: return z.state != Zombie.State.DOWN and z.state != Zombie.State.IDLE), "and then come after you: %s" % [came.map(func(z: Zombie) -> int: return z.state)])
				var kept: Dictionary = JSON.parse_string(JSON.stringify(place.to_dict()))
				check(kept.secrets == [true], "that is saved")
				door.used = false
				spot.locked = true
				place._locked[door] = spot
				place.from_dict(kept, 0.0)
				check(door.used and not spot.locked, "and stays open")
				kept.erase("secrets")
				place.from_dict(kept, 0.0) # from before there were any
			"tower":
				var panel: Secret = place.secrets[0]
				player.bag.counts = {}
				panel.use(player)
				check(not panel.used, "a transmitter needs a battery")
				player.bag.counts = {"battery": 1}
				var known := world.rumors.size()
				var far: Zombie = main.horde.add(player.global_position + Vector3(2, 0, 2))
				far._change = 1000.0
				await _frames(20)
				check(not far.hunts(), "it is calm before")
				panel.use(player)
				check(panel.used and player.bag.count("battery") == 0 and world.rumors.size() > known + 5, "it shows many places: %d" % (world.rumors.size() - known))
				await _frames(10)
				check(far.hunts(), "and is heard from far away")
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	player.process_mode = Node.PROCESS_MODE_INHERIT

	# What one brings home
	var cold := player.needs.warming(Needs.Place.OUTSIDE, true)
	player.bag.counts = {"coat": 1}
	player.consume("coat")
	check(player.gear.has("coat") and absf(player.needs.warming(Needs.Place.OUTSIDE, true) / cold - Config.COAT) < 0.01, "the coat keeps the cold away")
	player.gear.erase("coat")
	player.grow(player.skills)
	check(Config.GATHER.vein.tools.pick > Config.GATHER.vein.tools.crowbar * 2, "a pickaxe breaks iron out fast")
	_place(player, STREET, 0.0)
	world.settle(STREET)
	await _frames(5)
	player.bag.counts = {}


## The bow, and a blow from behind
func _quiet_ways(main: Node3D) -> void:
	var player: Player = main.player
	for thing in get_nodes_in_group("zombies") + get_nodes_in_group("piles"):
		thing.free()
	player.learn(Skills.new())
	player.dead = false
	player.health = 100.0
	player.bag.counts = {"bow": 1, "arrow": 3}
	player.hold("bow")
	_place(player, Vector3(0, 0.1, 22), 0.0)
	player.look.y = 0.0
	await _frames(40)
	var far: Zombie = main.horde.add(Vector3(0, 0, 8))
	var other: Zombie = main.horde.add(Vector3(9, 0, 8))
	for zombie: Zombie in [far, other]:
		zombie._change = 100.0
	await _frames(3)
	var way := far.global_position - player.global_position
	player.look.x = atan2(-way.x, -way.z)
	await _frames(5)
	for i in 20: # until the middle of the screen is on it
		var seen := player._aimed_at() - far.global_position
		player.look.x += signf(Basis(Vector3.UP, player.look.x).x.dot(seen)) * 0.004 * minf(absf(seen.x) * 4.0, 1.0)
		await _frames(1)
	player.look.y = -0.03
	await _frames(3)
	player.hit()
	check(player.bag.count("arrow") == 3, "the bow must be drawn first")
	await _frames(70)
	check(player.bag.count("arrow") == 2 and far.state == Zombie.State.DEAD, "an arrow puts down one that knows nothing: %s, aimed at %s" % [far.lives, player._aimed_at()])
	check(other.state == Zombie.State.IDLE, "and the next one hears nothing")
	var arrows := 0
	for i in 40:
		var arrow := Arrow.new(player, Vector3.DOWN, 1.0)
		player.get_parent().add_child(arrow)
		arrow._lie(Vector3(3, 1, 18), false)
		arrows += 1
	var piles := get_nodes_in_group("piles").filter(func(pile: Pile) -> bool: return pile.holds.get("arrow", 0) >= arrows)
	check(piles.size() == 1 and absf(piles[0].global_position.y) < 0.2, "arrows lie together on the ground")
	player.bag.counts = {"bow": 1}
	await _frames(40)
	player.hit()
	check(player._lands <= 0, "without arrows there is no shot")
	other.free()

	# From behind
	player.hold("crowbar")
	var victim: Zombie = main.horde.add(player.global_position + Vector3(0, 0, -1.7))
	victim.set_physics_process(false)
	_place(player, player.global_position, 0.0)
	Input.action_press("sneak")
	await _frames(3)
	victim._turn = 0.0
	check(player.silent_target() == victim, "sneaking up from behind")
	victim._turn = PI
	check(player.silent_target() == null, "but not from the front")
	victim._turn = 0.0
	victim.state = Zombie.State.LOOK
	check(player.silent_target() == null, "nor when it is looking for someone")
	victim.state = Zombie.State.IDLE
	other = main.horde.add(player.global_position + Vector3(6, 0, 0))
	other._change = 100.0
	player._wait = 0.0
	player.hit()
	await _frames(20)
	check(victim.state == Zombie.State.DEAD and other.state == Zombie.State.IDLE, "it falls, and nobody hears it")
	Input.action_release("sneak")
	await _frames(2)
	check(player.silent_target() == null, "standing up, there are no silent attacks")
	other.free()
	for pile in get_nodes_in_group("piles"):
		pile.free()
	player.bag.counts = {}
	player.killed = 0


## Zombies in the snow, and those that climb over walls
func _lurkers(main: Node3D) -> void:
	var player: Player = main.player
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	check(not Config.lurks_on(1, 0.0) and Config.lurks_on(3, 0.05) and not Config.lurks_on(30, 0.3), "lurkers come on day 3, and are never too many")
	_place(player, STREET, 0.0)
	var lurker: Zombie = main.horde.add(STREET + Vector3(0, 0, -6), -1, "lurker")
	await _frames(30)
	lurker.hear(STREET, INF)
	check(lurker.state == Zombie.State.LURK and lurker._mound != null and not lurker.hunts(), "it lies still, whatever it hears")
	var copy: Zombie = main.horde.add(Vector3(0, 0, 70), -1, "lurker")
	copy.from_dict(JSON.parse_string(JSON.stringify(lurker.to_dict())))
	check(copy.state == Zombie.State.LURK, "also after saving")
	copy.free()
	Input.action_press("sneak")
	_place(player, STREET + Vector3(0, 0, -4), 0.0)
	await _frames(20)
	check(lurker.state == Zombie.State.LURK, "one can sneak by at two meters")
	Input.action_release("sneak")
	await _frames(5)
	check(lurker.state == Zombie.State.DOWN and lurker._mound == null, "but not walk")
	player.health = 100.0
	player._since_hurt = 100.0
	var warned := 0
	while player.health == 100.0 and warned < 300:
		await _frames(1)
		warned += 1
	check(warned > 75 and warned < 300, "it takes %.1f s from rising to the first strike" % (warned / 60.0))
	check(not JSON.parse_string(JSON.stringify(lurker.to_dict())).lurks, "it doesn't lie down again")
	lurker.free()
	_place(player, STREET, 0.0)
	var early: Zombie = main.horde.add(STREET + Vector3(0, 0, -6), -1, "lurker")
	await _frames(2)
	early.hurt(STREET, 1.0)
	check(early.lives == 1 and early.state == Zombie.State.STAGGER, "a spear reaches it in its sleep")
	early.free()

	# Over a wall, but not over a roof
	player.health = 100000.0
	_hut(player)
	for roof in main.world.homestead.roofs.values():
		main.world.homestead.tear_down(roof)
	_place(player, Vector3(-1.2, 0.1, 23), 0.0)
	var climber: Zombie = main.horde.add(Vector3(1, 0, 14), -1, "climber")
	await _frames(2)
	climber.hear(player.global_position, INF)
	await _frames(420)
	check(main.world.homestead.walled(climber.global_position) and main.world.homestead.walls.values().all(func(w: Wall) -> bool: return w.left == Config.WALL_STRENGTH and (w.kind == "wall" or w.door.strength == Config.DOOR_STRENGTH)), "a climber comes over the wall")
	climber.free()
	await _clear_built(main)
	_hut(player)
	climber = main.horde.add(Vector3(1, 0, 14), -1, "climber")
	await _frames(2)
	climber.hear(player.global_position, INF)
	await _frames(360)
	check(not main.world.homestead.walled(climber.global_position), "a roof keeps it out")
	climber.free()
	await _clear_built(main)
	player.health = 100.0


## The rules of pockets and backpacks, without a player
func _rucksack() -> void:
	check(Rucksack.places({}) < Rucksack.places({"rucksack": true}) and Rucksack.places({"rucksack": true}) < Rucksack.places({"pack": true}), "each backpack holds more than the last")
	check(Rucksack.worn({"armor": true}) == "" and Rucksack.worn({"pack": true, "coat": true}) == "pack", "armor is no backpack")
	var most := 0
	for i in 300:
		var search := Rucksack.new()
		var many := 1
		while not search.finds("car", {}) and many < 50:
			many += 1
		most = maxi(most, many)
	check(most == Config.RUCKSACK_SURE, "nobody needs more than %d searches: %d" % [Config.RUCKSACK_SURE, most])
	var bag := Bag.new()
	bag.most = 3
	bag.counts = {"beans": 2, "wood": 3, "axe": 2}
	check(Rucksack.spill(bag, "axe") == {"wood": 3, "axe": 1} and bag.counts == {"beans": 2, "axe": 1}, "food and the weapon in the hand stay")
	check(Rucksack.spill(bag, "axe").is_empty(), "nothing falls out when all fits")


## Nobody starts with a backpack
func _pockets(player: Player) -> void:
	player.gear = {}
	player.bag.counts = {}
	player.grow_bag()
	player.dress()
	var few := player.bag.most
	check(few < Config.BAG_SIZE and player.pack() == "" and not player.figure._pack.visible, "only pockets at first")
	var searches := 0
	while not player.rucksack.finds("wardrobe", player.gear) and searches < 50:
		searches += 1
	check(searches < Config.RUCKSACK_SURE, "a rucksack is found soon, after %d in vain" % searches)
	check(not player.rucksack.finds("kitchen", player.gear), "but not in a kitchen")
	player.rucksack.vain = 0
	player.bag.counts = {"wood": few}
	var spot := SearchSpot.new("kitchen", 1)
	player.get_parent().add_child(spot)
	spot.holds.assign(["rucksack", "beans"])
	spot.use(player)
	check(player.pack() == "rucksack" and player.bag.count("beans") == 1 and spot.holds.is_empty() and player.figure._pack.visible, "it goes onto the back, also with full pockets")
	check(player.bag.most == few + Config.BAG_SIZE - Config.POCKETS, "and has more room")
	check(not player.rucksack.finds("wardrobe", player.gear), "nobody finds a second one")
	spot.queue_free()
	player.bag.counts = {"pack": 1, "wood": 5}
	player.consume("pack")
	check(player.gear.keys() == ["pack"] and player.bag.counts == {"wood": 5, "rucksack": 1}, "a bigger one takes its place")
	player.bag.counts = {"wood": 18, "beans": 2}
	player.take_off("pack")
	await _frames(2)
	var piles := get_nodes_in_group("piles")
	check(player.pack() == "" and player.bag.size() == few and player.bag.count("beans") == 2, "what the pockets hold stays")
	check(piles.size() == 1 and piles[0].holds.get("pack", 0) == 1 and piles[0].holds.wood + player.bag.count("wood") == 18, "the rest lies beside the backpack")
	piles[0].use(player)
	await _frames(2)
	check(player.pack() == "pack" and player.bag.counts == {"wood": 18, "beans": 2} and get_node_count_in_group("piles") == 0, "and is taken up again with it")
	player.bag.counts = {"rucksack": 1, "wood": player.bag.most - 1}
	var had: int = player.bag.counts.wood
	player.consume("rucksack")
	await _frames(2)
	piles = get_nodes_in_group("piles")
	check(player.pack() == "rucksack" and player.bag.size() <= player.bag.most, "a smaller one holds no more than it can")
	check(piles.size() == 1 and piles[0].holds.get("pack", 0) == 1 and piles[0].holds.get("wood", 0) + player.bag.count("wood") == had, "the rest lies on the ground, and nothing is lost")
	for pile in piles:
		pile.free()
	player.bag.counts = {"spear": 10}
	player.hold("spear")
	player.take_off("rucksack")
	await _frames(2)
	check(player.bag.size() == few and player.weapon == "spear", "also when all are the weapon in the hand")
	for pile in get_nodes_in_group("piles"):
		pile.free()
	player.hold("crowbar")
	var old := player.to_dict()
	old.erase("without_pack")
	old.gear = []
	Rucksack.at_start = false
	var copy := Player.new()
	root.add_child(copy)
	Rucksack.at_start = true
	check(copy.pack() == "" and copy.bag.most == few and not copy.figure._pack.visible, "a new survivor has nothing on the back")
	copy.from_dict(JSON.parse_string(JSON.stringify(old)))
	check(copy.pack() == "rucksack" and copy.figure._pack.visible, "older saves keep their backpack")
	old.without_pack = 3
	copy.from_dict(JSON.parse_string(JSON.stringify(old)))
	check(copy.pack() == "" and copy.rucksack.vain == 3, "newer ones know that there is none")
	copy.free()
	player.camera.make_current()
	player.bag.counts = {}


## What lies in the rare places
func _gear(main: Node3D) -> void:
	var player: Player = main.player
	for i in 20:
		var dice := RandomNumberGenerator.new()
		dice.seed = i
		check("pack" in Items.find("crash", dice) and "armor" in Items.find("armory", dice) and "medkit" in Items.find("infirmary", dice), "the best things are always there")
	player.bag.counts = {"pack": 2, "armor": 1}
	var room := player.bag.most
	player.consume("pack")
	player.consume("pack")
	player.consume("armor")
	check(player.bag.most == room + Config.PACK_ROOM and player.bag.count("pack") == 1, "a bigger backpack, once")
	player.health = 100.0
	player._since_hurt = 100.0
	player.hurt(20.0, player.global_position + Vector3.RIGHT)
	check(is_equal_approx(player.health, 100.0 - 20.0 * Config.ARMOR), "armor takes a part of a strike")
	var copy := Player.new()
	root.add_child(copy)
	copy.from_dict(JSON.parse_string(JSON.stringify(player.to_dict())))
	check(copy.gear.has("armor") and copy.bag.most == room + Config.PACK_ROOM, "both survive saving")
	copy.free()
	player.camera.make_current()
	player.gear = {"rucksack": true}
	player.grow_bag()
	player.bag.counts = {}
	player.health = 100.0
	var before: int = main.world.rumors.size()
	check(main.world.tell_rumor(player).begins_with("You find a note"), "a note is found")
	var tile: Vector2i = main.world.rumors.keys()[-1]
	check(main.world.rumors.size() == before + 1 and main.world.landmark_of(tile) != "", "a note tells of a rare place")


func _farming(main: Node3D) -> void:
	var player: Player = main.player
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	_place(player, STREET, 0.0)
	player.look.y = -0.5
	await _frames(40)
	player.bag.counts = {"hammer": 1, "planks": 4, "nails": 2, "cloth": 2, "potato": 4}
	player.hold("hammer")
	player.start_placing("planter", true)
	check(player.placing.why == "", "room for a potato bed: " + player.placing.why)
	await _mouse(MOUSE_BUTTON_LEFT)
	await _frames(int(Config.BUILD_TIME.planter * 60) + 20)
	var bed: Planter = get_nodes_in_group("built").filter(func(b: Node3D) -> bool: return b is Planter)[0]
	_place(player, bed.global_position + Vector3(0, 0.1, 1.2), 0.0)
	await _frames(3)
	check(bed.can_use(player) and player.thing_in_reach() == bed, "potatoes can be planted")
	bed.use(player)
	check(bed.plants == 3 and player.bag.count("potato") == 1 and not bed.can_use(player), "three fit in, and then one waits")
	var clock: DayClock = main.clock
	var before := clock.to_dict()
	clock.advance(Config.PLANTS_TAKE * Weather.day_long() * 0.5)
	await _frames(3)
	check(absf(bed.growth() - 0.5) < 0.01 and not bed.can_use(player), "half grown after half the time")
	var guest: Zombie = main.horde.add(bed.global_position)
	await _frames(5)
	check(bed.plants == 2, "a zombie tramples one")
	guest.free()
	var copy := Planter.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(bed.to_dict())))
	check(copy.plants == 2 and is_equal_approx(copy.planted_at, bed.planted_at), "a bed survives saving")
	copy.free()
	clock.advance(Config.PLANTS_TAKE * Weather.day_long() * 0.51)
	await _frames(3)
	bed.use(player)
	check(player.bag.count("potato") == 1 + 2 * Config.PLANTS_GIVE and bed.plants == 0, "and then they are dug up")
	player.place = Needs.Place.BY_FIRE
	player.craft("baked")
	check(player.bag.count("baked") == 1, "a fire bakes them")
	clock.from_dict(before)
	var each: float = Config.PLANTS_MOST * (Config.PLANTS_GIVE - 1) * Items.ALL.baked.food / Config.PLANTS_TAKE
	print("one potato bed gives %.0f food a day, and a day costs %.0f" % [each, Config.DAY_MINUTES / Config.FOOD_LASTS * 100])
	check(each < 40, "one bed isn't enough to live on")
	await _clear_built(main)
	player.bag.counts = {}


func _wear(main: Node3D) -> void:
	var player: Player = main.player
	player.bag.counts = {"axe": 2, "stone": 1}
	player.wear.clear()
	player.hold("axe")
	_place(player, STREET, 0.0)
	await _frames(3)
	player._land_blow()
	check(player.wear.is_empty(), "blows into the air cost nothing")
	var target: Zombie = main.horde.add(STREET + Vector3(0, 0, -1.2))
	target.set_physics_process(false)
	target.lives = 10000.0
	await _frames(2)
	for i in 40:
		player._land_blow()
	check(player.wear.axe == 40 and absf(player.condition("axe") - (1.0 - 40.0 / Config.LASTS.axe)) < 0.001, "an axe wears out")
	player.mend("axe")
	check(player.condition("axe") == 1.0 and player.bag.count("stone") == 0, "a stone sharpens it")
	for i: int in Config.LASTS.axe:
		player._land_blow()
	check(player.bag.count("axe") == 1 and player.weapon == "axe" and player.condition("axe") == 1.0, "then it breaks, and the next one is new")
	for i: int in Config.LASTS.axe:
		player._land_blow()
	check(player.bag.count("axe") == 0 and player.weapon == "crowbar", "after the last one there is still the crowbar")
	for i in 200:
		player._land_blow()
	check(player.weapon == "crowbar" and player.wear.is_empty(), "which never breaks")
	target.free()
	player.bag.counts = {}


func _old_self(main: Node3D) -> void:
	var player: Player = main.player
	_place(player, STREET, 0.0)
	check(OldSelf.place(main.horde) == "", "nobody waits before the first death")
	player.gear = {"armor": true}
	player.bag.counts = {"rounds": 30, "planks": 5, "axe": 1}
	var clock := DayClock.new()
	clock.day = 10
	OldSelf.remember(player, clock)
	player.gear.clear()
	player.bag.counts = {}
	check(OldSelf.place(main.horde).begins_with("Whoever you were"), "after it, one is told where")
	var old: Zombie = get_nodes_in_group("zombies").filter(func(z: Zombie) -> bool: return z.sort == "old")[0]
	check(old.holds == {"armor": 1, "rounds": 6, "axe": 1} and old.lives > 8 and old.global_position.distance_to(player.global_position) > 45, "they have the best of what you had: %s" % old.holds)
	var copy: Zombie = main.horde.add(Vector3(0, 0, 70), -1, "old")
	copy.from_dict(JSON.parse_string(JSON.stringify(old.to_dict())))
	check(copy.holds == old.holds and copy.lives == old.lives, "also after saving")
	copy.free()
	old.hurt(STREET, 100.0)
	await _frames(3)
	var pile: Pile = get_first_node_in_group("piles")
	check(pile != null and pile.holds == {"armor": 1, "rounds": 6, "axe": 1}, "and leave it behind")
	pile.free()
	old.free()
	DirAccess.remove_absolute(OldSelf.path)


## Shops and upper floors
func _places(main: Node3D) -> void:
	var player: Player = main.player
	var uses := []
	var pistols := 0
	for i: int in main.plan.houses.size():
		var house: Dictionary = main.plan.houses[i]
		if not house.has("use"):
			continue
		uses.append(house.use)
		var spots := get_nodes_in_group("spots").filter(func(s: SearchSpot) -> bool: return s.room == TownPlan.room_of(house))
		check(spots.size() >= 4, "%s has something to search: %d" % [house.use, spots.size()])
		var free := 0
		for spot: SearchSpot in spots:
			pistols += spot.holds.count("pistol")
			# Whoever stands at it can reach it
			for angle in 16:
				var at := Vector3(spot.global_position.x, 0, spot.global_position.z) + Vector3(sin(angle * TAU / 16), 0, cos(angle * TAU / 16)) * 1.2
				if TownPlan.room_of(house).grow(-0.4).has_point(Vector2(at.x, at.z)) and main.world.is_free(at):
					free += 1
					break
		check(free == spots.size(), "all of it can be reached in the %s" % house.use)
		check(get_nodes_in_group("beds").all(func(b: Bed) -> bool: return b.room != TownPlan.room_of(house)), "nobody sleeps in a %s" % house.use)
	uses.sort()
	check(uses == ["market", "pharmacy", "police"] and pistols == 1, "every town has its places, and one pistol: %s" % [uses])
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	check(main.horde._add_guests(Vector2i.ZERO) >= 10, "someone waits in them")
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()

	var number := -1
	for i: int in main.plan.houses.size():
		if main.plan.houses[i].storeys == 2 and number < 0:
			number = i
	# Every staircase, up and down with the keys
	var tried := 0
	var reached := 0
	for i: int in main.plan.houses.size():
		var each: Stairs = main.town.stairs[i]
		check((each != null) == (main.plan.houses[i].storeys == 2), "a high house has stairs")
		if each == null:
			continue
		tried += 1
		check(main.world.near_free(each.foot).distance_to(each.foot) < 0.5, "nothing stands in front of them")
		_place(player, each.foot, _turn_to(each.foot, each.head))
		Input.action_press("forward")
		for k in 60 * 5:
			await _frames(1)
			if each.on_landing(player.global_position) and player.global_position.y > 3.0:
				break
		var top := player.global_position.y
		player.look.x = _turn_to(each.head, each.foot)
		await _frames(150)
		Input.action_release("forward")
		if top > 3.0 and player.global_position.y < 0.3:
			reached += 1
	check(tried > 3 and reached == tried, "you can walk up and down all of them: %d of %d" % [reached, tried])
	var stairs: Stairs = main.town.stairs[number]
	_place(player, stairs.gate + Vector3.UP * 0.05, 0.0)
	await _frames(20)
	check(player.global_position.y > 3.0 and player.is_on_floor(), "there is a floor up there")
	check(player.place != Needs.Place.OUTSIDE, "it is indoors up there")
	var home := TownPlan.room_of(main.plan.houses[number])
	var above: Vector3 = get_nodes_in_group("beds").filter(func(b: Bed) -> bool: return b.room == home)[0].global_position
	check(above.y > 3.0, "the bed is upstairs")

	# Zombies walk them as well, one or many, wherever the survivor is up there
	var step := TownPlan.doorstep(main.plan.houses[number])
	var middle := Vector3(home.get_center().x, Stairs.HIGH + 0.05, home.get_center().y)
	for goal: Vector3 in [stairs.gate, middle]:
		player.global_position = goal
		player.dead = false
		var zombie: Zombie = main.horde.add(Vector3(step.x, 0, step.y))
		await _frames(2)
		var frames := 0
		var leapt := 0.0
		player._since_hurt = 5.0
		while player._since_hurt >= 1.0 and frames < 60 * 40:
			if frames % 60 == 0:
				zombie.hear(player.global_position, INF)
				player.health = 100.0
			var was := zombie.global_position
			await _frames(1)
			leapt = maxf(leapt, was.distance_to(zombie.global_position))
			frames += 1
		print("upstairs a zombie from the doorstep needs %.0f s" % (frames / 60.0))
		check(player._since_hurt < 1.0 and zombie.global_position.y > 2.0, "zombies come up as well")
		check(leapt < 0.3, "step by step: %.2f m" % leapt)
		player.global_position = Vector3(middle.x, 0.1, middle.z)
		player.health = 100.0
		await _frames(5)
		zombie.hear(player.global_position, INF)
		frames = 0
		while zombie.global_position.y > 0.5 and frames < 60 * 15:
			await _frames(1)
			player.health = 100.0
			frames += 1
		check(zombie.global_position.y < 0.5 and not player.dead, "and down again")
		zombie.free()
	player.global_position = middle
	var crowd := []
	for i in 6:
		crowd.append(main.horde.add(Vector3(step.x, 0, step.y) + Vector3(i % 3 - 1, 0, i / 3) * 0.8))
	await _frames(2)
	for i in 60 * 25:
		if i % 60 == 0:
			for zombie: Zombie in crowd:
				zombie.hear(player.global_position, INF)
		player.health = 100.0
		player.global_position = middle
		await _frames(1)
	var up := crowd.filter(func(z: Zombie) -> bool: return z.global_position.y > 2.5).size()
	check(up >= 4, "a crowd gets up too: %d of 6" % up)
	for zombie: Zombie in crowd:
		zombie.free()
	player.health = 100.0
	player.dead = false


func _turn_to(from: Vector3, to: Vector3) -> float:
	return atan2(from.x - to.x, from.z - to.z)


## Blizzards, footprints and wandering groups
func _outdoors(main: Node3D) -> void:
	var player: Player = main.player
	var horde: Horde = main.horde
	Weather.calm = false
	var weather := Weather.new()
	var news := []
	var most := 0.0
	var stormy := 0
	for i in 60 * 20 * 30: # thirty days
		var said := weather.update(i)
		if said != "":
			news.append(said)
		var strength := weather.strength(i)
		if strength > 0 and news.is_empty():
			check(false, "no blizzard without a warning")
		most = maxf(most, strength)
		stormy += 1 if strength > 0.5 else 0
	print("thirty days: %d blizzards, %.0f%% of the time" % [news.size() / 2, stormy / 360.0])
	check(most == 1.0 and news.size() >= 20 and news[0].begins_with("The wind"), "blizzards come, and say so first")
	Weather.calm = true

	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	main.world.state(Vector2i.ZERO).grown = 99
	Weather.calm = false
	main.weather.begins = main.clock.total() - 100.0
	main.weather.lasts = 100000.0
	horde.next_group = 1e9
	_place(player, STREET, 0.0)
	player.health = 100000.0
	await _frames(3)
	check(player.storm == 1.0, "a blizzard arrives")
	var far := horde.add(STREET + Vector3(0, 0, -6))
	await _frames(2)
	Noises.make(self, STREET, 10.0)
	check(not far.hunts(), "it muffles noise")
	Noises.make(self, STREET, 14.0)
	check(far.hunts(), "but not all of it")
	far.free()
	check(player.needs.warming(Needs.Place.OUTSIDE, false) < -1.7 * 100.0 / (Config.WARM_OUTSIDE * 60.0), "and is much colder")
	Weather.calm = true
	await _frames(3)
	check(player.storm == 0.0 and Noises.muffle == 1.0, "and then it is over")

	# Footprints, beside the road
	var tracks: Tracks = main.tracks
	tracks.prints.clear()
	var from := Vector3(5.2, 0.1, 30)
	var road := main.plan.roads.filter(func(r: Rect2) -> bool: return r.has_point(Vector2(from.x, from.z))) as Array
	check(road.is_empty(), "the test walks beside the road")
	for i in 60:
		player.global_position = from + Vector3(0, 0, -i * 0.2)
		tracks._last = tracks._last if i > 0 else player.global_position
		await _frames(1)
	check(tracks.prints.size() >= 10, "steps in the snow leave prints: %d" % tracks.prints.size())
	var before := tracks.prints.size()
	for i in 30:
		player.global_position = Vector3(0, 0.1, 10 - i * 0.2)
		await _frames(1)
	check(tracks.prints.size() == before, "but not on the road")
	_place(player, Vector3(0, 0.1, -40), 0.0)
	var hound := horde.add(from + Vector3(0.6, 0, -1))
	await _frames(60 * 9)
	check(hound.global_position.z < from.z - 7.0, "a zombie follows them: %.1f of 12 m" % (from.z - hound.global_position.z))
	check(not hound.hunts() or hound.slow, "slower than you walk")
	hound.free()
	var copy := Tracks.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(tracks.to_dict())))
	check(copy.prints.size() == tracks.prints.size(), "prints survive saving")
	copy.free()
	tracks.update(20.0, 1.0)
	check(tracks.prints.is_empty(), "a blizzard covers them")

	# A group
	_place(player, STREET, 0.0)
	player.health = 100.0
	await _frames(3)
	var sent := horde.send_group()
	check(sent == Config.GROUP_SIZE + main.clock.day, "a group comes: %d" % sent)
	var nearest := INF
	var health: float = player.health
	for zombie: Zombie in get_nodes_in_group("zombies"):
		check(zombie.global_position.distance_to(STREET) > 65.0, "from far away")
	for i in 60 * 75:
		await _frames(1)
		for zombie: Zombie in get_nodes_in_group("zombies"):
			nearest = minf(nearest, zombie.global_position.distance_to(player.global_position))
	var stayed := get_nodes_in_group("zombies").filter(func(z: Zombie) -> bool: return z.global_position.distance_to(STREET) < 30.0).size()
	print("a group of %d came as close as %.0f m, %d stayed, health lost %.0f" % [sent, nearest, stayed, health - player.health])
	check(nearest < 32.0, "it passes close by")
	check(stayed <= 2 and player.health == 100.0, "and goes on, if you keep still")
	player.health = 100.0
	player.dead = false
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	check(Horde.side_of(Vector3(0, 0, -1)) == "north" and Horde.side_of(Vector3(1, 0, 0)) == "east", "the compass is right")


func _sleeping(main: Node3D) -> void:
	var player: Player = main.player
	var house: Dictionary = main.plan.houses[20]
	var bed: Bed = get_nodes_in_group("beds").filter(func(b: Bed) -> bool: return b.room == TownPlan.room_of(house))[0]
	_place(player, Vector3(house.at.x, 0.1, house.at.y), 0.0)
	player.learn(Skills.new())
	player.health = 50.0
	player.needs.food = 80.0
	player.needs.warmth = 90.0
	main.world.state(Vector2i.ZERO).grown = 99
	main.clock.day = 3
	main.clock.hour = 12.0
	await _frames(3)
	bed.use(player)
	check(not player.sleeping, "nobody sleeps at noon")
	main.clock.hour = 21.0
	var stove: Stove = main.town.stoves[20]
	stove.left = Config.FIRE_MOST
	await _frames(3)
	bed.use(player)
	check(player.sleeping, "but at night")
	var frames := 0
	while player.sleeping and frames < 3000:
		await _frames(1)
		frames += 1
	print("a night of sleep takes %.0f s: food %.0f, warmth %.0f, health %.0f, %s" % [frames / 60.0, player.needs.food, player.needs.warmth, player.health, main.clock.text()])
	check(main.clock.day == 4 and main.clock.hour >= 7.0 and main.clock.hour < 7.2, "until morning")
	check(player.needs.food < 72 and player.needs.food > 45 and player.health > 90 and stove.left < Config.FIRE_MOST - 400, "with hunger, healing and a fire that burns down")
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	main.clock.hour = 22.0
	await _frames(3)
	bed.use(player)
	var zombie: Zombie = main.horde.add(player.global_position + Vector3(0, 0, 45))
	await _frames(3)
	zombie.hear(player.global_position, INF)
	await _frames(20)
	check(player.sleeping, "someone far away doesn't wake you")
	await _frames(60 * 7)
	check(not player.sleeping and zombie.global_position.distance_to(player.global_position) > 8.0, "but you wake up before they are here")
	zombie.free()
	stove.left = 0.0
	main.clock.day = 1
	main.clock.hour = 9.0
	player.learn(Skills.new())


## Each skill, as it works in the game
func _skills(main: Node3D) -> void:
	var player: Player = main.player
	var plain := await _measure(main, Skills.new())
	var better := {
		"fighter": func(a: Dictionary) -> bool: return a.breath < plain.breath * 0.6 and plain.blows == 3 and a.blows == 2 and a.strikes == plain.strikes + 3,
		"runner": func(a: Dictionary) -> bool: return a.runs > plain.runs * 1.7 and a.back > plain.back * 1.8 and a.speed > plain.speed * 1.12,
		"quiet": func(a: Dictionary) -> bool: return a.walk < plain.walk * 0.6 and a.run < plain.run * 0.6 and a.hands < plain.hands * 0.5,
		"survivor": func(a: Dictionary) -> bool: return a.hunger < plain.hunger * 0.65 and a.cold < plain.cold * 0.65 and a.heal > plain.heal * 2.3 and a.bandage > plain.bandage * 1.4,
		"builder": func(a: Dictionary) -> bool: return a.board < plain.board * 0.5 and a.planks == 6 and plain.planks == 3 and a.room == plain.room + 9,
	}
	for id: String in Skills.NAMES:
		check(better[id].call(await _measure(main, Skills.new({id: 10}))), "%s does what it says" % id)
	var half := await _measure(main, Skills.new({"fighter": 6, "builder": 4}))
	check(half.blows == 2 and half.planks == 4 and half.room == plain.room + 3, "and so do the levels in between")
	player.learn(Skills.new())
	player.killed = 0
	player.bag.counts = {}
	player.needs.food = 75.0
	player.needs.warmth = 100.0


func _measure(main: Node3D, skills: Skills) -> Dictionary:
	var player: Player = main.player
	var out := {}
	player.learn(skills)
	_place(player, STREET, 0.0)
	player.needs.food = 90.0
	player.needs.warmth = 90.0
	player.bag.counts = {}
	await _frames(70)
	# Blows
	var zombie: Zombie = main.horde.add(STREET + Vector3(0, 0, -1.2))
	await _frames(1)
	player.stamina.left = 5.0
	player.hit()
	out.breath = 5.0 - player.stamina.left
	out.blows = 0
	while zombie.state != Zombie.State.DEAD:
		out.blows += 1
		player._land_blow()
	zombie.free()
	# Strikes until death, by the numbers
	out.strikes = ceili(player.most_health / Config.ZOMBIE_DAMAGE)
	# Steps
	Input.action_press("forward")
	await _frames(40)
	out.walk = player.noise
	Input.action_press("run")
	await _frames(40)
	out.run = player.noise
	out.speed = Vector2(player.velocity.x, player.velocity.z).length()
	Input.action_release("run")
	Input.action_release("forward")
	out.runs = player.stamina.most
	player.stamina.left = 1.0
	await _frames(60)
	out.back = player.stamina.left - 1.0
	out.hands = player.hands()
	# Needs and healing
	player.needs.food = 90.0
	player.needs.warmth = 90.0
	player.health = 20.0
	player._since_hurt = 100.0
	await _frames(120)
	out.hunger = 90.0 - player.needs.food
	out.cold = 90.0 - player.needs.warmth
	out.heal = player.health - 20.0
	player.health = 20.0
	player.bag.counts = {"bandage": 1, "wood": 1}
	player.consume("bandage")
	out.bandage = player.health - 20.0
	player.craft("planks")
	out.planks = player.bag.count("planks")
	out.room = player.bag.most
	# Boarding up
	var door: Opening = main.town.openings[20].filter(func(o: Opening) -> bool: return not o.is_window)[0]
	_place(player, door.global_transform * Vector3(0, 0.1, -1.0), 0.0)
	player.bag.counts = {"hammer": 1, "planks": 1, "nails": 1}
	Input.action_press("board")
	out.board = 0
	while door.boards == 0 and out.board < 300:
		await _frames(1)
		out.board += 1
	Input.action_release("board")
	await _frames(2)
	door._set_boards(0)
	return out


## A mouse button in the middle of the game
func _mouse(which: MouseButton) -> void:
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = which
		click.pressed = down
		root.push_input(click, true)
		await _frames(2)


func _click(button: Button) -> void:
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = button.get_global_rect().get_center()
		click.global_position = click.position
		root.push_input(click, true)
		await _frames(2)


## Seconds until the first of some zombies is inside, at most 90
func _siege(main: Node3D, number: int, boards: int, many: int) -> float:
	var house: Dictionary = main.plan.houses[number]
	var room := Vector3(house.at.x, 0.1, house.at.y)
	_place(main.player, room, 0.0)
	main.player.health = 100000.0
	for o: Opening in main.town.openings[number]:
		o._set_boards(boards)
	var all: Array[Zombie] = []
	for i in many:
		all.append(main.horde.add(room + Vector3(cos(i * TAU / many), 0, sin(i * TAU / many)) * 11.0))
	await _frames(2)
	for zombie in all:
		zombie.hear(room, INF)
	var frames := 0
	var inside := false
	while frames < 90 * 60 and not inside:
		await _frames(1)
		frames += 1
		for zombie in all:
			inside = inside or (zombie.state != Zombie.State.CLIMB and TownPlan.room_of(house).grow(-0.3).has_point(Vector2(zombie.global_position.x, zombie.global_position.z)))
	for zombie in all:
		zombie.free()
	return frames / 60.0


## As good as new
func _mend(opening: Opening) -> void:
	if opening.is_window:
		opening.glass = Config.GLASS_STRENGTH
		opening._glass.visible = true
		opening._glass_shape.set_deferred("disabled", false)
	else:
		if opening.door_is_there():
			opening.door.free()
		opening.hang_door()
	opening._set_boards(0)


func _survival(main: Node3D) -> void:
	var player: Player = main.player
	# Every spot in every house can be searched, and never through the wall.
	var spots := 0
	var reached := 0
	var loot := {}
	for spot: Node3D in get_nodes_in_group("usable"):
		if not (spot is SearchSpot or spot is Stove):
			continue
		spots += 1
		if spot is SearchSpot:
			for id: String in spot.holds:
				loot[id] = loot.get(id, 0) + 1
			if spot.holds.is_empty():
				spot.searched = false
		var found := false
		var grid: OpenWorld = main.world
		for ring: float in [0.9, 1.3, 1.6]:
			for i in 16:
				var at: Vector3 = spot.middle() + Vector3(cos(i * TAU / 16), 0, sin(i * TAU / 16)) * ring
				var upstairs: bool = spot.global_position.y > 2.5
				at.y = 3.1 if upstairs else 0.1
				if found or not (upstairs or grid.is_free(at)):
					continue
				player.global_position = at
				var to: Vector3 = spot.middle() - at
				player.look.x = atan2(-to.x, -to.z)
				if spot.can_use(player) and player.thing_in_reach() == spot:
					found = true
		if found:
			reached += 1
	check(reached == spots, "everything can be reached: %d of %d" % [reached, spots])
	print("in town: ", loot)
	var food := 0.0
	for id: String in loot:
		food += loot[id] * float(Items.ALL[id].get("food", 0))
	print("food for %.0f days" % (food / (100.0 / Config.FOOD_LASTS * Config.DAY_MINUTES)))

	# Searching takes time, and what doesn't fit stays there
	var house: Dictionary = main.plan.houses[3]
	var spot: SearchSpot = null
	for one: Node3D in get_nodes_in_group("usable"):
		if one is SearchSpot and one.room == TownPlan.room_of(house) and one.kind == "kitchen":
			spot = one
	spot.holds = ["beans", "bread", "soup"] as Array[String]
	player.bag.counts = {"wood": Config.BAG_SIZE - 2}
	_place(player, Vector3(house.at.x, 0.1, spot.global_position.z), 0.0)
	player.global_position.x = move_toward(spot.global_position.x, house.at.x, 0.7)
	var way := spot.global_position - player.global_position
	player.look.x = atan2(-way.x, -way.z)
	Input.action_press("use")
	await _frames(int(Config.SEARCH_TIME * 60) - 12)
	check(player.bag.count("beans") == 0 and player.work_share() > 0.8, "searching takes time")
	await _frames(20)
	check(player.bag.count("beans") == 1 and player.bag.count("bread") == 1, "then you have what was there")
	check(spot.holds == (["soup"] as Array[String]), "what doesn't fit stays")
	await _frames(60)
	check(player.work == 0, "holding E on doesn't start again")
	Input.action_release("use")
	player.needs.food = 40.0
	player.consume("beans")
	check(player.needs.food > 70 and player.bag.count("beans") == 0, "eating fills you up")

	# A stove warms the house it stands in
	var stove: Stove = main.town.stoves[3]
	await _frames(3)
	check(player.place == Needs.Place.INSIDE, "a house is indoors")
	check(player.ground() == "floor", "with a floor")
	check(Mixer.way(player.global_position, false) == "Room", "what happens there sounds like a room")
	check(Mixer.way(player.global_position + Vector3(60, 0, 0), true) == "Wall", "and what happens elsewhere comes through the wall")
	stove.use(player)
	player.needs.warmth = 20.0
	await _frames(120)
	check(player.place == Needs.Place.BY_FIRE and player.needs.warmth > 22, "the stove warms you")
	stove.left = 0.05
	await _frames(20)
	check(not stove.burns() and player.place == Needs.Place.INSIDE, "until the wood is gone")
	_place(player, STREET, 0.0)
	await _frames(3)
	check(player.place == Needs.Place.OUTSIDE, "the street is outside")

	# The backpack
	main.hud.bag_screen.open(true)
	await _frames(3)
	check(main.hud.bag_screen.slots.filter(func(slot: ItemSlot) -> bool: return slot.id != "").size() == player.bag.size() and main.hud.bag_screen.slots.size() == player.bag.most, "the backpack shows what is in it")
	var before := player.global_position
	Input.action_press("forward")
	await _frames(30)
	Input.action_release("forward")
	check(player.global_position.distance_to(before) < 0.2, "nobody walks while looking through it")
	main.hud.bag_screen.open(false)
	await _keys(main)
	player.health = 50.0
	player.bag.counts = {"bandage": 1}
	player.consume("bandage")
	check(player.health >= 50.0 + 35.0 and player.bag.size() == 0, "a bandage helps")
	player.health = Config.HEALTH
	player.needs = Needs.new()


## An open stretch of street, far from any wall
const STREET := Vector3(0, 0.1, 22)


func _zombies(main: Node3D) -> void:
	var player: Player = main.player
	var horde: Horde = main.horde
	var grid: OpenWorld = main.world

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
		await _frames(int(Config.WEAPONS.crowbar.wait * 60) + 2)
		_place(player, zombie.global_position + Vector3(0, 0, 1.2), 0.0)
		player.hit()
		await _frames(20)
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
	main.world.state(Vector2i.ZERO).grown = 1
	main.clock.day = 1
	main.clock.hour = Config.SUNSET - 0.01
	await _frames(3)
	check(horde.alive() == 0, "nobody comes before dusk")
	main.clock.hour = Config.SUNSET + 0.01
	await _frames(3)
	check(horde.alive() == Config.zombies_on(2), "the next day's number comes at dusk: %d" % horde.alive())
	check(Config.zombies_on(5) > Config.zombies_on(4) and Config.zombies_on(500) == Config.ZOMBIES_MOST, "more every day, up to a limit")

	var kept := await _change_much(main)

	# Death
	player.health = 10.0
	player._since_hurt = 100.0
	player.hurt(18.0, STREET + Vector3(1, 0, 0))
	var day: float = main.clock.hour
	await _frames(30)
	check(player.dead and main.clock.hour == day, "death ends the game and stops the clock")

	var screen: Vector2 = main.hud.danger.get_viewport_rect().size
	for cover: Control in [main.hud.danger, main.hud._blood, main.hud._frost, main.hud._sleep, main.hud._end, main.hud._end_words]:
		check(cover.size.is_equal_approx(screen), "what covers the screen covers all of it: %s" % cover.size)

	# Starting over, the way a player does it
	main.free()
	await _reopen(kept)
	change_scene_to_file("res://scenes/main.tscn")
	await _frames(10)
	check(paused and current_scene.menu != null, "a game waits until the skills are chosen")
	var menu: StartMenu = current_scene.menu
	await _click(menu.more["fighter"])
	await _click(menu.more["fighter"])
	await _click(menu.less["fighter"])
	await _click(menu.less["quiet"])
	check(menu.skills.levels.fighter == 2 and menu.skills.levels.quiet == 1, "plus and minus change a number")
	for i in 8:
		await _click(menu.more["fighter"])
	await _click(menu.go)
	await _frames(3)
	check(not paused and current_scene.menu == null, "Start starts the game")
	check(current_scene.player.most_health == Config.HEALTH + 60.0 and current_scene.player.health > 150, "with those skills")
	current_scene.clock.day = 7
	check(FileAccess.file_exists(SaveGame.path), "a new game is saved at once")
	current_scene.player.hurt(1000.0, Vector3.ZERO)
	check(not FileAccess.file_exists(SaveGame.path), "death takes the save with it")
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	current_scene._input(enter)
	await _frames(10)
	check(current_scene.menu.skills.levels.fighter == 10, "the last choice is offered again")
	await _click(current_scene.menu.go)
	check(current_scene.clock.day == 1 and not current_scene.player.dead, "Enter starts a new game")
	check(current_scene.horde.alive() == Config.zombies_on(1) + 1, "with a new day's zombies, and the one who died last")
	paused = true
	SaveGame.erase()
	await _journey()


## Leaves traces of every kind in the town and saves it. Returns the save.
func _change_much(main: Node3D) -> Dictionary:
	var player: Player = main.player
	var known := Skills.new()
	known = Skills.new({"fighter": 7, "quiet": 3, "builder": 3})
	known.earned = 3
	player.learn(known)
	player.health = 61.5
	player.needs.food = 33.25
	player.needs.warmth = 71.0
	player.needs.clothes = 2
	player.bag.counts = {"beans": 2, "nails": 7, "planks": 5}
	player.killed = 12
	player.stamina.left = 3.0
	player._torch.visible = true
	main.clock.day = 4
	main.clock.hour = 14.5
	main.paid_until = 4
	var openings: Array = main.town.openings[7]
	var windows := openings.filter(func(o: Opening) -> bool: return o.is_window)
	var doorway: Opening = openings.filter(func(o: Opening) -> bool: return not o.is_window)[0]
	for i in Config.GLASS_STRENGTH:
		windows[0].bash()
	windows[1]._set_boards(2)
	windows[1].bash()
	windows[2].bash()
	doorway.door.free()
	var other: Opening = main.town.openings[8].filter(func(o: Opening) -> bool: return not o.is_window)[0]
	_place(player, other.global_transform * Vector3(0, 0.1, 1.2), 0.0)
	other.door.use(player)
	main.town.stoves[7].left = 222.0
	main.town.chop(main.town.standing_trees()[3], 1000.0, Vector3.ZERO)
	for kind: String in ["rock", "table", "car", "crate"]:
		main.town.take_apart(get_nodes_in_group("breakables").filter(func(b: Breakable) -> bool: return b.kind == kind)[0])
	var fire := Campfire.new()
	fire.player = player
	fire.left = 300.0
	player.stand(fire, Vector3(8, 0, 20), 0.0)
	player.stand(Pile.new({"wood": 3, "stone": 1}), Vector3(5, 0, 20), 0.3)
	var chest := Chest.new()
	chest.bag.add("soup")
	player.stand(chest, Vector3(3, 0.05, 20), 1.0)
	var trap := Spikes.new()
	trap.player = player
	trap.left = 2
	player.stand(trap, Vector3(-3, 0, 20), 0.5)
	var spot: SearchSpot = get_nodes_in_group("spots")[5]
	spot.searched = true
	spot.holds = ["soup"] as Array[String]
	var zombie: Zombie = get_nodes_in_group("zombies")[0]
	zombie.hurt(zombie.global_position + Vector3.RIGHT)
	await _frames(40)
	var time := Time.get_ticks_usec()
	var data := SaveGame.make(main)
	check(SaveGame.write(data), "a game can be saved")
	print("saving takes %.0f ms, %d KB, with %d zombies" % [(Time.get_ticks_usec() - time) / 1000.0, FileAccess.get_file_as_bytes(SaveGame.path).size() / 1024, main.horde.alive()])
	return SaveGame.read()


## The next day: the same file in a game that was just opened
func _reopen(kept: Dictionary) -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await _frames(10)
	check(paused and current_scene.menu is ContinueMenu, "a saved game is offered again")
	var now: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.make(current_scene), "", true, true))
	for part: String in kept:
		check(JSON.stringify(now[part]) == JSON.stringify(kept[part]), "%s is as it was" % part)
		if JSON.stringify(now[part]) != JSON.stringify(kept[part]):
			printerr(JSON.stringify(kept[part]).left(700), "\n", JSON.stringify(now[part]).left(700))
	var town: TownBuilder = current_scene.town
	check(kept.world.states["0 0"].broken.size() >= 4 and town.broken.size() == kept.world.states["0 0"].broken.size() and town.felled.size() == kept.world.states["0 0"].felled.size(), "what was taken apart stays gone")
	var fires := get_nodes_in_group("campfires")
	check(fires.size() == 1 and fires[0].left > 250 and fires[0].player != null, "the campfire still burns")
	check(get_nodes_in_group("breakables").all(func(b: Breakable) -> bool: return not town.broken.has(b.key())), "and isn't there again")
	check(current_scene.player.skills.points_left() == 3 and current_scene.player.most_health > Config.HEALTH, "with what you learned")

	# Looking at a new game doesn't cost the old one
	await _click(current_scene.menu.fresh)
	await _frames(10)
	check(current_scene.menu is StartMenu and not SaveGame.read().is_empty(), "New game leads to the skills, and the save is still there")
	await _click(current_scene.menu.return_button)
	await _frames(10)
	check(current_scene.menu is ContinueMenu and current_scene.clock.day == 4, "and there is a way back")

	await _click(current_scene.menu.on)
	await _frames(30)
	check(not paused and current_scene.menu == null and current_scene.clock.hour > 14.5, "Continue goes on")
	check(current_scene.horde.alive() == kept.world.states["0 0"].zombies.size(), "without new zombies")
	current_scene.player.killed = 99
	current_scene.set_paused(true)
	check(SaveGame.read().player.killed == 99, "a pause saves")
	Settings.path = "user://test_settings_%d.json" % OS.get_process_id()
	current_scene.hud.pause.volume.value = 0.35
	Settings.volume = 1.0
	Settings.load_all()
	check(absf(Settings.volume - 0.35) < 0.01, "settings are kept")
	current_scene.hud.pause.music.value = 0.0
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")) and not AudioServer.is_bus_mute(0), "music can be off by itself")
	Settings.music = 0.7
	Settings.apply()
	DirAccess.remove_absolute(Settings.path)
	await _frames(3)
	await _click(current_scene.hud.pause.on)
	check(not paused and not current_scene.hud.pause.visible, "Go on goes on")
	current_scene.player.killed = 100
	current_scene.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check(SaveGame.read().player.killed == 100, "closing the window saves")
	current_scene.player.killed = 101
	await _frames(int(Config.SAVE_EVERY * 60) + 10)
	if not current_scene.player.dead:
		check(SaveGame.read().player.killed >= 101, "and so does every minute")

	# A file that makes no sense
	FileAccess.open(SaveGame.path, FileAccess.WRITE).store_string("{ half a sa")
	check(SaveGame.read().is_empty() and not FileAccess.file_exists(SaveGame.path), "a broken save is put aside")
	DirAccess.remove_absolute(SaveGame.path + ".old")


func _place(player: Player, at: Vector3, turn: float) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.look.x = turn


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
