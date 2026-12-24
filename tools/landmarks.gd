extends SceneTree
## Pictures of the rare places. godot --path . -s res://tools/landmarks.gd


func _initialize() -> void:
	SaveGame.path = "user://test_landmarks.json"
	Weather.calm = true
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	await _wait(100)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	main.clock.hour = 11.0
	var player: Player = main.player
	player.health = 1000000.0
	for want in Config.LANDMARKS:
		var found := Vector2i.ZERO
		for i in 900:
			var tile := Vector2i(i % 30 - 15, i / 30 - 15)
			if main.world.landmark_of(tile) == want and tile.length() < Vector2(found).length() + (99 if found == Vector2i.ZERO else 0):
				found = tile
		var plan: TownPlan = main.world.plan_of(found)
		main.world.state(found).grown = 99
		var at := Vector3(plan.landmark.at.x, 0.1, plan.landmark.at.y)
		player.global_position = at + Vector3(0, 0, 60)
		await _wait(400)
		player.velocity = Vector3.ZERO
		if want == "helicopter":
			player.global_position = at + Vector3(0, 14, 110)
			player.set_physics_process(false)
			player._place_camera(1.0)
			player.look = Vector2(0, 0.05)
			await _wait(200)
			root.get_texture().get_image().save_png("res://shots/smoke.png")
			player.set_physics_process(true)
		var side := Basis(Vector3.UP, plan.landmark.turn) * Vector3(-1.5, 0, 9.0)
		player.global_position = at + side
		player.look = Vector2(atan2(side.x, side.z), -0.15)
		await _wait(90)
		root.get_texture().get_image().save_png("res://shots/%s.png" % want)
	main.world.tell_rumor(player)
	main.hud.map.visible = true
	await _wait(30)
	root.get_texture().get_image().save_png("res://shots/map.png")
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame
