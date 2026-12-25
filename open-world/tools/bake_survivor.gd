extends SceneTree
## Makes the survivor and their clothes from MakeHuman (packs/makehuman): one
## whole body, and clothes that are fitted over it. All of it is brought into
## the stance and onto the joints of our people, so that every move fits.
## Their pictures come from tools/paint_survivor.py.
## godot --headless --path . -s res://tools/bake_survivor.gd

const FROM := "res://packs/makehuman/"
const SUITS := "makehuman_system_assets/clothes/"
const HALF := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)) # they look the other way
const SHAPE := {"caucasian-male-young": 1.0, "universal-male-young-averagemuscle-averageweight": 0.65, "universal-male-young-maxmuscle-averageweight": 0.35, "male-young-averagemuscle-averageweight-idealproportions": 0.4}
## piece -> [folder, how far it is moved outwards]
const PIECES := {
	"eyes": ["makehuman_system_assets/eyes/high-poly", 0.0],
	"brows": ["makehuman_system_assets/eyebrows/eyebrow001", 0.0],
	"lashes": ["makehuman_system_assets/eyelashes/eyelashes01", 0.0],
	"beard": ["bodyparts06/clothes/elvs_scruffy_beard1", 0.0],
	"hair": ["makehuman_system_assets/hair/short02", 0.0],
	"under_top": [SUITS + "male_casualsuit06", 0.0],
	"under_legs": ["pants03/clothes/mindfront_male_swimming_trunks_01", 0.0],
	"under_feet": ["underwear04/clothes/joepal_crude_low_socks", 0.0],
	"shirt": [SUITS + "male_casualsuit03", 0.0],
	"jeans": [SUITS + "male_casualsuit03", 0.004],
	"boots": ["shoes03/clothes/mindfront_shoes_biker_boots_male", 0.0],
	"hat": ["hats03/clothes/mindfront_knitted_hat_01", 0.003],
	"jacket": [SUITS + "male_casualsuit05", 0.006],
	"trousers": ["pants02/clothes/mindfront_male_trousers_2", 0.004],
	"coat": ["shirts02/clothes/mindfront_cardigan_long_open_front", 0.008],
}
## What is worn over what
const OVER := {
	"skin": ["under_top", "under_legs", "under_feet", "shirt", "jeans", "boots", "jacket", "trousers", "coat", "gloves", "hat"],
	"under_top": ["shirt", "jacket", "coat"], "under_legs": ["under_top", "jeans", "trousers", "shirt", "jacket", "coat"], "under_feet": ["boots", "jeans", "trousers"],
	"shirt": ["jacket", "coat"], "jeans": ["under_top", "shirt", "jacket", "trousers", "coat"], "boots": ["jeans", "trousers"],
	"trousers": ["under_top", "shirt", "jacket", "coat"], "gloves": ["shirt", "jacket", "coat"], "jacket": [], "coat": [],
}
const GRIP := [0.8, 1.2, 0.95] # how far each joint of a finger is bent, around a handle
const THUMB := [-0.55, 0.1, 0.35]

var base := PackedVector3Array() # all corners of the body and its helpers, in meters, looking to -z
var joints := {} # bone -> where it begins
var parents := {}
var groups := {} # bone -> bone of Body
var much: Array[Dictionary] = [] # of each corner: bone -> weight
var carry := {} # bone -> Transform3D into our stance
var made := {} # piece -> {at, way, uv, spots, much}


func _initialize() -> void:
	_load_body()
	_find_carry()
	made.skin = _read(FROM + "body/base.obj", func(id: String) -> bool: return id == "body")
	made.skin.at = base
	made.skin.much = much
	made.gloves = _gloves()
	for id: String in PIECES:
		made[id] = _fit(id)
	for id: String in made:
		_ways(made[id])
		if PIECES.has(id) and PIECES[id][1] > 0.0:
			for i in made[id].at.size():
				made[id].at[i] += made[id].way[i] * PIECES[id][1]
	for id: String in made: # before any of them is moved
		made[id].hidden = {} # other piece -> which corners
		for other: String in OVER.get(id, []):
			made[id].hidden[other] = _covered(id, other)
	for id: String in made:
		_save(id)
	var survivor := Body.new()
	var old := (load("res://packs/made/Delivery_Male_01_alive.res") as Body)
	survivor.joints = old.joints
	ResourceSaver.save(survivor, "res://assets/people/Survivor.res", ResourceSaver.FLAG_COMPRESS)
	quit()


func _lines(path: String) -> PackedStringArray:
	return FileAccess.get_file_as_string(path).replace("\r", "").split("\n")


func _load_body() -> void:
	for line in _lines(FROM + "body/base.obj"):
		if line.begins_with("v "):
			var n := line.split_floats(" ", false)
			base.append(Vector3(n[1], n[2], n[3]))
	for file: String in SHAPE:
		for line in _lines(FROM + "body/%s.target" % file):
			var n := line.split(" ", false)
			if n.size() == 4 and not line.begins_with("#"):
				base[int(n[0])] += Vector3(float(n[1]), float(n[2]), float(n[3])) * SHAPE[file]
	var bones: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FROM + "body/default.mhskel"))
	for i in base.size():
		base[i] = HALF * base[i] * 0.1
	for id: String in bones.bones:
		var middle := Vector3.ZERO
		var spots: Array = bones.joints[bones.bones[id].head]
		for i: float in spots:
			middle += base[int(i)]
		joints[id] = middle / spots.size()
		parents[id] = bones.bones[id].parent
		groups[id] = _group(id)
	much.resize(base.size())
	for i in base.size():
		much[i] = {}
	var weights: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FROM + "body/default_weights.mhw")).weights
	for id: String in weights:
		for pair: Array in weights[id]:
			much[int(pair[0])][id] = float(pair[1])


static func _group(bone: String) -> int:
	var left := bone.ends_with(".L")
	for one: Array in [["upperarm", Body.ARM_L], ["lowerarm", Body.FOREARM_L], ["wrist", Body.HAND_L], ["finger", Body.HAND_L], ["metacarpal", Body.HAND_L], ["upperleg", Body.THIGH_L], ["lowerleg", Body.SHIN_L], ["foot", Body.FOOT_L], ["toe", Body.FOOT_L]]:
		if bone.begins_with(one[0]):
			return one[1] if left else one[1] + 1
	if bone.begins_with("clavicle") or bone.begins_with("shoulder") or bone.begins_with("breast") or bone in ["spine01", "spine02", "spine03"]: return Body.CHEST
	if bone in ["spine04", "spine05"]: return Body.SPINE
	if bone.begins_with("neck"): return Body.NECK
	if bone == "root" or bone.begins_with("pelvis"): return Body.PELVIS
	return Body.HEAD


## A bone from one place and length to another, with everything around it
static func _onto(from: Vector3, to: Vector3, our_from: Vector3, our_to: Vector3, wide: float) -> Transform3D:
	var way := (to - from).normalized()
	var our_way := (our_to - our_from).normalized()
	var turn := Basis(Quaternion(way, our_way))
	var long := (our_to - our_from).length() / (to - from).length()
	var stretch := Basis( # by "long" along the way, by "wide" across it
		Vector3.RIGHT * wide + way * way.x * (long - wide),
		Vector3.UP * wide + way * way.y * (long - wide),
		Vector3.BACK * wide + way * way.z * (long - wide))
	var all := turn * stretch
	return Transform3D(all, our_from - all * from)


func _find_carry() -> void:
	var ours := (load("res://packs/made/Delivery_Male_01_alive.res") as Body).joints
	var size := 1.0
	var high := 0.0
	for i in 13380:
		high = maxf(high, base[i].y)
	var low := INF
	for i in 13380:
		low = minf(low, base[i].y)
	size = 1.79 / (high - low)
	print("height ", high - low, " shoulders ", joints["upperarm01.L"], " hips ", joints["upperleg01.L"], " knee ", joints["lowerleg01.L"], " ankle ", joints["foot.L"], " neck ", joints.neck01, " head ", joints.head)
	var by_group := {}
	by_group[Body.PELVIS] = _onto(joints["upperleg01.L"] * Vector3(0, 1, 1), joints.spine03, ours[Body.PELVIS], ours[Body.CHEST], size)
	by_group[Body.SPINE] = by_group[Body.PELVIS]
	by_group[Body.CHEST] = _onto(joints.spine03, joints.neck01, ours[Body.CHEST], ours[Body.NECK], size)
	by_group[Body.NECK] = _onto(joints.neck01, joints.head, ours[Body.NECK], ours[Body.HEAD], size)
	by_group[Body.HEAD] = Transform3D(Basis.from_scale(Vector3.ONE * size), ours[Body.HEAD] - joints.head * size)
	for k in 2:
		var side: String = [".L", ".R"][k]
		by_group[Body.THIGH_L + k] = _onto(joints["upperleg01" + side], joints["lowerleg01" + side], ours[Body.THIGH_L + k], ours[Body.SHIN_L + k], size)
		by_group[Body.SHIN_L + k] = _onto(joints["lowerleg01" + side], joints["foot" + side], ours[Body.SHIN_L + k], ours[Body.FOOT_L + k], size)
		var foot := Basis.from_scale(Vector3(size, ours[Body.FOOT_L + k].y / (joints["foot" + side].y - low), size))
		by_group[Body.FOOT_L + k] = Transform3D(foot, ours[Body.FOOT_L + k] - foot * joints["foot" + side])
		by_group[Body.ARM_L + k] = _onto(joints["upperarm01" + side], joints["lowerarm01" + side], ours[Body.ARM_L + k], ours[Body.FOREARM_L + k], size)
		by_group[Body.FOREARM_L + k] = _onto(joints["lowerarm01" + side], joints["wrist" + side], ours[Body.FOREARM_L + k], ours[Body.HAND_L + k], size)
		var hand := Basis(Quaternion((joints["finger3-1" + side] - joints["wrist" + side]).normalized(), Vector3.DOWN)) * Basis.from_scale(Vector3.ONE * size)
		by_group[Body.HAND_L + k] = Transform3D(hand, ours[Body.HAND_L + k] - hand * joints["wrist" + side])
	for id: String in joints:
		carry[id] = by_group[groups[id]]
	for id: String in joints: # bent one joint after another
		if not id.begins_with("finger"):
			continue
		var move: Transform3D = carry[id]
		var left := id.ends_with(".L")
		for k in int(id[8]):
			var bend: float = THUMB[k] if id[6] == "1" else GRIP[k]
			var turn := Basis(Vector3.BACK, bend * (1.0 if left else -1.0))
			var knuckle: Vector3 = move * joints["%s-%d%s" % [id.substr(0, 7), k + 1, id.right(2)]]
			move = Transform3D(turn, knuckle - turn * knuckle) * move
		carry[id] = move
	for finger in range(1, 6):
		var line := []
		for k in range(1, 4):
			var id := "finger%d-%d.R" % [finger, k]
			line.append((carry[id] * joints[id] - ours[Body.HAND_R]).snappedf(0.001))
		print("finger ", finger, " ", line)


## An .obj: corners of triangles as [spot, uv]
func _read(path: String, right := Callable()) -> Dictionary:
	var at := PackedVector3Array()
	var uvs := PackedVector2Array()
	var threes: Array[Vector2i] = []
	var on := true
	for line in _lines(path):
		if line.begins_with("v "):
			var n := line.split_floats(" ", false)
			at.append(Vector3(n[1], n[2], n[3]))
		elif line.begins_with("vt "):
			var n := line.split_floats(" ", false)
			uvs.append(Vector2(n[1], 1.0 - n[2]))
		elif line.begins_with("g ") and right.is_valid():
			on = right.call(line.substr(2).strip_edges())
		elif line.begins_with("f ") and on:
			var face: Array[Vector2i] = []
			for part in line.substr(2).split(" ", false):
				var n := part.split("/")
				face.append(Vector2i(int(n[0]) - 1, int(n[1]) - 1))
			for k in range(1, face.size() - 1):
				threes.append_array([face[0], face[k + 1], face[k]] as Array[Vector2i]) # the other way round for Godot
	return {"at": at, "uv": uvs, "threes": threes}


## Clothes say for each corner on which triangle of the body it sits, and how far off
func _fit(id: String) -> Dictionary:
	var folder: String = FROM + PIECES[id][0] + "/"
	var files := Array(DirAccess.get_files_at(folder))
	var lines := _lines(folder + files.filter(func(file: String) -> bool: return file.ends_with(".mhclo"))[0])
	var out := _read(folder + files.filter(func(file: String) -> bool: return file.ends_with(".obj"))[0])
	var size := Vector3.ONE * 0.1
	var at := PackedVector3Array()
	var of: Array[Dictionary] = []
	var reading := false
	var under := {} # corners of the body that it hides for sure
	var hiding := false
	for line in lines:
		var n := line.split(" ", false)
		if n.is_empty() or line.begins_with("#"):
			continue
		if hiding:
			for k in n.size():
				if n[k] == "-":
					for i in range(int(n[k - 1]), int(n[k + 1])):
						under[i] = true
				else:
					under[int(n[k])] = true
		elif n[0] == "delete_verts":
			hiding = true
			reading = false
		elif n[0] in ["x_scale", "y_scale", "z_scale"]:
			var axis := ["x_scale", "y_scale", "z_scale"].find(n[0])
			size[axis] = absf(base[int(n[1])][axis] - base[int(n[2])][axis]) / float(n[3])
		elif n[0] == "verts":
			reading = true
		elif reading and not n[0].is_valid_int():
			reading = false
		elif reading:
			if n.size() == 1:
				at.append(base[int(n[0])])
				of.append(much[int(n[0])])
			else:
				var spot := HALF * (Vector3(float(n[6]), float(n[7]), float(n[8])) * size) * (0.55 if id == "beard" else 1.0) # trimmed
				var sum := {}
				for k in 3:
					spot += base[int(n[k])] * float(n[3 + k])
					for bone: String in much[int(n[k])]:
						sum[bone] = sum.get(bone, 0.0) + much[int(n[k])][bone] * float(n[3 + k])
				at.append(spot)
				of.append(sum)
	assert(at.size() == out.at.size(), id)
	if id in ["under_legs", "jeans", "trousers"]: # no web of cloth between the legs
		var crotch := INF
		for i in 13380:
			if absf(base[i].x) < 0.004 and base[i].y > -0.2:
				crotch = minf(crotch, base[i].y)
		for i in at.size():
			if absf(at[i].x) < 0.012:
				at[i].y = maxf(at[i].y, crotch - 0.002)
	out.at = at
	out.much = of
	if id in ["shirt", "jeans", "jacket", "under_top"]: # one part of a whole suit
		out.threes = _part_of(out, id)
	elif id != "hat":
		out.under = under
	if id in ["shirt", "under_top"]: # hangs loosely over the belt
		var hem := INF
		var middle := Vector3.ZERO
		for one: Vector2i in out.threes:
			hem = minf(hem, at[one.x].y)
			middle += at[one.x] / out.threes.size()
		for i in at.size():
			if absf(at[i].x) < 0.22 and at[i].y < hem + 0.16:
				var way := Vector3(at[i].x, 0, at[i].z - middle.z).normalized()
				at[i] += way * (0.02 if way.z > 0 else 0.008) * smoothstep(hem + 0.16, hem + 0.05, at[i].y)
		out.at = at
	return out


## A suit is made of sheets that hang together. Which of them belong to this piece
func _part_of(suit: Dictionary, id: String) -> Array[Vector2i]:
	var sheet := range(suit.at.size()) # corner -> another one of its sheet
	var root := func(i: int) -> int:
		while sheet[i] != i:
			i = sheet[i]
		return i
	for t in suit.threes.size() / 3:
		for k in 2:
			sheet[root.call(suit.threes[t * 3 + k].x)] = root.call(suit.threes[t * 3 + k + 1].x)
	var low := {}
	var middle := {}
	for one: Vector2i in suit.threes:
		var which: int = root.call(one.x)
		low[which] = minf(low.get(which, INF), suit.at[one.x].y)
		if not middle.has(which):
			middle[which] = []
		middle[which].append(suit.uv[one.y])
	var out: Array[Vector2i] = []
	var right := {}
	for which: int in low:
		var sum := Vector2.ZERO
		for uv: Vector2 in middle[which]:
			sum += uv / middle[which].size()
		print(id, " sheet ", middle[which].size() / 3, " low ", snappedf(low[which], 0.01), " at ", sum)
		var legs: bool = low[which] < -0.35
		right[which] = legs if id == "jeans" else not legs and (id != "jacket" or middle[which].size() > 3000) # below the jacket is another shirt
	for t in suit.threes.size() / 3:
		if right[root.call(suit.threes[t * 3].x)]:
			out.append_array(suit.threes.slice(t * 3, t * 3 + 3))
	return out


## The skin of the hands and wrists, a little thicker
func _gloves() -> Dictionary:
	var out := {"at": base.duplicate(), "uv": made.skin.uv, "much": much, "threes": [] as Array[Vector2i]}
	_ways(made.skin)
	for t in made.skin.threes.size() / 3:
		var three: Array = made.skin.threes.slice(t * 3, t * 3 + 3)
		var hand := 0.0
		for one: Vector2i in three:
			for bone: String in much[one.x]:
				if groups[bone] in [Body.HAND_L, Body.HAND_R] or bone.begins_with("lowerarm02"):
					hand += much[one.x][bone]
		if hand > 2.2:
			out.threes.append_array(three)
	for i in base.size():
		var arm := 0.0
		for bone: String in much[i]:
			if bone.begins_with("lowerarm"):
				arm += much[i][bone]
		out.at[i] += made.skin.way[i] * (0.003 + 0.006 * arm)
	return out


func _ways(piece: Dictionary) -> void:
	var way := PackedVector3Array()
	way.resize(piece.at.size())
	for t in piece.threes.size() / 3:
		var a: int = piece.threes[t * 3].x
		var b: int = piece.threes[t * 3 + 1].x
		var c: int = piece.threes[t * 3 + 2].x
		var out: Vector3 = (piece.at[c] - piece.at[a]).cross(piece.at[b] - piece.at[a])
		for i: int in [a, b, c]:
			way[i] += out
	for i in way.size():
		way[i] = way[i].normalized()
	piece.way = way


## Whether each corner lies under the other piece, or pokes a little out of it
func _covered(id: String, other: String) -> PackedByteArray:
	var piece: Dictionary = made[id]
	var by: Dictionary = made[other]
	var faces := PackedVector3Array()
	for one: Vector2i in by.threes:
		faces.append(by.at[one.x])
	var shape := TriangleMesh.new()
	shape.create_from_faces(faces)
	var out := PackedByteArray()
	out.resize(piece.at.size())
	var used := {}
	for one: Vector2i in piece.threes:
		used[one.x] = true
	for i: int in used:
		var hit := shape.intersect_segment(piece.at[i] - piece.way[i] * (0.022 if id == "skin" else 0.035), piece.at[i] + piece.way[i] * 0.07)
		out[i] = 0 if hit.is_empty() else 1
	if id == "boots": # the shafts are wider than the legs of the trousers
		var hem := INF
		for one: Vector2i in by.threes:
			hem = minf(hem, by.at[one.x].y)
		for i: int in used:
			out[i] = 1 if piece.at[i].y > hem + 0.035 else 0
	if id == "under_top": # it only shows in the neck
		for i: int in used:
			if piece.at[i].y < 0.5:
				out[i] = 1
	if id == "shirt" and other == "coat":
		for i: int in used: # its sleeves
			if absf(piece.at[i].x) > 0.24:
				out[i] = 1
	if id in ["under_feet", "boots", "under_top", "shirt"]:
		return out
	# The outermost ones stay, for the hems
	var open := {}
	for t in piece.threes.size() / 3:
		var three := [piece.threes[t * 3].x, piece.threes[t * 3 + 1].x, piece.threes[t * 3 + 2].x]
		if three.any(func(i: int) -> bool: return out[i] == 0):
			for i: int in three:
				open[i] = true
	for i: int in open:
		out[i] = 0
	if id == "skin":
		for i: int in by.get("under", {}):
			if used.has(i):
				out[i] = 1
	return out


func _save(id: String) -> void:
	var piece: Dictionary = made[id]
	var hidden: Dictionary = piece.hidden
	# Into our stance
	var at := PackedVector3Array()
	var bones: Array[PackedInt32Array] = []
	var weights: Array[PackedFloat32Array] = []
	for i in piece.at.size():
		var sum := Vector3.ZERO
		var all := 0.0
		var by := {}
		for bone: String in piece.much[i]:
			var share: float = piece.much[i][bone]
			sum += carry[bone] * piece.at[i] * share
			by[groups[bone]] = by.get(groups[bone], 0.0) + share
			all += share
		if all == 0.0: # a helper that nothing uses
			by[Body.HEAD] = 1.0
			all = 1.0
		at.append(sum / all)
		var order := by.keys()
		order.sort_custom(func(a: int, b: int) -> bool: return by[a] > by[b])
		order.resize(mini(4, order.size()))
		var four := 0.0
		for bone: int in order:
			four += by[bone]
		var one := PackedInt32Array([0, 0, 0, 0])
		var two := PackedFloat32Array([0, 0, 0, 0])
		for k in order.size():
			one[k] = order[k]
			two[k] = by[order[k]] / four
		bones.append(one)
		weights.append(two)
	piece.at = at
	_ways(piece)
	# Corners that differ in place or on the picture, and the patches
	var number := {}
	var tool := {"at": PackedVector3Array(), "way": PackedVector3Array(), "uv": PackedVector2Array(), "bones": PackedInt32Array(), "weights": PackedFloat32Array()}
	var patches := {}
	for t in piece.threes.size() / 3:
		var key: Array[String] = []
		for other: String in hidden:
			if range(3).all(func(k: int) -> bool: return hidden[other][piece.threes[t * 3 + k].x] == 1):
				key.append(other)
		var name := ",".join(key)
		if not patches.has(name):
			patches[name] = PackedInt32Array()
		for k in 3:
			var one: Vector2i = piece.threes[t * 3 + k]
			if not number.has(one):
				number[one] = number.size()
				tool.at.append(piece.at[one.x])
				tool.way.append(piece.way[one.x])
				tool.uv.append(piece.uv[one.y])
				tool.bones.append_array(bones[one.x])
				tool.weights.append_array(weights[one.x])
			patches[name].append(number[one])
	var out := Cloth.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = tool.at
	arrays[Mesh.ARRAY_NORMAL] = tool.way
	arrays[Mesh.ARRAY_TEX_UV] = tool.uv
	arrays[Mesh.ARRAY_BONES] = tool.bones
	arrays[Mesh.ARRAY_WEIGHTS] = tool.weights
	var whole := PackedInt32Array()
	for name: String in patches:
		whole.append_array(patches[name])
	arrays[Mesh.ARRAY_INDEX] = whole
	var surface := SurfaceTool.new()
	surface.create_from_arrays(arrays)
	surface.generate_tangents()
	arrays[Mesh.ARRAY_TANGENT] = surface.commit_to_arrays()[Mesh.ARRAY_TANGENT]
	assert(arrays[Mesh.ARRAY_TANGENT].size() == tool.at.size() * 4)
	arrays[Mesh.ARRAY_INDEX] = null
	out.corners = arrays
	for name: String in patches:
		out.hidden_by.append(PackedStringArray(name.split(",", false)))
		out.patches.append(patches[name])
	var box := AABB(tool.at[0], Vector3.ZERO)
	for spot: Vector3 in tool.at:
		box = box.expand(spot)
	print(id, " ", whole.size() / 3, " triangles in ", patches.size(), " patches, ", box, " saved ", ResourceSaver.save(out, "res://assets/people/Own_%s.res" % id, ResourceSaver.FLAG_COMPRESS))
