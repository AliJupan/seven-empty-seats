extends SceneTree
## Turns the Rocketbox avatars in packs/rocketbox into assets/people/*.res:
## upright, with hanging arms, looking towards -z, and with the few bones that
## Moves turns. With the word "textures" behind it, it packs the pictures that
## tools/paint_people.py has painted.
## godot --headless --path . -s res://tools/bake_people.gd

const DEAD := ["Male_Adult_05", "Male_Adult_07", "Male_Adult_18", "Female_Adult_07", "Female_Adult_09", "Female_Adult_12", "Fire_Male_06", "Military_Male_05"]
const ALIVE := "Delivery_Male_01"
const HALF := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))
const GRIP := [0.8, 1.2, 0.95] # how far each joint of a finger is bent, around a handle
const THUMB := [0.3, 0.55, 0.3]
const CLAW := 0.4


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/people"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://packs/made"))
	if "textures" in OS.get_cmdline_user_args():
		_textures()
		quit()
		return
	_bake(ALIVE, ALIVE + "_alive", false)
	_bake(ALIVE, "Old_Self", true)
	for who: String in DEAD:
		_bake(who, who, true)
	_bake_beast("Dog_GermanShepard_01", "Wolf", 1.17)
	_bake_beast("Deer_Roe_Tabby_01", "Deer", 1.18)
	quit()


static func _group(bone: String) -> int:
	var left := " L " in bone
	if "UpperArm" in bone: return Body.ARM_L if left else Body.ARM_R
	if "Forearm" in bone: return Body.FOREARM_L if left else Body.FOREARM_R
	if "Hand" in bone or "Finger" in bone: return Body.HAND_L if left else Body.HAND_R
	if "Thigh" in bone: return Body.THIGH_L if left else Body.THIGH_R
	if "Calf" in bone: return Body.SHIN_L if left else Body.SHIN_R
	if "Foot" in bone and not "steps" in bone or "Toe" in bone: return Body.FOOT_L if left else Body.FOOT_R
	if "Clavicle" in bone or "Spine1" in bone or "Spine2" in bone: return Body.CHEST
	if "Spine" in bone: return Body.SPINE
	if "Neck" in bone: return Body.NECK
	if bone == "Bip01" or "Pelvis" in bone or "steps" in bone: return Body.PELVIS
	return Body.HEAD


func _bake(who: String, name: String, dead: bool) -> void:
	var doc := FBXDocument.new()
	var state := FBXState.new()
	doc.append_from_file(ProjectSettings.globalize_path("res://packs/rocketbox/%s/%s.fbx" % [who, who]), state)
	var scene := doc.generate_scene(state)
	var skeleton: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var from: MeshInstance3D = null
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if from == null or "hipoly" in node.name:
			from = node
	# How each bone is carried from their stance into ours
	var at := {}
	for bone in skeleton.get_bone_count():
		at[skeleton.get_bone_name(bone)] = HALF * skeleton.get_bone_global_rest(bone).origin
	var carry: Array[Transform3D] = []
	for bone in skeleton.get_bone_count():
		var id := skeleton.get_bone_name(bone)
		var move := Transform3D()
		if "Arm" in id or "Forearm" in id or "Hand" in id or "Finger" in id:
			var side := "Bip01 L " if " L " in id else "Bip01 R "
			var one: Vector3 = at[side + "UpperArm"]
			var two: Vector3 = at[side + "Forearm"]
			var three: Vector3 = at[side + "Hand"]
			var upper := Basis(Quaternion((two - one).normalized(), Vector3.DOWN))
			move = Transform3D(upper, one - upper * one)
			if not "UpperArm" in id:
				var lower := Basis(Quaternion((upper * (three - two)).normalized(), Vector3.DOWN)) * upper
				move = Transform3D(lower, move * two - lower * two)
			if "Hand" in id or "Finger" in id:
				var hand := Basis(Quaternion((move.basis * (at[side + "Finger2"] - three)).normalized(), Vector3.DOWN)) * move.basis
				move = Transform3D(hand, move * three - hand * three)
			if "Finger" in id and not (dead and "Finger0" in id): # bent one joint after another
				var root := id.substr(0, (side + "Finger1").length())
				for k in 3:
					var joint: String = root + ["", "1", "2"][k]
					if not at.has(joint):
						break
					var bend: float = CLAW if dead else THUMB[k] if "Finger0" in id else GRIP[k]
					var turn := Basis(Vector3.BACK, bend * (1.0 if " L " in id else -1.0))
					if "Finger0" in id and not dead and k == 0: # across the fingers, not ahead of them
						turn *= Basis(Vector3.RIGHT, -0.75)
					var knuckle: Vector3 = move * at[joint]
					move = Transform3D(turn, knuckle - turn * knuckle) * move
					if joint == id:
						break
		elif dead and ("MJaw" in id or "MBottomLip" in id or "MTongue" in id or "MouthBottom" in id):
			var hinge: Vector3 = at["Bip01 MJaw"]
			var open := Basis(Vector3.RIGHT, 0.3)
			move = Transform3D(open, hinge - open * hinge)
		carry.append(move * Transform3D(HALF, Vector3.ZERO))
	var body := Body.new()
	body.file = name
	var joints: Array[Vector3] = []
	joints.resize(Body.BONES)
	for bone in range(skeleton.get_bone_count() - 1, -1, -1): # the first of each group counts
		joints[_group(skeleton.get_bone_name(bone))] = carry[bone] * skeleton.get_bone_global_rest(bone).origin
	joints[Body.CHEST] = carry[skeleton.find_bone("Bip01 Spine1")] * skeleton.get_bone_global_rest(skeleton.find_bone("Bip01 Spine1")).origin
	body.joints = PackedVector3Array(joints)
	for finger: String in ["1", "2", "3", "4", "0"]: # where a handle lies in the fist
		var line := []
		for joint: String in ["", "1", "2"]:
			var bone := skeleton.find_bone("Bip01 R Finger" + finger + joint)
			line.append((carry[bone] * skeleton.get_bone_global_rest(bone).origin - joints[Body.HAND_R]).snappedf(0.001))
		print(name, " finger ", finger, " ", line)
	# The corners
	var skin := from.skin
	var binds: Array[Transform3D] = []
	var groups: Array[int] = []
	for i in skin.get_bind_count():
		var bone := skin.get_bind_bone(i)
		if bone < 0:
			bone = skeleton.find_bone(skin.get_bind_name(i))
		binds.append(carry[bone] * skeleton.get_bone_global_rest(bone) * skin.get_bind_pose(i))
		groups.append(_group(skeleton.get_bone_name(bone)))
	var importer := ImporterMesh.new()
	for surface in from.mesh.get_surface_count():
		var arrays: Array = from.mesh.surface_get_arrays(surface)
		var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var each := weights.size() / corners.size()
		var new_bones := PackedInt32Array()
		var new_weights := PackedFloat32Array()
		var id: String = from.mesh.surface_get_material(surface).resource_name
		body.paints.append(id.get_slice("_", id.get_slice_count("_") - 1))
		for v in corners.size():
			var corner := Vector3.ZERO
			var normal := Vector3.ZERO
			var parts := {}
			var all := 0.0
			for k in each:
				var weight := weights[v * each + k]
				if weight <= 0.0:
					continue
				var bind := binds[bones[v * each + k]]
				corner += bind * corners[v] * weight
				normal += (bind.basis * normals[v]).normalized() * weight
				var group := groups[bones[v * each + k]]
				parts[group] = parts.get(group, 0.0) + weight
				all += weight
			corners[v] = corner / all
			normals[v] = normal.normalized()
			var order := parts.keys()
			order.sort_custom(func(a: int, b: int) -> bool: return parts[a] > parts[b])
			for k in 4:
				new_bones.append(order[k] if k < order.size() else 0)
				new_weights.append(parts[order[k]] / all if k < order.size() else 0.0)
		arrays[Mesh.ARRAY_VERTEX] = corners
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_BONES] = new_bones
		arrays[Mesh.ARRAY_WEIGHTS] = new_weights
		arrays[Mesh.ARRAY_TANGENT] = null
		var tool := SurfaceTool.new()
		tool.create_from_arrays(arrays)
		tool.generate_tangents()
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays())
	importer.generate_lods(60.0, 25.0, [])
	body.mesh = importer.get_mesh()
	print(name, " ", body.paints, " ", body.mesh.get_aabb(), " saved ", ResourceSaver.save(body, ("res://assets/people/%s.res" if dead else "res://packs/made/%s.res") % name, ResourceSaver.FLAG_COMPRESS)) # the living one is only for tools
	scene.free()


static func _beast_group(bone: String) -> int:
	if "Tail" in bone: return Beast.TAIL
	if "Head" in bone or "Ear" in bone or "Xtra" in bone: return Beast.HEAD
	if "Neck1" in bone or "Neck2" in bone: return Beast.NECK
	var side := 0 if " L " in bone else 1
	for part: Array in [["UpperArm", 0, 0], ["Forearm", 0, 1], ["Hand", 0, 2], ["Finger", 0, 2], ["Thigh", 2, 0], ["Calf", 2, 1], ["Foot", 2, 2], ["Toe", 2, 2]]:
		if part[0] in bone and not "steps" in bone:
			return Beast.LEGS + (part[1] + side) * 3 + part[2]
	return Beast.TRUNK


## An animal keeps its stance. It only looks the other way, and is bigger.
func _bake_beast(who: String, name: String, size: float) -> void:
	var doc := FBXDocument.new()
	var state := FBXState.new()
	doc.append_from_file(ProjectSettings.globalize_path("res://packs/rocketbox/%s/%s.fbx" % [who, who]), state)
	var scene := doc.generate_scene(state)
	var skeleton: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var from: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var turn := Transform3D(HALF * Basis.from_scale(Vector3.ONE * size), Vector3.ZERO)
	var body := Body.new()
	body.file = name
	body.paints.append("fur")
	var joints: Array[Vector3] = []
	joints.resize(Beast.LEGS + 12)
	for bone in range(skeleton.get_bone_count() - 1, -1, -1):
		joints[_beast_group(skeleton.get_bone_name(bone))] = turn * skeleton.get_bone_global_rest(bone).origin
	body.joints = PackedVector3Array(joints)
	var arrays: Array = from.mesh.surface_get_arrays(0)
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each := weights.size() / corners.size()
	for v in corners.size():
		var corner := Vector3.ZERO
		var normal := Vector3.ZERO
		var all := 0.0
		for k in each:
			var i := bones[v * each + k]
			var bone := from.skin.get_bind_bone(i)
			if bone < 0:
				bone = skeleton.find_bone(from.skin.get_bind_name(i))
			var bind := turn * skeleton.get_bone_global_rest(bone) * from.skin.get_bind_pose(i)
			corner += bind * corners[v] * weights[v * each + k]
			normal += (bind.basis * normals[v]).normalized() * weights[v * each + k]
			all += weights[v * each + k]
			bones[v * each + k] = _beast_group(skeleton.get_bone_name(bone))
		corners[v] = corner / all
		normals[v] = normal.normalized()
	for y: float in [0.38, 0.62]: # there the eyes are on the picture of the dog
		var best := 0
		for v in corners.size():
			if arrays[Mesh.ARRAY_TEX_UV][v].distance_to(Vector2(0.1, y)) < arrays[Mesh.ARRAY_TEX_UV][best].distance_to(Vector2(0.1, y)):
				best = v
		body.eyes.append(corners[best])
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_TANGENT] = null
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.generate_tangents()
	var importer := ImporterMesh.new()
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays())
	importer.generate_lods(60.0, 25.0, [])
	body.mesh = importer.get_mesh()
	print(name, " ", body.mesh.get_aabb(), " eyes ", body.eyes, " saved ", ResourceSaver.save(body, "res://assets/people/%s.res" % name, ResourceSaver.FLAG_COMPRESS))
	scene.free()


## The painted pictures as the graphics card wants them
func _textures() -> void:
	var only := OS.get_cmdline_user_args()[-1] # the first letters of those to pack
	if only != "textures":
		for file in DirAccess.get_files_at("res://packs/made"):
			if file.begins_with(only):
				_pack(file)
		return
	var clouds := Image.load_from_file(ProjectSettings.globalize_path("res://packs/polyhaven/sky/snow_field_2_puresky.hdr"))
	clouds = clouds.get_region(Rect2i(0, 0, 2048, 512)) # above the horizon
	clouds.convert(Image.FORMAT_RGBH)
	clouds.compress(Image.COMPRESS_BPTC)
	ResourceSaver.save(ImageTexture.create_from_image(clouds), "res://assets/world/sky.res", ResourceSaver.FLAG_COMPRESS)
	for file in DirAccess.get_files_at("res://packs/made"):
		_pack(file)


func _pack(file: String) -> void:
	if not file.ends_with(".png"):
		return
	var image := Image.load_from_file(ProjectSettings.globalize_path("res://packs/made/" + file))
	var bumps := file.ends_with("_normal.png")
	if file.ends_with("_height.png"):
		image.convert(Image.FORMAT_L8)
		image.bump_map_to_normal_map(3.0)
		file = file.replace("_height", "_normal")
		bumps = true
	image.generate_mipmaps(bumps)
	image.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_NORMAL if bumps else Image.COMPRESS_SOURCE_SRGB)
	var folder := "res://assets/people/" if not file.begins_with("world_") else "res://assets/world/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	ResourceSaver.save(ImageTexture.create_from_image(image), folder + file.trim_prefix("world_").replace(".png", ".res"), ResourceSaver.FLAG_COMPRESS)
	print(file, " ", image.get_size(), " ", image.get_format())
