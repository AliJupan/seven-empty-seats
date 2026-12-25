extends SceneTree
## Pictures of the bow, of arrows on the ground and of a silent attack.
## godot --path . -s res://tools/quiet.gd

var main: Node3D


func _initialize() -> void:
	SaveGame.path = "user://test_quiet.json"
	Rucksack.at_start = true
	Weather.calm = true
	main = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	await _wait(200)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	main.world.state(Vector2i.ZERO).grown = 99
	main.clock.hour = 11.0
	var player: Player = main.player
	player.bag.counts = {"bow": 1, "arrow": 9}
	player.hold("bow")
	player.global_position = Vector3(0, 0.1, 24)
	player.look = Vector2(0, -0.03)
	var guest: Zombie = main.horde.add(Vector3(0.6, 0, 13))
	guest._change = 1000.0
	player.stand(Pile.new({"arrow": 4}), Vector3(1.4, 0, 21.0), 0.4)
	await _wait(60)
	player.hit()
	await _wait(28)
	_take("bow")
	await _wait(200)
	var near := Camera3D.new()
	near.fov = 45.0
	root.add_child(near)
	near.global_position = player.global_position + Vector3(2.3, 1.5, -1.6)
	near.look_at(player.global_position + Vector3(0, 1.15, -0.2))
	near.make_current()
	player.hit()
	await _wait(50)
	_take("bow_near")
	player.camera.make_current()
	guest.free()
	player.hold("crowbar")
	guest = main.horde.add(player.global_position + Vector3(0, 0, -1.8))
	guest._turn = 0.0
	guest._change = 1000.0
	Input.action_press("sneak")
	await _wait(40)
	_take("silent")
	quit()


func _take(name: String) -> void:
	root.get_texture().get_image().save_png("res://shots/%s.png" % name)


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame
