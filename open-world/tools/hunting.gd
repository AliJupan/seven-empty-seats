extends SceneTree
## Goes fishing, hunting and trapping with the real keys, and takes pictures.
## godot --path . -s res://tools/hunting.gd

var main: Node3D


func _initialize() -> void:
	SaveGame.path = "user://test_hunting.json"
	Rucksack.at_start = true
	Weather.calm = true
	main = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	await _wait(10)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var player: Player = main.player
	main.clock.hour = 10.0
	var lake := _find("lake")
	await _go(OpenWorld.middle_of(lake) + Vector3(0, 0.1, 0))
	var hole: FishHole = main.world.places[lake].holes[1]
	var out := (OpenWorld.middle_of(lake) - hole.global_position).normalized()
	player.global_position = hole.global_position + out * 1.3 + Vector3.UP * 0.1
	player.look = Vector2(atan2(out.x, out.z), -0.3)
	await _wait(30)
	print("at the hole without a rod: ", _prompt())
	player.bag.counts = {"rod": 1, "snare": 1, "pistol": 1, "rounds": 6}
	for i in 4:
		Input.action_press("use")
		await _wait(300)
		if i == 0:
			await _shoot("fishing")
		await _wait(2100)
		Input.action_release("use")
		await _wait(20)
	print("fish after holding E four times: ", player.bag.count("fish"))
	var forest := _find("forest")
	await _go(OpenWorld.middle_of(forest) + Vector3(12, 0.1, 12))
	var there: Array = get_nodes_in_group("animals").filter(func(a: Animal) -> bool: return a.home == forest)
	print("animals in the forest: ", there.map(func(a: Animal) -> String: return a.kind))
	player.look.y = -0.5
	player.consume("snare")
	await _wait(30)
	await _shoot("snare_placing")
	player.placing.finish()
	player.stop_placing()
	await _wait(20)
	print("the snare: ", _prompt())
	var snare: Snare = get_nodes_in_group("snares")[0]
	snare.ready_at = 0.0
	player.look.y = -0.35
	await _wait(30)
	await _shoot("snare")
	var deer: Animal = there.filter(func(a: Animal) -> bool: return a.kind == "deer")[0]
	var hare: Animal = there.filter(func(a: Animal) -> bool: return a.kind == "hare")[0]
	deer.set_physics_process(false)
	hare.set_physics_process(false)
	deer.global_position = player.global_position + Vector3(0.8, 0, -7)
	deer.rotation.y = 1.0
	hare.global_position = player.global_position + Vector3(-0.8, 0, -4)
	player.look = Vector2(0, -0.12)
	player.hold("pistol")
	await _shoot("animals")
	var to: Vector3 = deer.global_position + Vector3.UP * 0.9 - player.camera.global_position
	player.look = Vector2(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))
	await _wait(60)
	player.hit()
	await _wait(60)
	print("the deer is down: ", deer.state == Animal.State.DEAD)
	player.global_position = deer.global_position + Vector3(0, 0.1, 1.2)
	await _wait(30)
	await _shoot("deer")
	Input.action_press("use")
	await _wait(400)
	Input.action_release("use")
	print("meat: ", player.bag.count("meat"))
	quit()


func _prompt() -> String:
	var thing: Node3D = main.player.thing_in_reach()
	return thing.prompt(main.player) if thing else "nothing"


func _go(at: Vector3) -> void:
	main.player.global_position = at
	await _wait(260)
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	for tile: Vector2i in main.world.grids:
		main.world.state(tile).grown = 99
	main.player.health = 100.0


func _find(kind: String) -> Vector2i:
	for ring in range(1, 12):
		for x in range(-ring, ring + 1):
			for y in range(-ring, ring + 1):
				if main.world.kind_of(Vector2i(x, y)) == kind:
					return Vector2i(x, y)
	return Vector2i.ZERO


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shoot(name: String) -> void:
	await _wait(20)
	root.get_texture().get_image().save_png("res://shots/%s.png" % name)
