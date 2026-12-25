extends SceneTree
## Close pictures of all people and animals.
## godot --path . -s res://tools/people.gd

var main: Node3D
var near := Camera3D.new()


func _initialize() -> void:
	SaveGame.path = "user://test_people.json"
	Settings.path = "user://test_people_settings.json"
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
	main.hud.visible = false
	var player: Player = main.player
	player.global_position = Vector3(0, 0.1, 40)
	near.fov = 40.0
	root.add_child(near)
	near.make_current()
	var looks: Array = [Figure.SURVIVOR] + Figure.DEAD + Figure.SORTS.values()
	for page in 3:
		var row: Array[Figure] = []
		for i in 4:
			var figure := Figure.new(looks[page * 4 + i])
			root.add_child(figure)
			figure.position = Vector3((i - 1.5) * 1.1, 0.02, 22)
			figure.rotation.y = PI + 0.25
			figure.show_moment(["Idle_Loop", "Walk_Loop"][page % 2] if page * 4 + i == 0 else ["Zombie_Idle_Loop", "Zombie_Walk_Fwd_Loop", "Zombie_Scratch"][page], 0.3)
			row.append(figure)
		near.position = Vector3(0, 1.35, 26.2)
		near.look_at(Vector3(0, 0.98, 22))
		await _wait(20)
		_take("people_%d" % (page + 1))
		near.position = Vector3(-0.55 if page else -1.65, 1.62, 23.3)
		near.look_at(Vector3(-0.55 if page else -1.65, 1.5, 22))
		await _wait(8)
		_take("face_%d" % (page + 1))
		for figure in row:
			figure.free()
	for kind in ["Wolf", "Deer"]:
		for i in 3:
			var beast := Beast.new(kind, Wolf._eyes() if kind == "Wolf" else null)
			root.add_child(beast)
			beast.position = Vector3((i - 1) * 1.7, 0.0, 22.0 if kind == "Wolf" else 20.0)
			beast.rotation.y = PI / 2 + 0.5
			beast.pose([[0.5, -0.5, -0.5, 0.5], [0.0, 0.0, 0.0, 0.0], [0.95, 0.95, -0.95, -0.95]][i], 1.0 if i == 1 and kind == "Wolf" else 0.0, 1.0 if i == 1 and kind == "Deer" else 0.0)
	near.position = Vector3(0, 1.3, 26.0)
	near.look_at(Vector3(0, 0.7, 21))
	await _wait(20)
	_take("beasts")
	quit()


func _take(name: String) -> void:
	root.get_texture().get_image().save_png("res://shots/%s.png" % name)


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame
