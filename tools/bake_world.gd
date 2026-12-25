extends SceneTree
## Turns the models of Poly Haven in packs/polyhaven into assets/models: fewer
## corners, simpler ones for far away, and small textures.
## godot --headless --path . -s res://tools/bake_world.gd

# name: [folder, parts to leave out, most triangles, size of the textures, how it is turned and scaled]
const AHEAD := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)) # what points up points ahead
const ALONG := Basis(Vector3(0, -1, 0), Vector3(0, 0, -1), Vector3(1, 0, 0)) # a barrel along the arm


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/models"))
	_bake("crowbar", "crowbar_01", [], 2300, 512, Transform3D(AHEAD * 1.3, Vector3(0, -0.07, -0.27)))
	_bake("axe", "wooden_axe_03", [], 3000, 512, Transform3D(AHEAD * 1.3, Vector3(0, -0.07, -0.2)))
	_bake("pistol", "service_pistol", ["_b", "empty", "bullet"], 5000, 512, Transform3D(ALONG * 1.15, Vector3(0, -0.13, 0.0)))
	_bake("rock_a", "rock_07", [], 3000, 1024, Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO))
	_bake("rock_b", "rock_09", [], 3000, 1024, Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO))
	_bake("lamp", "street_lamp_01", [], 5000, 1024, Transform3D(Basis.from_scale(Vector3.ONE * 1.25), Vector3.ZERO))
	_bake("covered_car", "covered_car", [], 9000, 1024, Transform3D())
	_bake("crate", "wooden_crate_02", [], 2500, 1024, Transform3D())
	_bake("barrel", "barrel_03", [], 1500, 1024, Transform3D())
	_bake("stump", "tree_stump_01", [], 3500, 1024, Transform3D())
	quit()


func _bake(name: String, folder: String, without: Array, most: int, size: int, place: Transform3D) -> void:
	var from := "res://packs/polyhaven/%s/" % folder
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_file(ProjectSettings.globalize_path(from + folder + ".gltf"), state)
	var scene := doc.generate_scene(state)
	var out := ArrayMesh.new()
	var tool := SurfaceTool.new()
	var glass := SurfaceTool.new()
	var has_glass := false
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if without.any(func(end: String) -> bool: return part.name.ends_with(end)):
			continue
		for i in part.mesh.get_surface_count():
			var paint := part.mesh.surface_get_material(i).resource_name
			if paint.ends_with("bulb"):
				continue
			if paint.ends_with("glass"):
				has_glass = true
				glass.append_from(part.mesh, i, place * part.transform)
			else:
				tool.append_from(part.mesh, i, place * part.transform)
	for one: SurfaceTool in ([tool, glass] if has_glass else [tool]):
		one.index()
		one.generate_tangents()
		var arrays := one.commit_to_arrays()
		var importer := ImporterMesh.new()
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
		importer.generate_lods(60.0, 25.0, [])
		var near := {} # what is simple enough
		for k in importer.get_surface_lod_count(0):
			var order := importer.get_surface_lod_indices(0, k)
			if arrays[Mesh.ARRAY_INDEX].size() / 3 > most:
				arrays[Mesh.ARRAY_INDEX] = order
			else:
				near[importer.get_surface_lod_size(0, k)] = order
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], near)
		print(name, " triangles ", arrays[Mesh.ARRAY_INDEX].size() / 3, " simpler ", near.size(), " ", out.get_aabb())
	out.set_meta("photo", name)
	ResourceSaver.save(out, "res://assets/models/%s.res" % name, ResourceSaver.FLAG_COMPRESS)
	for kind: Array in [["photo", "diff"], ["bumps", "nor_gl"], ["surface", "arm"]]:
		var image := Image.load_from_file(ProjectSettings.globalize_path("%stextures/%s_%s_1k.jpg" % [from, folder, kind[1]]))
		image.resize(size, size, Image.INTERPOLATE_LANCZOS)
		image.generate_mipmaps(kind[0] == "bumps")
		image.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_NORMAL if kind[0] == "bumps" else Image.COMPRESS_SOURCE_SRGB if kind[0] == "photo" else Image.COMPRESS_SOURCE_GENERIC)
		ResourceSaver.save(ImageTexture.create_from_image(image), "res://assets/models/%s_%s.res" % [name, kind[0]], ResourceSaver.FLAG_COMPRESS)
	scene.free()
