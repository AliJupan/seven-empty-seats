extends SceneTree
## Pictures of a hut of one's own, with a palisade, outside and inside.
## godot --path . -s res://tools/homestead.gd

var main: Node3D


func _initialize() -> void:
	SaveGame.path = "user://test_homestead.json"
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
	main.clock.hour = 10.0
	for x: float in [-1.0, 1.0]:
		_raise("gate" if x > 0 else "wall", Vector3(x, 0, 24))
		_raise("wall", Vector3(x, 0, 20))
		for z: float in [21.0, 23.0]:
			_raise("wall", Vector3(x * 2, 0, z), PI / 2)
			_raise("roof", Vector3(x, 0, z))
	for z: float in [25.0, 27.0]:
		_raise("wall", Vector3(-4, 0, z), PI / 2)
	_raise("wall", Vector3(-3, 0, 24)).left = 40
	main.world.homestead.walls.values()[-1]._show()
	player.stand(Bunk.new(), Vector3(-1.2, 0, 21.3), 0.0)
	var bed := Planter.new()
	bed.player = player
	bed.plants = 3
	bed.planted_at = -2000.0
	player.stand(bed, Vector3(-2.7, 0, 25.6), 0.0)
	var fire := Campfire.new()
	fire.player = player
	fire.left = 400.0
	player.stand(fire, Vector3(0.9, 0, 21.0), 0.0)
	await _view("hut", Vector3(3.5, 0.1, 31), Vector2(0.35, -0.12))
	await _view("inside", Vector3(0.6, 0.1, 23.2), Vector2(0.5, -0.3))
	await _view("planter", Vector3(-0.4, 0.1, 27.4), Vector2(0.9, -0.35))
	player.bag.counts = {"hammer": 1, "planks": 12, "nails": 8}
	player.hold("hammer")
	player.start_placing("wall", true)
	await _view("placing", Vector3(-2.6, 0.1, 30.5), Vector2(0.0, -0.3))
	player.stop_placing()
	# Stronger: slits, iron, an alarm and a lamp
	for wall: Wall in main.world.homestead.walls.values():
		if wall.kind == "wall" and absf(wall.position.z - 24) < 0.1 and wall.position.x < -2:
			main.world.homestead.tear_down(wall)
	await _wait(3)
	_raise("slit", Vector3(-3, 0, 24))
	for wall: Wall in main.world.homestead.walls.values():
		if wall.kind == "gate":
			wall._set_plate(120)
	player.stand(Lure.new(), Vector3(4.2, 0, 26.0), 0.3)
	var lamp := Lamp.new()
	lamp.player = player
	lamp.left = 900.0
	player.stand(lamp, Vector3(2.9, 0, 25.2), 0.0)
	var window: Opening = main.town.openings[0].filter(func(o: Opening) -> bool: return o.is_window)[0]
	window._set_boards(2)
	window._set_plate(120)
	await _view("defenses", Vector3(1.5, 0.1, 31), Vector2(0.1, -0.12))
	var at := window.global_transform * Vector3(0.3, 0.1, -2.2)
	var to := window.global_position - at
	await _view("iron", at, Vector2(atan2(-to.x, -to.z), -0.1))
	main.clock.hour = 21.0
	main.world.homestead.walls.values().filter(func(w: Wall) -> bool: return w.kind == "gate")[0].door.use(player)
	await _view("evening", Vector3(3.5, 0.1, 30), Vector2(0.35, -0.12))
	quit()


func _raise(id: String, at: Vector3, turn := 0.0) -> Node3D:
	var place := Homestead.slot(id, at, turn)
	var thing := Placing.make(id)
	if thing is Wall:
		thing.complete()
	main.player.stand(thing, place.origin, place.basis.get_euler().y)
	return thing


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _view(name: String, at: Vector3, look: Vector2) -> void:
	main.player.global_position = at
	main.player.look = look
	await _wait(80)
	root.get_texture().get_image().save_png("res://shots/%s.png" % name)
