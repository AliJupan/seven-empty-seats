extends SceneTree
## Pictures of wolves: circling, crouching, and held off by a torch.
## godot --path . -s res://tools/wolves.gd

var main: Node3D


func _initialize() -> void:
	SaveGame.path = "user://test_wolves.json"
	Settings.path = "user://test_wolves_settings.json"
	Weather.calm = true
	main = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	await _wait(10)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var player: Player = main.player
	main.clock.day = 3
	main.clock.hour = 14.0
	var forest := Vector2i.ZERO
	for x in range(-4, 5):
		for y in range(-4, 5):
			if main.world.kind_of(Vector2i(x, y)) == "forest" and (forest == Vector2i.ZERO or Vector2i(x, y).length_squared() < forest.length_squared()):
				forest = Vector2i(x, y)
	var spot := OpenWorld.middle_of(forest)
	player.global_position = spot + Vector3(0, 0.1, 0)
	main.world.settle(player.global_position)
	for i in 400:
		var at := spot + Vector3(fmod(i * 37.0, 160.0) - 80.0, 0.1, fmod(i * 53.0, 160.0) - 80.0)
		if main.world.home_at(at).is_empty() and main.world.places[forest].trees_near(at, 6.0).is_empty() and main.world.is_free(at):
			spot = at
			break
	player.global_position = spot
	await _wait(200)
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	for animal in get_nodes_in_group("animals"):
		animal.free()
	main.horde.packs.clear()
	var pack: Pack = main.horde.add_pack(spot + Vector3(0, 0, -30), 5, forest)
	await _wait(60)
	pack.radius = 9.0
	await _wait(150)
	player.look = Vector2(0.0, -0.12)
	await _shoot("wolves_circle")
	for wolf in pack.wolves:
		wolf.set_physics_process(false)
	var one := pack.wolves[0]
	one.global_position = spot + Vector3(0.9, 0, -2.6)
	one.act = Wolf.Act.CROUCH
	one.rotation.y = PI + 0.35
	one._bent = 1.0
	one._speed = 0.0
	one._move_legs(0.01)
	pack.wolves[1].global_position = spot + Vector3(-1.6, 0, -4.5)
	pack.wolves[1].rotation.y = PI / 2 + 0.3
	pack.wolves[1]._speed = 5.0
	pack.wolves[1]._move_legs(0.1)
	await _shoot("wolves_near")
	for wolf in pack.wolves:
		wolf.set_physics_process(true)
	main.clock.hour = 21.0
	player.bag.add("torch")
	player.hold("torch")
	pack.radius = 9.0
	await _wait(200)
	await _shoot("wolves_torch")
	print("mode ", pack.mode, ", health ", player.health)
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shoot(name: String) -> void:
	await _wait(15)
	root.get_texture().get_image().save_png("res://shots/%s.png" % name)
