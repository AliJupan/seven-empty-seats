extends SceneTree
## A drive through the world with the window open: measures stutter and takes
## pictures. Run with: godot --path . -s res://tools/journey.gd


func _initialize() -> void:
	SaveGame.path = "user://test_journey.json"
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	var time := Time.get_ticks_msec()
	root.add_child(main)
	for i in 3:
		await process_frame
	print("start takes %d ms" % (Time.get_ticks_msec() - time))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var player: Player = main.player
	player.health = 10000000.0
	for i in 200:
		await process_frame
	var slow := []
	var frames := 0
	var last := Time.get_ticks_usec()
	var begun := last
	var pictured := {}
	player.look = Vector2(-PI / 2, -0.12)
	while player.global_position.x < 1300.0:
		await process_frame
		var now := Time.get_ticks_usec()
		var took := (now - last) / 1000.0
		last = now
		frames += 1
		if took > 20.0:
			slow.append("%.0f ms at %.0f m" % [took, player.global_position.x])
		player.global_position = Vector3(player.global_position.x + 0.03 * minf(took, 30.0), 0.1, 0.5)
		player.needs.food = 90.0
		player.needs.warmth = 90.0
		main.clock.hour = 12.0
		var tile := OpenWorld.tile_of(player.global_position)
		var kind: String = main.world.kind_of(tile)
		if not pictured.has(kind) and absf(player.global_position.x - tile.x * Config.TILE + 42.0) < 1.5:
			pictured[kind] = true
			root.get_texture().get_image().save_png("res://shots/area_%s.png" % kind)
			last = Time.get_ticks_usec()
	print("%.0f frames per second, slow frames: %s" % [frames * 1000000.0 / (last - begun), slow])
	# Other kinds of areas, from their middle
	for kind: String in ["lake", "forest", "farm"]:
		var tile := _find(main.world, kind)
		var plan: TownPlan = main.world.plan_of(tile)
		player.global_position = OpenWorld.middle_of(tile) + Vector3(0, 0.1, 0)
		var to := Vector2(30, 30)
		if not plan.extras.is_empty():
			to = plan.extras[0].at - plan.origin
		player.look = Vector2(atan2(-to.x, -to.y), -0.1)
		for i in 300:
			await process_frame
		root.get_texture().get_image().save_png("res://shots/area_%s.png" % kind)
	main.hud.map.visible = true
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/map.png")
	quit()


func _find(world: OpenWorld, kind: String) -> Vector2i:
	for ring in range(1, 12):
		for x in range(-ring, ring + 1):
			for y in range(-ring, ring + 1):
				var tile := Vector2i(4 + x, y)
				if world.kind_of(tile) == kind and (kind != "forest" or not world.plan_of(tile).houses.is_empty()):
					return tile
	return Vector2i.ZERO
