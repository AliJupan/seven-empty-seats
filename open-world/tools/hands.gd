extends SceneTree
## Pictures of the hands around every weapon, up close, standing and running.
## godot --path . --resolution 1600x1000 -s res://tools/hands.gd


func _initialize() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.45, 0.48, 0.52)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	world.environment.ambient_light_energy = 0.7
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	stage.add_child(sun)
	var ids: Array = Config.WEAPONS.keys()
	var row: Array[Figure] = []
	for i in ids.size():
		var figure := Figure.new()
		stage.add_child(figure)
		figure.position = Vector3((i % 6 - 2.5) * 1.3, -(i / 6) * 1.75, 0)
		figure.hold(ids[i])
		if i in [1, 3]:
			figure.hold_left("torch")
		row.append(figure)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.0
	for page: Array in [["stand", 0.0], ["walk", 1.6], ["run", 5.5]]:
		for k in 47:
			for figure in row:
				figure.animate(page[1], false, true, 1.0 / 60)
		for view: Array in [["front", PI], ["side", PI * 0.5]]:
			for figure in row:
				figure.rotation.y = view[1]
			camera.look_at_from_position(Vector3(0, 0.2, 8), Vector3(0, 0.2, 0))
			camera.make_current()
			for i in 8:
				await process_frame
			root.get_texture().get_image().save_png("res://shots/hands_%s_%s.png" % [page[0], view[0]])
		# Each one up close
		camera.size = 1.15
		var sheet := Image.create(1600, 1275, false, Image.FORMAT_RGB8)
		for i in ids.size():
			for figure in row:
				figure.visible = figure == row[i]
			row[i].rotation.y = PI * 0.78 if i % 6 in [4, 5] or i in [6, 7, 8] else PI * 1.25
			var middle := row[i].position + Vector3(0, 1.02, 0)
			camera.look_at_from_position(middle + Vector3(0, 0.5, 5), middle)
			for k in 4:
				await process_frame
			var picture := root.get_texture().get_image()
			picture.convert(Image.FORMAT_RGB8)
			picture.resize(800, 425)
			sheet.blit_rect(picture, Rect2i(200, 0, 400, 425), Vector2i(i % 4 * 400, i / 4 * 425))
		sheet.save_png("res://shots/hands_%s_near.png" % page[0])
		for figure in row:
			figure.visible = true
		camera.size = 4.0
	quit()
