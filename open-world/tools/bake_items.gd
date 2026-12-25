extends SceneTree
## Works out the things made in code (ItemShapes.BAKED) and saves them in
## assets/items, without their paints, which the game makes itself.
## Run it after a change to tool_models.gd, goods_models.gd, gear_models.gd or solids.gd:
## godot --headless --path . -s res://tools/bake_items.gd (then bake_icons.gd)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/items"))
	var only := OS.get_cmdline_user_args()
	for id in ItemShapes.BAKED:
		if not only.is_empty() and id not in only:
			continue
		var from := ItemShapes.drawn(id)
		var out := ArrayMesh.new()
		var paints := []
		for i in from.get_surface_count():
			var tool := SurfaceTool.new()
			tool.create_from(from, i)
			tool.index() # corners that are the same only once
			tool.optimize_indices_for_cache()
			tool.commit(out)
			paints.append(Paints.recipes[from.surface_get_material(i)])
			out.surface_set_material(i, null)
		out.set_meta("paints", paints)
		if ResourceSaver.save(out, "res://assets/items/%s.res" % id, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error("could not save " + id)
	print("saved ", ItemShapes.BAKED.size() if only.is_empty() else only.size())
	quit()
