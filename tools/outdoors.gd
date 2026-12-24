extends SceneTree
## Pictures of a blizzard, footprints and a wandering group.
## godot --path . -s res://tools/outdoors.gd


func _initialize() -> void:
	SaveGame.path = "user://test_outdoors.json"
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	await _wait(10)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	var player: Player = main.player
	player.health = 100.0
	main.clock.hour = 11.0
	main.weather.begins = 1e9
	# Along the edge of a road, seen from behind
	player.look = Vector2(0.4, -0.35)
	for i in 70:
		player.global_position = Vector3(6.5 - i * 0.01, 0.1, 34 - i * 0.15)
		await _wait(2)
	player.look = Vector2(PI + 0.1, -0.35)
	await _wait(60)
	_shoot("prints")
	player.look = Vector2(0.2, -0.08)
	print("group of %d" % main.horde.send_group())
	var middle := Vector3.ZERO
	var all := get_nodes_in_group("zombies")
	for zombie: Zombie in all:
		middle += zombie.global_position / all.size()
	var to := middle - player.global_position
	player.look = Vector2(atan2(-to.x, -to.z), -0.05)
	for i in 1500:
		await process_frame
	_shoot("group")
	main.weather.begins = main.clock.total() - 100.0
	main.weather.lasts = 1e6
	await _wait(500)
	_shoot("storm")
	var time := Time.get_ticks_msec()
	await _wait(120)
	print("blizzard: %.0f frames per second" % (120000.0 / (Time.get_ticks_msec() - time)))
	main.clock.hour = 21.0
	player._torch.visible = true
	await _wait(200)
	_shoot("storm_night")
	var house: Dictionary = main.plan.houses[2]
	main.town.stoves[2].left = 500.0
	player._torch.visible = false
	player.global_position = Vector3(house.at.x, 0.1, house.at.y)
	await _wait(200)
	_shoot("storm_inside")
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shoot(name: String) -> void:
	root.get_texture().get_image().save_png("res://shots/%s.png" % name)
