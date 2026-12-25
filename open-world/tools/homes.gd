extends SceneTree
## Furniture up close: a bed with someone in it, a burning stove, a kitchen, a
## shop. godot --path . -s res://tools/homes.gd

var main: Node3D
var near := Camera3D.new()


func _initialize() -> void:
	SaveGame.path = "user://test_homes.json"
	Settings.path = "user://test_homes_settings.json"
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
	main.hud.visible = false
	near.fov = 60.0
	root.add_child(near)
	var home: Node3D
	var shops := {}
	for house: Dictionary in main.plan.houses:
		var node: Node3D
		for one: Node3D in get_nodes_in_group("houses"):
			if one.global_position.distance_to(Vector3(house.at.x, 0, house.at.y)) < 0.5:
				node = one
		if node == null:
			continue
		if house.has("use"):
			shops[house.use] = node
		elif house.storeys == 1 and home == null:
			home = node
	main.clock.hour = 19.0
	var bed: Bed = home.find_children("*", "Bed", true, false)[0]
	var stove: Stove = home.find_children("*", "Stove", true, false)[0]
	main.player.global_position = home.to_global(Vector3(0, 0.1, 0))
	stove.left = 200.0
	await _wait(30)
	bed.use(main.player)
	await _wait(60)
	await _view("home_bed", home, bed.position + Vector3(-signf(bed.position.x) * 2.0, 1.1, 1.0), bed.position)
	main.player.global_position = home.to_global(Vector3(0, 0.1, 0))
	main.clock.hour = 20.0
	stove.left = 200.0
	await _view("home_stove", home, stove.position + Vector3(-signf(stove.position.x) * 2.6, 1.5, 1.2), stove.position + Vector3(0, 0.7, 0.6))
	main.clock.hour = 13.0
	var side := -signf(stove.position.x)
	await _view("home_kitchen", home, Vector3(side * 1.2, 1.6, 2.2), Vector3(side * 5.0, 0.9, 0.2))
	await _view("home_chest", home, Vector3(0.9, 1.5, -1.6), Vector3(0, 1.0, -5.0))
	for use: String in shops:
		main.player.global_position = shops[use].to_global(Vector3(3, 0.1, 1.5))
		await _view("shop_" + use, shops[use], Vector3(0.4, 1.7, 0.6), Vector3(0, 0.9, -5.0))
	if shops.has("police"):
		var safe := -signf((shops.police.find_children("*", "Stove", true, false)[0] as Node3D).position.x)
		await _view("shop_counter", shops.police, Vector3(safe * 0.6, 1.7, 0.4), Vector3(safe * 4.4, 0.7, 1.6))
	quit()


func _view(name: String, house: Node3D, from: Vector3, to: Vector3) -> void:
	near.look_at_from_position(house.to_global(from), house.to_global(to))
	for i in 40:
		near.make_current()
		await process_frame
	root.get_texture().get_image().save_png("res://shots/%s.png" % name)


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame
