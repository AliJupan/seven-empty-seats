extends SceneTree
## Every car from all sides: godot --path . --resolution 1600x900 -s res://tools/cars.gd


func _initialize() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var around := WorldEnvironment.new()
	around.environment = Environment.new()
	around.environment.background_mode = Environment.BG_COLOR
	around.environment.background_color = Color(0.62, 0.3, 0.62) # one sees every hole
	around.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	around.environment.ambient_light_color = Color(0.7, 0.75, 0.85)
	around.environment.ambient_light_energy = 0.8
	stage.add_child(around)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.shadow_enabled = true
	stage.add_child(sun)
	for row in 2:
		for i in 6:
			var turn := Node3D.new()
			turn.position = Vector3(i * 5.6 - 14.0, 0, row * 9.0)
			turn.rotation.y = i * TAU / 6 + 0.35
			stage.add_child(turn)
			if row == 0:
				var car := Car.new()
				car.wheel = true
				car._show_parts()
				turn.add_child(car)
			else:
				var kit := MeshKit.new()
				TownBuilder.car_shape(kit, Color(0.24, 0.33, 0.3), false)
				var hull := MeshInstance3D.new()
				hull.mesh = kit.build()
				turn.add_child(hull)
	var camera := Camera3D.new()
	camera.fov = 34
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0, 9.0, 30.0), Vector3(0, 0.6, 3.5))
	await _shoot(camera, "cars")
	# Up close, as the survivor sees them
	for one: Array in [["car_behind", 0.0, Vector3(0.7, 1.7, 5.0)], ["car_corner", 0.0, Vector3(-3.0, 1.5, 4.2)], ["car_ahead", 0.0, Vector3(2.8, 1.6, -4.4)], ["car_low", 0.0, Vector3(2.0, 0.5, 4.5)],
			["covered_behind", 9.0, Vector3(0.7, 1.7, 5.0)], ["covered_corner", 9.0, Vector3(-3.0, 1.2, 4.2)], ["covered_ahead", 9.0, Vector3(2.8, 1.6, -4.4)], ["covered_low", 9.0, Vector3(2.0, 0.4, 4.5)]]:
		var car: Node3D = stage.get_child(2 if one[1] == 0.0 else 8)
		for other: Node3D in stage.get_children().filter(func(n: Node) -> bool: return n is Node3D and n.get_child_count() > 0):
			other.visible = other == car
		camera.fov = 50
		camera.look_at_from_position(car.to_global(one[2]), car.to_global(Vector3(0, 0.8, 0)))
		await _shoot(camera, one[0])
	quit()


func _shoot(_camera: Camera3D, title: String) -> void:
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/%s.png" % title)
