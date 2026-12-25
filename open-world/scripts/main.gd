extends Node3D
## Puts the world together and keeps time.

var clock := DayClock.new()
var world := OpenWorld.new()
## The town where every game starts
var town: TownBuilder:
	get: return world.places.get(Vector2i.ZERO)
var plan: TownPlan:
	get: return town.plan
var sky := WinterSky.new()
var player := Player.new()
var hud := Hud.new()
var horde := Horde.new()
var weather := Weather.new()
var events := Events.new()
var radio := Radio.new(self)
var tracks := Tracks.new()
var music := Music.new()
var ambience := Ambience.new()
var menu: CanvasLayer = null # while something is being chosen before the game goes on
var playing := false # there is something to save
var _unsaved := 0.0 # seconds since the last save
var paid_until := 1 # the last day whose sunrise has counted
var debug := false
var seed_number := 0 # which world. 0 is a new one
## Off for tests and pictures, which run without anyone at the window
var pauses := true
## The player wants a new game although there is a saved one.
static var wants_new := false


func _ready() -> void:
	Controls.set_up()
	Mixer.set_up()
	Mixer.home = []
	Mixer.sheltered = false
	Mixer.world = world
	Sounds.prepare()
	if pauses:
		Settings.load_all()
	process_mode = Node.PROCESS_MODE_ALWAYS
	var saved := SaveGame.read() if pauses and not wants_new else {}
	world.number = seed_number if seed_number else randi_range(1, 999999)
	for part: Node in [sky, player, horde, events]:
		part.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(sky)
	player.position = Vector3(0, 0.1, 6) # on the street beside the square
	add_child(player)
	for id: String in Config.BAG_START:
		player.bag.add(id)
	hud.bag_screen.player = player
	add_child(hud)
	player.says.connect(hud.tell)
	hud.danger.player = player
	hud.map.player = player
	player.was_hurt.connect(hud.flash_hurt)
	hud.pause.go_on.connect(func() -> void: set_paused(false))
	hud.pause.quit.connect(_quit)
	player.died.connect(func() -> void: _end())
	player.listens.connect(func() -> void: radio.listen())
	radio.speaks.connect(hud.hear_radio)
	horde.player = player
	player.opens.connect(func(chest: Chest) -> void: hud.bag_screen.open(true, chest))
	player.picks_place.connect(_close_menus)
	hud.build_menu.player = player
	player.wants_to_build.connect(func() -> void: hud.build_menu.open(true))
	player.practised.connect(hud.show_practice)
	horde.grid = world
	horde.clock = clock
	world.horde = horde
	world.clock = clock
	hud.map.world = world
	add_child(horde)
	events.horde = horde
	events.world = world
	events.clock = clock
	events.player = player
	hud.map.events = events
	tracks.player = player
	tracks.world = world
	player.tracks = tracks
	add_child(tracks)
	music.player = player
	music.clock = clock
	add_child(music)
	ambience.player = player
	ambience.world = world
	ambience.clock = clock
	ambience.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(ambience)
	if not saved.is_empty():
		SaveGame.restore(self, saved)
	add_child(events)
	add_child(world)
	world.settle(player.global_position)
	if not saved.is_empty():
		_offer_to_continue()
		return
	if pauses:
		var news := OldSelf.place(horde)
		_choose_skills()
		if news != "":
			menu.started.connect(func(_skills: Skills) -> void: player.says.emit(news))
	elif DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## The saved town waits behind the menu.
func _offer_to_continue() -> void:
	menu = ContinueMenu.new(clock)
	_wait_for_menu()
	menu.go_on.connect(_go_on)
	menu.start_new.connect(_restart.bind(true))


func _restart(new_game: bool) -> void:
	wants_new = new_game
	get_tree().reload_current_scene()


## The backpack and what can be built
func _close_menus() -> void:
	hud.build_menu.open(false)
	if hud.bag_screen.visible:
		hud.bag_screen.open(false)


func _wait_for_menu() -> void:
	hud.visible = false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	add_child(menu)


func _go_on() -> void:
	menu.queue_free()
	menu = null
	wants_new = false
	playing = pauses
	hud.visible = true
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_save()


func _save() -> void:
	_unsaved = 0.0
	if playing and not player.dead and not SaveGame.write(SaveGame.make(self)):
		player.says.emit("The game could not be saved")


## The town waits behind the menu. During the game it shows how the skills grow.
func _choose_skills(in_game := false) -> void:
	_close_menus()
	menu = StartMenu.new()
	if in_game:
		menu.continue_with(player.skills)
	menu.has_save = wants_new
	menu.back.connect(_restart.bind(false))
	menu.started.connect(func(skills: Skills) -> void:
		if in_game:
			player.grow(skills)
		else:
			player.learn(skills)
		_go_on())
	_wait_for_menu()


