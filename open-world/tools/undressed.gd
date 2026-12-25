extends SceneTree
## The survivor up close in ever fewer clothes, from all sides.
## godot --path . --resolution 1600x900 -s res://tools/undressed.gd

const LACKS := [[], ["shirt"], ["jeans", "boots"], ["hat", "shirt", "jeans", "boots"]]


func _initialize() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.45, 0.48, 0.52)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	world.environment.ambient_light_energy = 0.6
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.7, 0)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.05
	var row: Array[Figure] = []
	for i in 4:
		var figure := Figure.new()
		stage.add_child(figure)
		figure.position.x = (i - 1.5) * 0.95
		figure.carry_pack(false)
		var lacks: Array[String] = []
		lacks.assign(LACKS[i])
		figure.dress([] as Array[String], false, lacks)
		row.append(figure)
	for page: Array in [["front", PI, 0.0], ["back", 0.25, 0.0], ["side", PI * 0.6, 0.0], ["run", PI * 0.75, 5.5]]:
		for figure in row:
			figure.rotation.y = page[1]
			for k in 47:
				figure.animate(page[2], false, true, 1.0 / 60)
		camera.look_at_from_position(Vector3(0, 0.95, 6), Vector3(0, 0.95, 0))
		camera.make_current()
		for i in 8:
			await process_frame
		root.get_texture().get_image().save_png("res://shots/undressed_%s.png" % page[0])
	row[3].rotation.y = PI * 1.15
	for k in 60:
		row[3].animate(0.0, false, true, 1.0 / 60)
	for near: Array in [["head", 0.42, 1.6], ["trunk", 0.95, 1.25]]:
		camera.size = near[1]
		camera.look_at_from_position(Vector3(row[3].position.x, near[2], 4), Vector3(row[3].position.x, near[2], 0))
		for i in 6:
			await process_frame
		root.get_texture().get_image().save_png("res://shots/undressed_%s.png" % near[0])
	quit()
