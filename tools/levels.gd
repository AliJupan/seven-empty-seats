extends SceneTree
## How loud each way of sound gets while the game runs: calm, in a storm,
## indoors, hunted.
## godot --headless --path . -s res://tools/levels.gd

const BUSES: Array[String] = ["Master", "Music", "World", "Wind", "Room", "Wall", "Echo"]


func _initialize() -> void:
	SaveGame.path = "user://test_levels.json"
	Settings.path = "user://test_levels_settings.json"
	Weather.calm = true
	OpenWorld.default_view = 0.0
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	Settings.apply()
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	main.world.state(Vector2i.ZERO).grown = 9999
	await create_timer(8.0).timeout # the sounds are being made
	var player: Player = main.player
	main.music._change()
	await _measure("calm, with music", 14.0)
	main.set_process(false)
	player.storm = 1.0
	await _measure("storm", 8.0)
	Mixer.home = main.world.home_at(Vector3(main.plan.houses[3].at.x, 0, main.plan.houses[3].at.y))
	await _measure("storm, from indoors", 8.0)
	player.storm = 0.0
	Mixer.home = []
	main.set_process(true)
	for i in 3:
		player.health = 100.0
		main.horde.add(player.global_position + Vector3(-3 + i * 3, 0, -14))
	for zombie: Zombie in get_nodes_in_group("zombies"):
		zombie.hear(player.global_position, 99.0)
	for i in 5:
		player.health = 100.0
		await _measure("hunted, threat %.2f" % main.music.threat, 2.0)
	quit()


func _measure(title: String, seconds: float) -> void:
	var peaks := {}
	var until := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < until:
		for bus in BUSES:
			var at := AudioServer.get_bus_index(bus)
			peaks[bus] = maxf(peaks.get(bus, -200.0), maxf(AudioServer.get_bus_peak_volume_left_db(at, 0), AudioServer.get_bus_peak_volume_right_db(at, 0)))
		await process_frame
	var line := title + ":"
	for bus in BUSES:
		line += "  %s %.0f" % [bus, peaks[bus]]
	print("LEVEL ", line)