func _process(delta: float) -> void:
	if not get_tree().paused and not player.dead:
		clock.advance(delta)
		_feel_weather(delta)
		if player.sleeping:
			_sleep(delta * (Config.SLEEP_SPEED - 1.0))
		horde.update(delta)
		events.update(delta)
		radio.update()
		_unsaved += delta
		if _unsaved > Config.SAVE_EVERY:
			_save()
		_greet_mornings()
	_feel_place()
	music.quiet = get_tree().paused and menu == null
	ambience.threat = music.threat
	sky.show_time(clock, delta)
	sky.follow(player.global_position)
	world.set_lamps(1.0 - clock.daylight())
	hud.show_state(clock, player, delta)
	if debug:
		var at := player.global_position
		hud.show_debug("%d frames per second\n%.1f, %.1f, %.1f\n%d zombies, %d hunting\n%d areas, building takes up to %.1f ms\nT: one hour later" % [Engine.get_frames_per_second(), at.x, at.y, at.z, horde.alive(),
			get_tree().get_nodes_in_group("zombies").filter(func(z: Zombie) -> bool: return z.hunts()).size(), world.places.size(), world.slowest])


## The night goes by quickly, and with it the fire and the hunger.
func _sleep(more: float) -> void:
	clock.advance(more)
	player.hour = clock.hour
	world.burn(more)
	horde.pass_time(more)
	tracks.update(more, player.storm)
	player.sleep_on(more)


func _feel_weather(delta: float) -> void:
	var news := weather.update(clock.total())
	if news != "":
		player.says.emit(news)
	player.storm = weather.strength(clock.total())
	player.needs.chill = lerpf(1.0, Config.STORM_COLD, player.storm)
	Noises.muffle = lerpf(1.0, Config.STORM_MUFFLE, player.storm)
	sky.storm = player.storm
	tracks.update(delta, player.storm)


func _quit() -> void:
	_save()
	get_tree().quit()


func _greet_mornings() -> void:
	if clock.day <= paid_until or clock.hour < Config.SUNRISE:
		return
	paid_until = clock.day
	music.greet_morning()
	player.says.emit("You survived the night")
	player.practise("survivor", "night")


## Where the survivor is, for the cold
func _feel_place() -> void:
	player.night = clock.is_night()
	player.hour = clock.hour
	player.now = clock.total()
	var home := world.home_at(player.global_position)
	var sheltered := world.homestead.encloses(player.global_position) or world.in_mine(player.global_position)
	Mixer.home = home
	Mixer.sheltered = sheltered
	if player.car:
		player.place = Needs.Place.INSIDE
		return
	if home.is_empty() and get_tree().get_nodes_in_group("campfires").any(func(fire: Campfire) -> bool: return fire.warms(player.global_position)):
		player.place = Needs.Place.BY_FIRE
		player.needs.fire_warms = Config.CAMPFIRE_WARMS
		return
	player.needs.fire_warms = Config.FIRE_WARMS
	player.place = Needs.Place.INSIDE if sheltered else Needs.Place.OUTSIDE if home.is_empty() else Needs.Place.BY_FIRE if home[0].stoves[home[1]].burns() else Needs.Place.INSIDE


## One life: with the survivor goes the save.
func _end() -> void:
	if playing:
		SaveGame.erase()
		OldSelf.remember(player, clock)
	music.mourn()
	_close_menus()
	hud.show_end(clock, player)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("full_screen"):
		Settings.full_screen = not Settings.full_screen
		Settings.save()
	if menu:
		if menu is StartMenu and menu.in_game and (event.is_action_pressed("skills") or event.is_action_pressed("ui_cancel")):
			menu.finish()
			get_viewport().set_input_as_handled()
		return
	if player.dead:
		if event is InputEventKey and event.pressed and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			get_tree().reload_current_scene()
	elif player.sleeping and (event.is_action_pressed("use") or event.is_action_pressed("ui_cancel")):
		player.wake("You get up")
		get_viewport().set_input_as_handled()
	elif player.sleeping:
		pass
	elif event.is_action_pressed("bag") and not get_tree().paused:
		var opens := not hud.bag_screen.visible
		_close_menus()
		if opens:
			hud.bag_screen.open(true)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("map") and not get_tree().paused:
		hud.map.visible = not hud.map.visible
	elif event.is_action_pressed("ui_cancel") and hud.map.visible:
		hud.map.visible = false
	elif event.is_action_pressed("skills") and not get_tree().paused:
		_choose_skills(true)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and player.bag_open:
		_close_menus()
	elif event.is_action_pressed("ui_cancel") and player.placing:
		player.stop_placing()
	elif event.is_action_pressed("ui_cancel"):
		set_paused(not get_tree().paused)
	elif event.is_action_pressed("debug"):
		debug = not debug
		hud.show_debug("")
	elif debug and event.is_action_pressed("skip_time"):
		clock.advance(Config.DAY_MINUTES * 60.0 / 24.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		_save()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and pauses and is_inside_tree():
		set_paused(true)


func set_paused(on: bool) -> void:
	if not pauses or player.dead or menu:
		return
	get_tree().paused = on
	if on:
		_save()
	hud.show_pause(on)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on or player.bag_open else Input.MOUSE_MODE_CAPTURED
