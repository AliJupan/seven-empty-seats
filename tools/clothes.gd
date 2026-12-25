extends SceneTree
## Pictures of what the survivor can wear, from the front and from behind.
## With the word more behind it, of what is worn over the first clothes.
## godot --path . -s res://tools/clothes.gd

const LOOKS := [[0, [], []], [0, [], ["hat"]], [0, [], ["hat", "shirt"]], [0, [], ["jeans"]], [0, [], ["boots", "hat"]], [0, [], ["hat", "shirt", "jeans", "boots"]], [1, [], ["shirt", "jeans", "hat"]], [2, ["armor"], ["hat"]]]
const MORE := [[1, [], []], [2, [], []], [3, [], []], [1, ["armor"], []], [2, ["coat"], []], [3, ["coat", "armor", "pack"], []], [2, ["pack"], []], [0, ["coat"], ["hat", "shirt", "jeans", "boots"]]]


func _initialize() -> void:
	SaveGame.path = "user://test_clothes.json"
	Weather.calm = true
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	for i in 60:
		await process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	main.clock.hour = 11.0
	main.hud.visible = false
	main.player.global_position = Vector3(0, 0.1, 50)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 24
	var row: Array[Figure] = []
	var looks: Array = MORE if "more" in OS.get_cmdline_user_args() else LOOKS
	for i in looks.size():
		var gear := {}
		for id: String in looks[i][1]:
			gear[id] = true
		var figure := Figure.new()
		root.add_child(figure)
		var lacks: Array[String] = []
		lacks.assign(looks[i][2])
		figure.dress(Wear.pieces(Wear.LAYERS.slice(0, looks[i][0]), gear), gear.has("pack"), lacks)
		figure.carry_pack(lacks.size() < 3)
		row.append(figure)
	for page: Array in [["wear_front", PI + 0.35, "Idle_Loop", 0.0, 0], ["wear_back", 0.4, "Walk_Loop", 0.2, 0], ["wear_near", PI + 0.3, "Idle_Loop", 0.0, 1], ["wear_run", PI * 0.6, "Jog_Fwd_Loop", 0.3, 0]]:
		for i in row.size():
			row[i].position = Vector3((i - 3.5) * 1.0, 0.02, 22)
			row[i].rotation.y = page[1]
			row[i].show_moment(page[2], page[3] + i * 0.1 if page[2] == "Jog_Fwd_Loop" else page[3])
		camera.look_at_from_position(Vector3(0, 1.4, 32.2) if page[4] == 0 else Vector3(-1.2, 1.5, 27.6), Vector3(0, 0.95, 22) if page[4] == 0 else Vector3(-1.2, 1.15, 22))
		camera.make_current()
		for i in 15:
			await process_frame
		root.get_texture().get_image().save_png("res://shots/%s.png" % page[0])
	quit()
