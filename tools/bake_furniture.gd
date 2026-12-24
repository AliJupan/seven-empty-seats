extends SceneTree
## Turns the pieces in use of KayKit Furniture Bits (the gltf folder, in
## packs/furniture) into assets/furniture.res.
## godot --headless --path . -s res://tools/bake_furniture.gd

const PIECES := ["bed_single_B", "chair_A", "chair_B", "chair_A_wood", "table_medium_long", "cabinet_medium_decorated", "cabinet_medium",
	"cabinet_small_decorated", "armchair", "armchair_pillows", "lamp_standing", "shelf_B_large_decorated", "pictureframe_medium",
	"pictureframe_small_B", "rug_rectangle_stripes_A", "rug_rectangle_stripes_B", "rug_oval_A", "cactus_small_A"]


func _initialize() -> void:
	var picture := Image.load_from_file(ProjectSettings.globalize_path("res://packs/furniture/furniturebits_texture.png"))
	var out := Furniture.new()
	for piece: String in PIECES:
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		doc.append_from_file(ProjectSettings.globalize_path("res://packs/furniture/%s.gltf" % piece), state)
		var scene := doc.generate_scene(state)
		var corners := PackedVector3Array()
		var normals := PackedVector3Array()
		var belongs := PackedByteArray()
		var shades := PackedByteArray()
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			var place := node.transform
			var up := node.get_parent()
			while up is Node3D:
				place = up.transform * place
				up = up.get_parent()
			for surface in node.mesh.get_surface_count():
				var arrays := node.mesh.surface_get_arrays(surface)
				for i: int in arrays[Mesh.ARRAY_INDEX]:
					corners.append(place * arrays[Mesh.ARRAY_VERTEX][i])
					normals.append((place.basis * arrays[Mesh.ARRAY_NORMAL][i]).normalized())
					var uv: Vector2 = arrays[Mesh.ARRAY_TEX_UV][i]
					var color := picture.get_pixel(clampi(int(uv.x * picture.get_width()), 0, picture.get_width() - 1), clampi(int(uv.y * picture.get_height()), 0, picture.get_height() - 1))
					var what := _what(color)
					belongs.append(what)
					shades.append(clampi(int(128 * clampf(0.6 + 0.45 * color.get_luminance() / _usual(what), 0.75, 1.2)), 0, 255))
		out.corners[piece] = corners
		out.normals[piece] = normals
		out.belongs[piece] = belongs
		out.shades[piece] = shades
		var counts := {}
		for one in belongs:
			counts[one] = counts.get(one, 0) + 1
		print("%s: %d corners, %s" % [piece, corners.size(), counts])
		scene.free()
	print("saved: ", ResourceSaver.save(out, "res://assets/furniture.res", ResourceSaver.FLAG_COMPRESS))
	quit()


func _what(color: Color) -> int:
	if color.s < 0.13:
		return Furniture.WHITE if color.v > 0.6 else Furniture.METAL
	if color.h > 0.48 and color.h < 0.72:
		return Furniture.FIRST_CLOTH if color.s > 0.3 else Furniture.METAL
	if color.h > 0.15 and color.h < 0.72:
		return Furniture.PLANT
	if color.v > 0.95 and color.s > 0.52:
		return Furniture.SECOND_CLOTH
	if color.s > 0.63:
		return Furniture.POT
	return Furniture.PALE_WOOD if color.h > 0.074 else Furniture.WOOD


func _usual(what: int) -> float:
	return {Furniture.WHITE: 0.95, Furniture.METAL: 0.5, Furniture.FIRST_CLOTH: 0.72, Furniture.PLANT: 0.6, Furniture.SECOND_CLOTH: 0.8, Furniture.PALE_WOOD: 0.8, Furniture.POT: 0.55}.get(what, 0.45)
