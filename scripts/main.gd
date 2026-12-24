extends Node3D
## Puts the world together and keeps time.

var clock := DayClock.new()
var plan: TownPlan
var town := TownBuilder.new()
var sky := WinterSky.new()
var player := Player.new()
var hud := Hud.new()
var horde := Horde.new()
var menu: StartMenu = null # while the skills are being chosen
var debug := false
var seed_number := 0 # which town. 0 is a new one
## Off for tests and pictures, which run without anyone at the window
var pauses := true


func _ready() -> void:
	Controls.set_up()
	process_mode = Node.PROCESS_MODE_ALWAYS
	plan = TownPlan.new(seed_number if seed_number else randi_range(1, 999999))
	for part: Node in [town, sky, player, horde]:
		part.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(town)
	town.build(plan)
	add_child(sky)
	player.position = Vector3(plan.start().x, 0.1, plan.start().y)
	add_child(player)
	for id: String in Config.BAG_START:
		player.bag.add(id)
	hud.bag_screen.player = player
	add_child(hud)
	player.says.connect(hud.tell)
	hud.danger.player = player
	player.was_hurt.connect(hud.flash_hurt)
	player.died.connect(func() -> void: _end())
	horde.player = player
	horde.plan = plan
	horde.town = town
	player.opens.connect(func(chest: Chest) -> void: hud.bag_screen.open(true, chest))
	horde.grid = town.make_grid()
	add_child(horde)
	horde.start()
	if pauses:
		_choose_skills()
	elif DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## The town waits behind the menu.
func _choose_skills() -> void:
	menu = StartMenu.new()
	hud.visible = false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.started.connect(func(skills: Skills) -> void:
		menu = null
		player.learn(skills)
		hud.visible = true
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
	add_child(menu)


func _process(delta: float) -> void:
	if not get_tree().paused and not player.dead:
		clock.advance(delta)
		horde.update(clock, delta)
	_feel_place()
	sky.show_time(clock, delta)
	sky.follow(player.global_position)
	town.set_lamps(1.0 - clock.daylight())
	hud.show_state(clock, player, delta)
	if debug:
		var at := player.global_position
		hud.show_debug("%d frames per second\n%.1f, %.1f, %.1f\n%d zombies, %d hunting\nT: one hour later" % [Engine.get_frames_per_second(), at.x, at.y, at.z, horde.alive(),
			get_tree().get_nodes_in_group("zombies").filter(func(z: Zombie) -> bool: return z.hunts()).size()])


## Where the survivor is, for the cold
func _feel_place() -> void:
	player.night = clock.is_night()
	var house := plan.house_at(Vector2(player.global_position.x, player.global_position.z))
	player.place = Needs.Place.OUTSIDE if house < 0 else Needs.Place.BY_FIRE if town.stoves[house].burns() else Needs.Place.INSIDE


func _end() -> void:
	hud.bag_screen.open(false)
	hud.show_end(clock, player)


func _input(event: InputEvent) -> void:
	if menu:
		return
	if player.dead:
		if event is InputEventKey and event.pressed and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			get_tree().reload_current_scene()
	elif event.is_action_pressed("bag") and not get_tree().paused:
		hud.bag_screen.open(not player.bag_open)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and player.bag_open:
		hud.bag_screen.open(false)
	elif event.is_action_pressed("ui_cancel"):
		set_paused(true)
	elif event is InputEventMouseButton and event.pressed and get_tree().paused:
		set_paused(false)
		get_viewport().set_input_as_handled() # not a blow as well
	elif event.is_action_pressed("debug"):
		debug = not debug
		hud.show_debug("")
	elif debug and event.is_action_pressed("skip_time"):
		clock.advance(Config.DAY_MINUTES * 60.0 / 24.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and pauses and is_inside_tree():
		set_paused(true)


func set_paused(on: bool) -> void:
	if not pauses or player.dead or menu:
		return
	get_tree().paused = on
	hud.show_pause(on)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on or player.bag_open else Input.MOUSE_MODE_CAPTURED
