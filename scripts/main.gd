extends Node3D
## Puts the world together and keeps time.

var clock := DayClock.new()
var plan: TownPlan
var town := TownBuilder.new()
var sky := WinterSky.new()
var player := Player.new()
var hud := Hud.new()
var debug := false
## Off for tests and pictures, which run without anyone at the window
var pauses := true


func _ready() -> void:
	Controls.set_up()
	process_mode = Node.PROCESS_MODE_ALWAYS
	plan = TownPlan.new(1)
	for part: Node in [town, sky, player]:
		part.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(town)
	town.build(plan)
	add_child(sky)
	player.position = Vector3(plan.start().x, 0.1, plan.start().y)
	add_child(player)
	add_child(hud)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if not get_tree().paused:
		clock.advance(delta)
	sky.show_time(clock, delta)
	sky.follow(player.global_position)
	town.set_lamps(1.0 - clock.daylight())
	hud.show_state(clock, player)
	if debug:
		var at := player.global_position
		hud.show_debug("%d frames per second\n%.1f, %.1f, %.1f\nT: one hour later" % [Engine.get_frames_per_second(), at.x, at.y, at.z])


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		set_paused(true)
	elif event is InputEventMouseButton and event.pressed and get_tree().paused:
		set_paused(false)
	elif event.is_action_pressed("debug"):
		debug = not debug
		hud.show_debug("")
	elif debug and event.is_action_pressed("skip_time"):
		clock.advance(Config.DAY_MINUTES * 60.0 / 24.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and pauses and is_inside_tree():
		set_paused(true)


func set_paused(on: bool) -> void:
	if not pauses:
		return
	get_tree().paused = on
	hud.show_pause(on)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
