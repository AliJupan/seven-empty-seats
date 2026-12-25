extends SceneTree
## Pictures of how every weapon is held: standing, running, and at the moment
## a blow lands. godot --path . --resolution 1600x500 -s res://tools/weapons.gd


func _initialize() -> void:
	SaveGame.path = "user://test_weapons.json"
	Rucksack.at_start = true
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
	main.player.global_position = Vector3(30, 0.1, 40)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 10
	var ids: Array = Config.WEAPONS.keys()
	var row: Array[Figure] = []
	for i in ids.size():
		var figure := Figure.new()
		root.add_child(figure)
		figure.position = Vector3((i % 6 - 2.5) * 1.45, 0.02, 22 + i / 6 * 30)
		figure.rotation.y = PI * 0.78
		figure.hold(ids[i])
		if i in [1, 3]:
			figure.hold_left("torch")
		row.append(figure)
	for page: Array in [["weapons_stand", 0.0], ["weapons_run", 5.5], ["weapons_hit", 0.0]]:
		for k in 40:
			for figure in row:
				figure.animate(page[1], false, true, 1.0 / 60)
		if page[0] == "weapons_hit":
			for i in ids.size():
				if Config.WEAPONS[ids[i]].has("lands"):
					row[i].strike(Config.WEAPONS[ids[i]].lands, ids[i])
				else:
					row[i].aim()
				for k in int(Config.WEAPONS[ids[i]].get("lands", 0.3) * 60) + 1:
					row[i].animate(0.0, false, true, 1.0 / 60)
		for half in 2:
			camera.look_at_from_position(Vector3(0, 1.7, 36.5 + half * 30), Vector3(0, 1.0, 22 + half * 30))
			camera.make_current()
			for i in 12:
				await process_frame
			root.get_texture().get_image().save_png("res://shots/%s_%d.png" % [page[0], half])
	quit()
