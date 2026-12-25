extends SceneTree
## Pictures of the backpack, a chest, and things that were put down.
## godot --path . -s res://tools/backpack.gd


func _initialize() -> void:
	SaveGame.path = "user://test_backpack.json"
	OldSelf.path = "user://test_backpack_old.json"
	Weather.calm = true
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	for i in 60:
		await process_frame
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	main.clock.hour = 11.0
	var player: Player = main.player
	player.global_position = Vector3(0, 0.1, 40)
	player.needs.clothes = 2
	player.gear = {"armor": true, "rucksack": true}
	player.bag.most = 24
	player.dress()
	player.bag.counts = {"beans": 2, "chocolate": 1, "bandage": 1, "axe": 1, "sledge": 1, "knife": 1, "torch": 2, "hammer": 1, "planks": 6, "nails": 17, "stone": 4, "cloth": 3, "wood": 2, "pistol": 1, "rounds": 7}
	player.wear = {"axe": 40}
	player.hold("axe")
	var screen: BagScreen = main.hud.bag_screen
	for page: Array in [["bag_a", "Survive"], ["bag_b", "Weapons"], ["bag_c", ""]]:
		var chest: Chest = null
		if page[1] == "":
			chest = Placing.make("chest")
			root.add_child(chest)
			chest.bag.counts = {"iron": 5, "planks": 8, "coat": 1, "radio": 1, "potato": 7}
		if page[0] == "bag_b":
			player.hold("knife")
			player.raise_torch(true)
		screen.open(true, chest)
		if page[1] != "":
			screen._show_kind(page[1])
		screen._pick(screen.slots[4])
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		for i in 25:
			await process_frame
		root.get_texture().get_image().save_png("res://shots/%s.png" % page[0])
		screen.open(false)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.hold("hammer")
	main.hud.build_menu.open(true)
	main.hud.build_menu._tell("gate")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for i in 25:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/build_menu.png")
	main.hud.build_menu.open(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.gear = {}
	player.needs.clothes = 0
	player.bag.counts = {}
	for piece in Wear.BASICS:
		player.take_off(piece)
	screen.open(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for i in 25:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/bag_bare.png")
	screen.open(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.bag.counts = {"beans": 1, "axe": 1, "hammer": 1, "pistol": 1, "bandage": 1, "nails": 9, "cloth": 1, "wood": 1, "shirt": 1, "hat": 1, "boots": 1}
	for id: String in ["shirt", "hat", "boots", "beans", "axe", "hammer", "pistol", "bandage", "nails", "cloth", "wood"]:
		player.put_down(id)
	player.look = Vector2(0, -0.75)
	for i in 30:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/put_down.png")
	quit()
