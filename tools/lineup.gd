extends SceneTree
## Pictures of everyone: the survivor, all sorts of zombies, one in the snow,
## and a deer. godot --path . -s res://tools/lineup.gd

var main: Node3D


func _initialize() -> void:
	SaveGame.path = "user://test_lineup.json"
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
	player.global_position = Vector3(0, 0.1, 26)
	player.look = Vector2(0, -0.1)
	var sorts := ["plain", "runner", "screamer", "climber", "brute", "plain"]
	for i in sorts.size():
		var zombie: Zombie = main.horde.add(Vector3((i - 2.5) * 1.05, 0, 22), i % 5, sorts[i])
		zombie.set_physics_process(false)
		zombie.figure.rotation.y = PI
	await _shoot("lineup")
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	var lurker: Zombie = main.horde.add(Vector3(8.5, 0, 21), -1, "lurker")
	lurker._turn = 0.6
	player.global_position = Vector3(8, 0.1, 25)
	await _shoot("lurker")
	player.look = Vector2(0, -0.05)
	player.figure.rotation.y = PI * 0.8
	main.player.set_physics_process(false)
	await _shoot("survivor")
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shoot(name: String) -> void:
	await _wait(70)
	root.get_texture().get_image().save_png("res://shots/%s.png" % name)
