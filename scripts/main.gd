extends Node3D
## Puts the world together and keeps time.

var clock := DayClock.new()
var plan: TownPlan
var town := TownBuilder.new()
var sky := WinterSky.new()
var player := Player.new()
var hud := Hud.new()
var horde := Horde.new()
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
	add_child(hud)
	hud.danger.player = player
	player.was_hurt.connect(hud.flash_hurt)
	player.died.connect(func() -> void: hud.show_end(clock, player.killed))
	horde.player = player
	horde.plan = plan
	horde.grid = town.make_grid()
	add_child(horde)
	horde.start()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if not get_tree().paused and not player.dead:
		clock.advance(delta)
		horde.update(clock)
	sky.show_time(clock, delta)
	sky.follow(player.global_position)
	town.set_lamps(1.0 - clock.daylight())
	hud.show_state(clock, player)
	if debug:
		var at := player.global_position
		hud.show_debug("%d frames per second\n%.1f, %.1f, %.1f\n%d zombies, %d hunting\nT: one hour later" % [Engine.get_frames_per_second(), at.x, at.y, at.z, horde.alive(),
			get_tree().get_nodes_in_group("zombies").filter(func(z: Zombie) -> bool: return z.hunts()).size()])


func _input(event: InputEvent) -> void:
	if player.dead:
		if event is InputEventKey and event.pressed and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			get_tree().reload_current_scene()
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
	if not pauses or player.dead:
		return
	get_tree().paused = on
	hud.show_pause(on)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
