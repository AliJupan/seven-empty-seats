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
	for want: String in (Config.LANDMARKS + Config.BIG_PLACES.keys() if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()):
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
		var side := Basis(Vector3.UP, plan.landmark.turn) * (Vector3(-1.5, 0, 9.0) if want in Config.LANDMARKS else Vector3(-3.0, 0, 17.0))
		player.global_position = at + side
		player.look = Vector2(atan2(side.x, side.z), -0.15)
		await _wait(90)
		root.get_texture().get_image().save_png("res://shots/%s.png" % want)
		var views: Array = {
			"helicopter": [Vector3(4.6, 1.9, -3.0), Vector3(0.3, 0.9, 0.2), Vector3(3.4, 1.6, 1.0), Vector3(0, 0.8, 0.4), Vector3(-5.0, 2.6, 2.5), Vector3(0, 1.0, 2.0)],
			"army": [Vector3(-1.6, 1.7, 2.6), Vector3(-3.7, 1.1, -2.0), Vector3(1.5, 1.7, 8.6), Vector3(0, 0.8, 0), Vector3(0, 1.6, 2.2), Vector3(0, 0.4, -1.6)],
			"hospital": [Vector3(-0.9, 1.7, 4.6), Vector3(-3.8, 1.1, -1.4), Vector3(0, 1.8, 6.4), Vector3(0, 0.5, 0), Vector3(-9.0, 2.4, 1.0), Vector3(-3.7, 1.3, -1.6)],
			"station": [Vector3(-17.5, 2.0, -0.6), Vector3(-12.0, 1.9, -4.0), Vector3(-6.0, 1.8, 0.9), Vector3(-2.6, 1.9, -4.0), Vector3(9.0, 1.7, 0.6), Vector3(12.0, 1.7, -4.0), Vector3(-9.4, 1.7, 0.1), Vector3(2.0, 1.5, 0.0), Vector3(8.0, 5.5, -13.0), Vector3(0.0, 1.5, -4.0)],
			"mine": [Vector3(5.5, 2.2, 17.0), Vector3(0, 2.6, 8.0), Vector3(-1.2, 1.7, 12.5), Vector3(0.2, 1.9, 8.0), Vector3(0.5, 1.7, 6.6), Vector3(-0.3, 1.4, -3.0), Vector3(2.2, 1.7, -0.9), Vector3(-6.0, 0.9, -4.0), Vector3(-24.0, 9.0, 18.0), Vector3(0, 3.0, -2.0), Vector3(-2.0, 1.7, -4.4), Vector3(1.5, 0.9, -10.0)],
			"tower": [Vector3(-3.0, 1.7, 5.0), Vector3(-5.0, 1.4, 1.4), Vector3(-4.1, 1.55, 3.3), Vector3(-4.35, 1.3, 1.6), Vector3(-1.5, 1.6, 13.5), Vector3(0.0, 5.0, 0.0), Vector3(1.0, 1.0, 5.0), Vector3(0.0, 14.0, 0.0), Vector3(14.0, 1.8, 14.0), Vector3(3.0, 2.0, 6.0), Vector3(22.0, 30.0, 26.0), Vector3(0.0, 31.0, 0.0)],
		}.get(want, [])
		if not views.is_empty(): # up close
			var near := Camera3D.new()
			near.fov = 62.0
			root.add_child(near)
			main.hud.visible = false
			player.visible = false
			var stands := Transform3D(Basis(Vector3.UP, plan.landmark.turn), Vector3(plan.landmark.at.x, 0, plan.landmark.at.y))
			for i in views.size() / 2:
				near.look_at_from_position(stands * (views[i * 2] as Vector3), stands * (views[i * 2 + 1] as Vector3))
				for frame in 30:
					near.make_current()
					await process_frame
				root.get_texture().get_image().save_png("res://shots/%s_%d.png" % [want, i])
			near.free()
			main.hud.visible = true
			player.visible = true
		if want == "mine":
			for view: Array in [["mine_way", Vector3(0, 0.1, 5.5), 0.0], ["mine_hall", Vector3(3.0, 0.1, -1.2), 1.1]]:
				player.global_position = at + Basis(Vector3.UP, plan.landmark.turn) * (view[1] as Vector3)
				player.look = Vector2(plan.landmark.turn + view[2], -0.1)
				player._torch.visible = true
				await _wait(60)
				root.get_texture().get_image().save_png("res://shots/%s.png" % view[0])
			player._torch.visible = false
		if want in ["station", "tower"]:
			player.global_position = at + Basis(Vector3.UP, plan.landmark.turn) * (Vector3(10.5, 0.1, 3.5) if want == "station" else Vector3(-4.0, 0.1, 5.5))
			player.look = Vector2(plan.landmark.turn, -0.05)
			await _wait(60)
			root.get_texture().get_image().save_png("res://shots/%s_near.png" % want)
	main.world.tell_rumor(player)
	main.hud.map.visible = true
	await _wait(30)
	root.get_texture().get_image().save_png("res://shots/map.png")
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame
