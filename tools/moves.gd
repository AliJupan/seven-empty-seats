extends SceneTree
## Pictures of moves, eight moments of each side by side.
## godot --path . --resolution 1280x420 -s res://tools/moves.gd -- Walk_Loop Zombie_Scratch


func _initialize() -> void:
	SaveGame.path = "user://test_moves.json"
	Weather.calm = true
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	for i in 30:
		await process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	main.clock.hour = 11.0
	main.hud.visible = false
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 17
	camera.look_at_from_position(Vector3(0, 2.2, 34.0), Vector3(0, 0.95, 22))
	camera.make_current()
	var rows: Array[Image] = []
	for move: String in OS.get_cmdline_user_args():
		var row := []
		for i in 8:
			var figure := Figure.new(Figure.DEAD[i % 5] if "Zombie" in move or i > 7 else Figure.SURVIVOR)
			root.add_child(figure)
			figure.position = Vector3((i - 3.5) * 1.3, 0.02, 22)
			figure.rotation.y = PI * 0.72
			if Blows.POSES.has(move):
				figure.hold({"Cleave": "axe", "Chop": "axe", "Thrust": "spear", "Sweep_A": "bat", "Sweep_B": "bat", "Stab": "knife"}.get(move, "crowbar"))
			figure.show_moment(move, i / 8.0)
			row.append(figure)
		for i in 20:
			await process_frame
		camera.make_current()
		await process_frame
		await process_frame
		rows.append(root.get_texture().get_image())
		var all := Image.create(1280, 420 * rows.size(), false, rows[0].get_format())
		for i in rows.size():
			all.blit_rect(rows[i], Rect2i(0, 0, 1280, 420), Vector2i(0, 420 * i))
		all.save_png("res://shots/moves.png")
		for figure: Node in row:
			figure.free()
	quit()
