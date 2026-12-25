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
	_bake("pistol", "service_pistol", ["_b", "empty", "bullet", "loaded"], 5000, 512, Transform3D(ALONG * 1.15, Vector3(0, -0.13, 0.0)))
	_bake("rock_a", "rock_07", [], 3000, 1024, Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO))
	_bake("rock_b", "rock_09", [], 3000, 1024, Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO))
	_bake("lamp", "street_lamp_01", [], 5000, 1024, Transform3D(Basis.from_scale(Vector3.ONE * 1.25), Vector3.ZERO))
	_bake("covered_car", "covered_car", [], 9000, 1024, Transform3D())
	_bake("crate", "wooden_crate_02", [], 2500, 1024, Transform3D())
	_bake("barrel", "barrel_03", [], 1500, 1024, Transform3D())
	_bake("stump", "tree_stump_01", [], 3500, 1024, Transform3D())
	for one: Array in FURNITURE:
		_bake(one[0], one[1], ["flame"] if one[0] in ["ceiling_lamp", "oil_lamp"] else ["glass"], one[3], one[4], Transform3D(), one[2], one[5])
	quit()


# name, folder, how it stands, most triangles, size of the textures, how big it is in meters
const FURNITURE := [
	["day_bed", "vintage_day_bed", "floor", 2800, 1024, Vector3(2.05, 1.13, 1.05)],
	["table", "WoodenTable_01", "floor", 1000, 1024, Vector3(1.44, 0.77, 0.82)],
	["chair", "painted_wooden_chair_02", "floor", 1300, 512, Vector3(0.5, 0.98, 0.52)],
	["cupboard", "painted_wooden_cabinet", "floor", 2300, 1024, Vector3(1.8, 0.92, 0.6)],
	["drawers", "vintage_wooden_drawer_01", "floor", 2600, 1024, Vector3(1.4, 0.8, 0.56)],
	["armchair", "ArmChair_01", "floor", 3000, 1024, Vector3(0.85, 1.07, 0.77)],
	["ceiling_lamp", "hanging_industrial_lamp", "hang", 2600, 512, Vector3(0.42, 1.0, 0.42)],
	["oil_lamp", "vintage_oil_lamp", "floor", 2000, 512, Vector3(0.18, 0.5, 0.18)],
	["frame_tall", "hanging_picture_frame_01", "wall", 600, 512, Vector3(0.45, 0.62, 0.025)],
	["frame_wide", "hanging_picture_frame_02", "wall", 900, 512, Vector3(0.66, 0.44, 0.035)],
	["plant", "potted_plant_04", "floor", 3000, 512, Vector3(0.36, 0.56, 0.38)],
	["vase", "ceramic_vase_01", "floor", 900, 512, Vector3(0.17, 0.34, 0.17)],
	["pot", "brass_pot_01", "floor", 1300, 512, Vector3(0.28, 0.27, 0.28)],
	["television", "Television_01", "floor", 1900, 512, Vector3(0.6, 0.46, 0.46)],
	["clock", "wall_clock", "wall", 1200, 512, Vector3(0.34, 0.34, 0.05)],
	["shelves", "steel_frame_shelves_01", "floor", 1600, 512, Vector3(1.09, 1.9, 0.5)],
	["rack", "worn_metal_rack", "floor", 1800, 1024, Vector3(1.09, 1.9, 0.5)],
	["cans", "russian_food_cans_01", "floor", 700, 512, Vector3(0.42, 0.24, 0.15)],
	["food", "long_life_food", "floor", 1200, 512, Vector3(0.5, 0.24, 0.12)],
	["first_aid", "medical_box", "floor", 900, 512, Vector3(0.44, 0.1, 0.3)],
	["carton", "cardboard_box_01", "floor", 700, 512, Vector3(0.36, 0.3, 0.42)],
	["bleach", "bleach_bottle", "floor", 900, 512, Vector3(0.1, 0.3, 0.07)],
	["register", "CashRegister_01", "floor", 2600, 512, Vector3(0.46, 0.5, 0.5)],
	["desk", "metal_office_desk", "floor", 2400, 1024, Vector3(2.3, 0.98, 0.78)],
	["toolbox", "metal_toolbox", "floor", 1800, 512, Vector3(0.44, 0.36, 0.32)],
]


