extends SceneTree
## Pictures of what people do in the running game: falling zombies, work and
## sleep. godot --path . -s res://tools/actions.gd

var main: Node3D
var player: Player


func _initialize() -> void:
	SaveGame.path = "user://test_actions.json"
	OldSelf.path = "user://test_actions_old.json"
	Rucksack.at_start = true
	Weather.calm = true
	main = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	await _wait(60)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	main.world.state(Vector2i.ZERO).grown = 99
	main.clock.hour = 11.0
	player = main.player
	player.health = 100000.0
	player.global_position = Vector3(0, 0.1, 26)
	player.look = Vector2(0.0, -0.2)
	var row: Array[Zombie] = []
	for i in 4:
		row.append(main.horde.add(Vector3(-2.4 + i * 1.6, 0, 22.4), i))
	await _wait(5)
	for i in 4: # one after another, to see every part of a fall
		row[3 - i].shove(player.global_position)
		await _wait(14)
	await _shoot("act_fall", 0)
	await _wait(120)
	await _shoot("act_rise", 0)
	for zombie in row:
		zombie.free()
	await _wait(10)
	main.horde.add(Vector3(0.4, 0, 23.9), 2)
	await _wait(38)
	await _shoot("act_claw", 0)
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	var tree: Dictionary = main.world.places[Vector2i.ZERO].trees_near(Vector3(8, 0, 21), 14.0)[0]
	player.global_position = Vector3(tree.at.x, 0.1, tree.at.y + 1.4)
	player.look = Vector2(0.0, -0.2)
	await _wait(20)
	player.hit()
	await _wait(24)
	await _shoot("act_chop", 0)
	player.global_position = Vector3(0, 0.1, 26)
	player.look = Vector2(0.6, -0.3)
	var bed := Planter.new()
	bed.player = player
	player.bag.counts = {"potato": 3}
	player.stand(bed, player.global_position + Basis(Vector3.UP, 0.6) * Vector3(0, -0.1, -1.3), 0.6)
	await _wait(20)
	Input.action_press("use")
	await _wait(130)
	await _shoot("act_plant", 0)
	Input.action_release("use")
	bed.free()
	var bunk := Bunk.new()
	player.stand(bunk, Vector3(0, 0, 24), 0.4)
	main.clock.hour = 21.0
	await _wait(10)
	player.sleeping = false
	player.hour = 22.0
	player.needs.warmth = 90.0
	player.lie_down(bunk.global_position + Vector3.UP * 0.42, bunk.global_rotation.y)
	main.set_process(false)
	main.clock.hour = 12.0
	await _wait(100)
	await _shoot("act_sleep", 0)
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shoot(name: String, frames: int) -> void:
	await _wait(frames)
	root.get_texture().get_image().save_png("res://shots/%s.png" % name)
