extends SceneTree
## How long a picture takes, without waiting for the screen, at some places.
## godot --path . --disable-vsync --resolution 1920x1080 -s res://tools/speed.gd

func _initialize() -> void:
	SaveGame.path = "user://test_speed.json"
	Settings.path = "user://test_speed_settings.json"
	Weather.calm = true
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	await _wait(200)
	var player: Player = main.player
	var station := Vector3.ZERO
	var mine := Vector3.ZERO
	for i in 900:
		var tile := Vector2i(i % 30 - 15, i / 30 - 15)
		if main.world.landmark_of(tile) == "station":
			var there: Dictionary = main.world.plan_of(tile).landmark
			station = Vector3(there.at.x, 0.1, there.at.y) + Basis(Vector3.UP, there.turn) * Vector3(-3, 0, 12)
			player.look = Vector2(there.turn, -0.1)
	for i in 900:
		var tile := Vector2i(i % 30 - 15, i / 30 - 15)
		if main.world.landmark_of(tile) == "mine":
			var there: Dictionary = main.world.plan_of(tile).landmark
			mine = Vector3(there.at.x, 0.1, there.at.y) + Basis(Vector3.UP, there.turn) * Vector3(0, 0, 15)
	for spot: Array in [["town", Vector3(0, 0.1, 40), 11.0], ["town at night", Vector3(0, 0.1, 40), 22.0], ["forest", Vector3(300, 0.1, 20), 11.0], ["house", Vector3.ZERO, 12.0], ["40 zombies", Vector3(0, 0.1, 40), 11.0], ["station", station, 11.0], ["mine", mine, 11.0]]:
		var horde: Array[Figure] = []
		if spot[0] == "40 zombies":
			for i in 40:
				var figure := Figure.new(Figure.DEAD[i % 5])
				root.add_child(figure)
				figure.position = Vector3(i % 8 - 4, 0, 34 - i / 8 * 1.2)
				horde.append(figure)
		player.global_position = spot[1] if spot[0] != "house" else Vector3(main.plan.houses[0].at.x, 0.1, main.plan.houses[0].at.y)
		main.clock.hour = spot[2]
		player.health = 100.0
		await _wait(240)
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
		var times: Array[float] = []
		var card := 0.0
		for i in 300:
			player.health = 100.0
			var from := Time.get_ticks_usec()
			for figure in horde:
				figure.animate(1.2, false, true, 0.016)
			await process_frame
			times.append((Time.get_ticks_usec() - from) / 1000.0)
			card += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		times.sort()
		print("SPEED %s: middle %.1f ms, slowest of 100 %.1f ms, graphics card %.1f ms, draws %d, triangles %d" % [spot[0], times[150], times[297], card / 300, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame
