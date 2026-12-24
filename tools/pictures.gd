extends SceneTree
## Takes pictures of the game, to look at it without playing.
## godot --path . -s res://tools/pictures.gd

const VIEWS := [
	["start", 10.0, Vector3(0, 0.1, 6), Vector2(0.5, -0.12)],
	["dusk", 16.6, Vector3(-44, 0.1, -20), Vector2(-0.35, -0.05)],
	["night", 22.0, Vector3(0, 0.1, -30), Vector2(0.25, -0.1)],
	["torch", 23.0, Vector3(-30, 0.1, 16), Vector2(0.15, -0.1)],
	["square", 12.0, Vector3(5, 0.1, 5), Vector2(-2.3, -0.2)],
	["inside", 11.0, Vector3.ZERO, Vector2.ZERO],
]


func _initialize() -> void:
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	root.add_child(main)
	await process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for view: Array in VIEWS:
		main.clock.hour = view[1]
		main.player.look = view[3]
		main.player.figure.rotation.y = view[3].x
		main.player.global_position = view[2]
		main.player._torch.visible = view[0] == "torch"
		if view[0] == "inside":
			var house: Dictionary = main.plan.houses[0]
			main.player.global_position = Vector3(house.at.x, 0.1, house.at.y - 1.5)
			main.player.look = Vector2(0.6, -0.25)
		for i in 90:
			await process_frame
		var time := Time.get_ticks_msec()
		for i in 60:
			await process_frame
		print("%s: %.0f frames per second, %d draw calls" % [view[0], 60000.0 / (Time.get_ticks_msec() - time),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		root.get_texture().get_image().save_png("res://shots/%s.png" % view[0])
	quit()
