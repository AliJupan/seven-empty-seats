extends SceneTree
## Pictures of a horde night, the plane, the crate and the map.
## godot --path . -s res://tools/events.gd

var main: Node3D


func _initialize() -> void:
	SaveGame.path = "user://test_events.json"
	Settings.path = "user://test_events_settings.json"
	main = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	await _wait(10)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var player: Player = main.player
	var events: Events = main.events
	main.weather.begins = 1e9
	main.horde.next_group = 1e9
	events.next_drop = 1e9
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	main.world.state(Vector2i.ZERO).grown = 9999
	main.clock.day = 7
	main.clock.hour = 19.05
	events.told = 2
	events.from = 0.0
	player.look = Vector2(0.0, -0.1)
	await _wait(60)
	main.clock.hour = 16.0 # so that one sees something
	var time := 0.0
	while time < 9.0:
		await process_frame
		time += 1.0 / 60
	for zombie in events.those():
		zombie.global_position.z += 45.0
	await _shoot("horde")
	print("horde of ", events.those().size())
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	events.told = 0
	events.night = 999
	main.clock.day = 8
	main.clock.hour = 9.0
	events.next_drop = main.clock.total()
	await _wait(5)
	events.drop.at = [70.0, 0.0, -230.0]
	events.drop.time = main.clock.total()
	player.look = Vector2(atan2(-70.0, 230.0), 0.24)
	var plane: SupplyPlane = null
	while plane == null:
		await process_frame
		for node in events.get_children():
			if node is SupplyPlane:
				plane = node
	while (plane.global_position - player.global_position).dot(plane._way) < 150.0:
		await process_frame
	await _shoot("plane")
	while plane._chute == null or plane._chute.global_position.y > 55.0:
		await process_frame
	await _shoot("chute")
	var tile: Vector2i = events.drop_tile()
	var open: Vector2 = Events.open_spot(main.world.plan_of(tile), 3)
	var goal := Vector3(open.x, 0, open.y)
	events.crate.global_position = goal
	player.global_position = goal + Vector3(0.8, 0.1, 3.5)
	player.look = Vector2(0.15, -0.1)
	main.world.settle(player.global_position)
	await _wait(120)
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	await _shoot("supplies")
	main.hud.map.visible = true
	await _shoot("map_supplies")
	main.hud.map.visible = false
	main.clock.day = 12
	events.night = 14
	main.weather.begins = main.clock.total() + 300.0
	player.bag.counts = {"radio": 1, "old_radio": 1, "battery": 2, "nails": 9, "beans": 2, "planks": 8, "cloth": 4, "wood": 3}
	main.radio.listen()
	await _wait(80)
	await _shoot("radio")
	main.hud.bag_screen.open(true)
	await _shoot("backpack")
	main.hud.bag_screen.open(false)
	player.injuries.dirty = 120.0
	player.injuries.leg = 300.0
	player.injuries.cold = 50.0
	player.injuries.frost = true
	await _shoot("wounds")
	main.hud.show_pause(true)
	await _shoot("pause")
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shoot(name: String) -> void:
	await _wait(6)
	root.get_texture().get_image().save_png("res://shots/%s.png" % name)
