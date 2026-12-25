extends SceneTree
## Pictures of felling, breaking rocks and stripping a car.
## godot --path . -s res://tools/gathering.gd

var main: Node3D


func _initialize() -> void:
	SaveGame.path = "user://test_gathering.json"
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
	var player: Player = main.player
	main.clock.hour = 11.0
	player.bag.counts = {"axe": 1}
	player.hold("axe")
	var trees: Array = main.town.plan.trees.filter(func(t: Dictionary) -> bool: return t.height > 7 and main.town.trees_near(Vector3(t.at.x, 0, t.at.y), 5.0).size() == 1)
	var tree: Dictionary = trees[0]
	player.global_position = Vector3(tree.at.x - 0.4, 0.1, tree.at.y + 1.2)
	player.look = Vector2(-0.3, -0.1)
	await _shoot("tree")
	main.town.chop(tree, 100.0, player.global_position)
	player._timber(tree, Vector3(tree.at.x, 0, tree.at.y))
	await _wait(150)
	root.get_texture().get_image().save_png("res://shots/falling.png")
	player.look.y = -0.35
	await _wait(200)
	await _shoot("felled")
	player.hold("crowbar")
	for kind: String in ["rock", "car", "stall", "table"]:
		var thing: Breakable = get_nodes_in_group("breakables").filter(func(b: Breakable) -> bool: return b.kind == kind and (kind != "rock" or b.iron))[1]
		var side := thing.global_basis.x * (thing.half.x + 0.8) + thing.global_basis.z * 0.3
		if kind == "table":
			side = thing.global_basis.x * -signf(thing.position.x) * 1.5
		player.global_position = thing.global_position + side + Vector3.UP * 0.1
		player.look = Vector2(atan2(side.x, side.z), -0.3)
		await _shoot(kind)
		if kind == "car":
			thing.place.take_apart(thing)
			await _shoot("stripped")
	var clearing: Dictionary = trees[-1]
	player.global_position = Vector3(clearing.at.x + 3.0, 0.1, clearing.at.y)
	player.look = Vector2(0.4, -0.3)
	player.bag.counts = {"hammer": 1, "stone": 4, "wood": 1}
	main.clock.hour = 20.0
	player.hold("hammer")
	player.start_placing("campfire", true)
	await _shoot("fire_placing")
	player.placing.finish()
	player.stop_placing()
	player.needs.warmth = 50.0
	await _shoot("campfire")
	main.hud.bag_screen.open(true)
	await _shoot("recipes")
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shoot(name: String) -> void:
	await _wait(70)
	root.get_texture().get_image().save_png("res://shots/%s.png" % name)
