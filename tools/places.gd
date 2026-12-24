extends SceneTree
## Pictures of shops, an upper floor, weapons and the map.
## godot --path . -s res://tools/places.gd

var main: Node3D


func _initialize() -> void:
	SaveGame.path = "user://test_places.json"
	Weather.calm = true
	main = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	await _wait(10)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	main.world.state(Vector2i.ZERO).grown = 99
	var player: Player = main.player
	main.clock.hour = 12.0
	player.bag.most = 40
	for id: String in ["axe", "spear", "pistol", "rounds", "rounds"]:
		player.bag.add(id)
	var upper := false
	for i: int in main.plan.houses.size():
		var house: Dictionary = main.plan.houses[i]
		var middle := Vector3(house.at.x, 0.1, house.at.y)
		var out := Basis(Vector3.UP, house.turn) * Vector3(0, 0, 1)
		if house.has("use"):
			player.hold({"market": "axe", "police": "pistol", "pharmacy": "spear"}[house.use])
			player.global_position = middle + out * (house.size.y / 2 + 7.0)
			player.look = Vector2(house.turn, -0.05)
			await _shoot(house.use + "_out")
			player.global_position = middle + out * 2.6
			player.look = Vector2(house.turn, -0.15)
			player._torch.visible = true
			await _shoot(house.use + "_in")
			player._torch.visible = false
		elif house.storeys == 2 and not upper:
			upper = true
			player.hold("crowbar")
			var stairs: Stairs = main.town.stairs[i]
			var up := (stairs.head - stairs.foot) * Vector3(1, 0, 1)
			player.global_position = stairs.foot + out * 2.6 + up * 0.35
			player.look = Vector2(house.turn, 0.05)
			await _shoot("stairs")
			player.global_position = stairs.first + up * 0.4 + Vector3.UP * 1.7
			player.look = Vector2(atan2(-up.x, -up.z), 0.1)
			await _shoot("on_stairs")
			player.global_position = middle + Vector3.UP * 3.05 + out * 1.6
			player.look = Vector2(house.turn, -0.3)
			await _shoot("upstairs")
	player.hold("pistol")
	player.global_position = Vector3(0, 0.1, 22)
	player.look = Vector2(0.1, -0.05)
	main.horde.add(Vector3(-1.0, 0, 8)).hear(player.global_position, INF)
	await _wait(60)
	player.hit()
	await _wait(3)
	root.get_texture().get_image().save_png("res://shots/shot.png")
	main.hud.map.visible = true
	await _shoot("map")
	main.hud.map.visible = false
	var tile := _find_sawmill()
	player.hold("axe")
	player.global_position = OpenWorld.middle_of(tile)
	await _wait(200)
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	var mill: Dictionary = main.world.plan_of(tile).houses[0]
	var out := Basis(Vector3.UP, mill.turn) * Vector3(0, 0, 1)
	player.global_position = Vector3(mill.at.x, 0.1, mill.at.y) + out * 12
	player.look = Vector2(mill.turn, -0.05)
	await _shoot("sawmill")
	quit()


func _find_sawmill() -> Vector2i:
	for ring in range(1, 14):
		for x in range(-ring, ring + 1):
			for y in range(-ring, ring + 1):
				var tile := Vector2i(x, y)
				if main.world.kind_of(tile) == "forest" and main.world.plan_of(tile).houses.any(func(h: Dictionary) -> bool: return h.has("use")):
					return tile
	return Vector2i.ZERO


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shoot(name: String) -> void:
	await _wait(70)
	root.get_texture().get_image().save_png("res://shots/%s.png" % name)
