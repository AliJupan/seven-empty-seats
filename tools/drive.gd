extends SceneTree
## Mends the car of the first town, drives to the next area with the real
## keys, and takes pictures. godot --path . -s res://tools/drive.gd

var main: Node3D


func _initialize() -> void:
	SaveGame.path = "user://test_drive.json"
	Settings.path = "user://test_drive_settings.json"
	Rucksack.at_start = true
	Weather.calm = true
	main = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	await _wait(10)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var player: Player = main.player
	main.clock.hour = 11.0
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	main.world.state(Vector2i.ZERO).grown = 9999
	var car: Car = get_nodes_in_group("cars")[0]
	player.global_position = car.global_transform * Vector3(4.5, 0.05, -4.5)
	var to := car.global_position - player.global_position
	player.look = Vector2(atan2(-to.x, -to.z), -0.1)
	await _shoot("car_found")
	player.global_position = car.global_transform * Vector3(-1.7, 0.05, 0.3)
	to = car.global_position - player.global_position
	player.look = Vector2(atan2(-to.x, -to.z), -0.1)
	await _shoot("car_door")
	car.battery = true
	car.wheel = true
	car.fuel = 3.0
	car.condition = 90.0
	car._show_parts()
	for what: String in Car.FITS.values():
		car.fit(what)
	for side: Array in [["car_ram", Vector3(-2.6, 0.05, -5.2)], ["car_back", Vector3(-3.4, 0.05, 4.4)]]:
		player.global_position = car.global_transform * side[1]
		to = car.global_position - player.global_position
		player.look = Vector2(atan2(-to.x, -to.z), -0.12)
		player.figure.visible = false
		await _shoot(side[0])
	player.figure.visible = true
	# To the street that leads out of town
	main.world.unpark(car)
	car.global_transform = Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(60, 0, 0))
	player.get_in(car)
	Input.action_press("forward")
	await _wait(150)
	await _shoot("car_road")
	player.look = Vector2(car.rotation.y - 2.2, -0.12)
	await _shoot("car_front")
	player.look = Vector2(car.rotation.y, -0.16)
	main.clock.hour = 20.0
	car.shine(true)
	await _wait(60)
	await _shoot("car_night")
	var from := car.global_position
	var begun := Time.get_ticks_msec()
	var frames := 0
	var worst := 0.0
	var last := Time.get_ticks_usec()
	while Time.get_ticks_msec() - begun < 25000 and car.global_position.distance_to(from) < 330.0:
		await process_frame
		worst = maxf(worst, (Time.get_ticks_usec() - last) / 1000.0)
		last = Time.get_ticks_usec()
		frames += 1
	print("%.0f m in %.1f s, %.0f frames per second, the slowest took %.0f ms, fuel %.2f, condition %.0f" % [car.global_position.distance_to(from), (Time.get_ticks_msec() - begun) / 1000.0, frames * 1000.0 / (Time.get_ticks_msec() - begun), worst, car.fuel, car.condition])
	Input.action_release("forward")
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shoot(name: String) -> void:
	await _wait(25)
	root.get_texture().get_image().save_png("res://shots/%s.png" % name)
