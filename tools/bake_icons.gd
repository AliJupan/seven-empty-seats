extends SceneTree
## Takes a picture of every item for the backpack and puts them all on one
## sheet, assets/icons.res. It needs a window.
## godot --path . -s res://tools/bake_icons.gd

const SIZE := 160
const COLUMNS := 10
## How they are turned, for those that look better from another side
const TURNS := {"axe": 1, "crowbar": 1, "pistol": 2, "pick": 1, "spear": 1, "torch": 1, "bow": 1, "hammer": 1, "knife": 1, "machete": 1, "bat": 1, "sledge": 1, "arrow": 3, "rod": 3, "planks": 3, "splint": 3, "pack": 4, "rucksack": 4, "wall": 5, "slit": 5, "gate": 5, "door": 5, "snare": 5, "hat": 6, "shirt": 6, "jeans": 6, "boots": 6}


func _initialize() -> void:
	SaveGame.path = "user://test_icons.json"
	var ids: Array = Items.ALL.keys()
	var sheet := Image.create(COLUMNS * SIZE, ceili(ids.size() / float(COLUMNS)) * SIZE, false, Image.FORMAT_RGBA8)
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE) * 3
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.background_mode = Environment.BG_COLOR
	surroundings.environment.background_color = Color(0, 0, 0, 0)
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color(0.75, 0.82, 0.95)
	surroundings.environment.ambient_light_energy = 0.75
	surroundings.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	view.add_child(surroundings)
	for one: Array in [[Vector3(-0.9, 0.6, 0), 2.1, Color(1.0, 0.95, 0.86)], [Vector3(-0.3, -2.3, 0), 1.0, Color(0.7, 0.82, 1.0)]]:
		var sun := DirectionalLight3D.new()
		sun.rotation = one[0]
		sun.light_energy = one[1]
		sun.light_color = one[2]
		view.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(0, 0, 10)
	view.add_child(camera)
	for i in ids.size():
		var id: String = ids[i]
		var holder := Node3D.new()
		view.add_child(holder)
		if Recipes.ALL.has(id) and Recipes.is_built(id) and id != "door":
			var thing := Placing.make(id)
			for node in thing.find_children("*", "", true, false):
				if node is Light3D or node is CPUParticles3D or node is Label3D:
					node.free()
			thing.set_script(null)
			holder.add_child(thing)
			thing.position = Vector3.ZERO
			thing.rotation = Vector3.ZERO
		else:
			var node := MeshInstance3D.new()
			node.mesh = ItemShapes.of(id)
			holder.add_child(node)
		var turn := Basis(Vector3.RIGHT, 0.6) * Basis(Vector3.UP, -0.65)
		match TURNS.get(id, 0):
			1: turn = Basis(Vector3.BACK, -PI / 4) * Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.BACK, PI / 2)
			2: turn = Basis(Vector3.BACK, 0.25) * Basis(Vector3.UP, PI / 2)
			3: turn = Basis(Vector3.BACK, -PI / 4) * Basis(Vector3.RIGHT, 1.15)
			4: turn = Basis(Vector3.RIGHT, 0.2) * Basis(Vector3.UP, 0.5)
			6: turn = Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.UP, PI + 0.35)
			5: turn = Basis(Vector3.RIGHT, 0.2) * Basis(Vector3.UP, -0.5)
		holder.basis = turn
		await process_frame
		var box := AABB()
		var first := true
		for node: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
			if not node.visible or node.mesh == null:
				continue
			var corners := node.mesh.get_faces()
			for n in range(0, corners.size(), maxi(1, corners.size() / 20000)):
				var at := node.global_transform * corners[n]
				box = AABB(at, Vector3.ZERO) if first else box.expand(at)
				first = false
		var middle := box.get_center()
		camera.position = Vector3(middle.x, middle.y, middle.z + 10)
		camera.size = maxf(box.size.x, box.size.y) * 1.14
		for k in 4:
			await process_frame
		var picture := view.get_texture().get_image()
		picture.convert(Image.FORMAT_RGBA8)
		picture.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(picture, Rect2i(0, 0, SIZE, SIZE), Vector2i(i % COLUMNS, i / COLUMNS) * SIZE)
		holder.free()
	sheet.save_png("res://shots/icons.png")
	sheet.generate_mipmaps()
	var out := ImageTexture.create_from_image(sheet)
	out.set_meta("ids", ids)
	print("saved ", ResourceSaver.save(out, "res://assets/icons.res", ResourceSaver.FLAG_COMPRESS))
	quit()
