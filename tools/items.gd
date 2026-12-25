extends SceneTree
## Pictures of things from the backpack up close, in the light of a gray day,
## and how many triangles each has and how long it takes to make. It needs a window.
## godot --path . -s res://tools/items.gd -- knife bread wheel

const SIZE := 480
const COLUMNS := 4


func _initialize() -> void:
	SaveGame.path = "user://test_items.json"
	var ids: Array = OS.get_cmdline_user_args()
	if ids.is_empty():
		ids = Items.ALL.keys().filter(func(id: String) -> bool: return not (Recipes.ALL.has(id) and Recipes.is_built(id)))
	var sheet := Image.create(COLUMNS * SIZE, ceili(ids.size() / float(COLUMNS)) * SIZE, false, Image.FORMAT_RGBA8)
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.background_mode = Environment.BG_COLOR
	surroundings.environment.background_color = Color(0.3, 0.33, 0.37)
	surroundings.environment.sky = Sky.new()
	surroundings.environment.sky.sky_material = ProceduralSkyMaterial.new()
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	surroundings.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	surroundings.environment.ambient_light_energy = 0.8
	surroundings.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	view.add_child(surroundings)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 12.0
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	for i in ids.size():
		var id: String = ids[i]
		var began := Time.get_ticks_usec()
		var mesh := ItemShapes.of(id)
		var took := (Time.get_ticks_usec() - began) / 1000.0
		var node := MeshInstance3D.new()
		node.mesh = mesh
		view.add_child(node)
		node.basis = ItemPose.of(id)
		var corners := mesh.get_faces()
		var box := AABB(node.basis * corners[0], Vector3.ZERO)
		for corner in corners:
			box = box.expand(node.basis * corner)
		var middle := box.get_center()
		camera.position = Vector3(middle.x, middle.y, middle.z + 5)
		camera.size = maxf(box.size.x, box.size.y) * 1.1
		for k in 4:
			await process_frame
		var picture := view.get_texture().get_image()
		picture.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(picture, Rect2i(0, 0, SIZE, SIZE), Vector2i(i % COLUMNS, i / COLUMNS) * SIZE)
		print("%-10s %6d triangles %6.1f ms  %d surfaces  %s" % [id, corners.size() / 3, took, mesh.get_surface_count(), mesh.get_aabb()])
		node.free()
	sheet.save_png("res://shots/items.png")
	quit()