static func _inside(scene: Node, part: Node3D) -> Transform3D:
	var place := part.transform
	var over := part.get_parent()
	while over != scene and over is Node3D:
		place = over.transform * place
		over = over.get_parent()
	return place


## Makes it as big as it should be, and puts its middle where it is held:
## at the bottom, at the wall behind it or at the ceiling
static func _fitted(box: AABB, stands: String, size: Vector3) -> Transform3D:
	var middle := box.get_center()
	if stands == "wall":
		middle.z = box.position.z
	else:
		middle.y = box.position.y if stands == "floor" else box.end.y
	var scale := size / box.size
	return Transform3D(Basis.from_scale(scale), -middle * scale)


func _bake(name: String, folder: String, without: Array, most: int, size: int, place: Transform3D, stands := "", fit := Vector3.ONE) -> void:
	var only := OS.get_cmdline_user_args() # names behind --, or all of them
	if not only.is_empty() and name not in only:
		return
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
	if stands != "":
		var box := AABB()
		for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			for i in part.mesh.get_surface_count():
				for corner: Vector3 in part.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					var at := _inside(scene, part) * corner
					box = box.expand(at) if box.size != Vector3.ZERO or box.position != Vector3.ZERO else AABB(at, Vector3.ONE * 0.000001)
		place = _fitted(box, stands, fit)
	for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if without.any(func(end: String) -> bool: return part.name.ends_with(end)):
			continue
		for i in part.mesh.get_surface_count():
			var paint := part.mesh.surface_get_material(i).resource_name
			if paint.ends_with("bulb") or without.any(func(end: String) -> bool: return paint.ends_with(end)):
				continue
			if paint.ends_with("glass") or paint.ends_with("artwork"): # gets a paint of its own
				has_glass = true
				glass.append_from(part.mesh, i, place * _inside(scene, part))
			else:
				tool.append_from(part.mesh, i, place * _inside(scene, part))
	for one: SurfaceTool in ([tool, glass] if has_glass else [tool]):
		one.index()
		one.generate_tangents()
		var arrays := one.commit_to_arrays()
		if one == glass and stands == "wall": # the whole picture fills the frame
			var spread := AABB(arrays[Mesh.ARRAY_VERTEX][0], Vector3.ZERO)
			for corner: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
				spread = spread.expand(corner)
			for i: int in arrays[Mesh.ARRAY_VERTEX].size():
				var share: Vector3 = (arrays[Mesh.ARRAY_VERTEX][i] - spread.position) / spread.size.max(Vector3.ONE * 0.0001)
				arrays[Mesh.ARRAY_TEX_UV][i] = Vector2(share.x, 1.0 - share.y)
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
		var files := Array(DirAccess.get_files_at(from + "textures")).filter(func(file: String) -> bool: return file.ends_with("_%s_1k.jpg" % kind[1]) and not "glass" in file and not "artwork" in file and not "flame" in file)
		var image := Image.load_from_file(ProjectSettings.globalize_path(from + "textures/" + files[0]))
		image.resize(size, size, Image.INTERPOLATE_LANCZOS)
		image.generate_mipmaps(kind[0] == "bumps")
		image.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_NORMAL if kind[0] == "bumps" else Image.COMPRESS_SOURCE_SRGB if kind[0] == "photo" else Image.COMPRESS_SOURCE_GENERIC)
		ResourceSaver.save(ImageTexture.create_from_image(image), "res://assets/models/%s_%s.res" % [name, kind[0]], ResourceSaver.FLAG_COMPRESS)
	scene.free()
