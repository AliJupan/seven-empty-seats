extends SceneTree
## Pictures of rooms at noon. godot --path . -s res://tools/rooms.gd


func _initialize() -> void:
	SaveGame.path = "user://test_rooms.json"
	Weather.calm = true
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	for i in 10:
		await process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	main.world.state(Vector2i.ZERO).grown = 99
	main.clock.hour = 12.0
	var lamp := OmniLight3D.new()
	lamp.light_energy = 0.8
	lamp.omni_range = 9.0
	root.add_child(lamp)
	var low := 0
	var high := 0
	for house: Dictionary in main.plan.houses:
		if house.has("use") or (low >= 2 and house.storeys == 1) or (high >= 1 and house.storeys == 2):
			continue
		var turn := Basis(Vector3.UP, house.turn)
		var up: float = Config.STOREY if house.storeys == 2 else 0.0
		var number := low + high
		if house.storeys == 2:
			high += 1
		else:
			low += 1
		main.player.global_position = Vector3(house.at.x, 0.1 + up, house.at.y) + turn * Vector3(0, 0, 1.0)
		var camera := Camera3D.new()
		root.add_child(camera)
		camera.fov = 80
		lamp.position = Vector3(house.at.x, 2.3 + up, house.at.y)
		for view in 2:
			var from := Vector3(0.3, 1.9 + up, house.size.y / 2 - 0.6) if view == 0 else Vector3(0, 1.9 + up, -house.size.y / 2 + (1.6 if up > 0 else 0.7))
			var to := Vector3(0, 0.6 + up, -house.size.y / 2) if view == 0 else Vector3(0, 0.6 + up, house.size.y / 2)
			camera.look_at_from_position(Vector3(house.at.x, 0, house.at.y) + turn * from, Vector3(house.at.x, 0, house.at.y) + turn * to)
			for i in 30:
				camera.make_current()
				await process_frame
			root.get_texture().get_image().save_png("res://shots/room_%d_%d.png" % [number, view])
	quit()
