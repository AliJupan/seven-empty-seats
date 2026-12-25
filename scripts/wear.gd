class_name Wear
## What the survivor has on, as one sees it. Body and clothes come from
## MakeHuman (tools/bake_survivor.gd). The vest and the scarf are our own
## (tools/bake_clothes.gd).

const SHEEN := {"skin": 0.6, "eyes": 0.12, "gloves": 0.6, "boots": 0.5, "hair": 0.6, "beard": 0.7, "brows": 0.7, "lashes": 0.7} # how rough. Others are of cloth
## Worn from the start, over the underwear. Each is an item as well.
const BASICS: Array[String] = ["hat", "shirt", "jeans", "boots"]
## Warm clothes, in the order they are put on
const LAYERS: Array[String] = ["jacket", "trousers", "scarf"]
const LAYER_NAMES := {"jacket": "Padded jacket", "trousers": "Thick trousers and gloves", "scarf": "Scarf"}
## What shows in their place
const BARE := {"hat": "hair", "shirt": "", "jeans": "under_legs", "boots": "under_feet"}
## What is always there. The undershirt shows in the neck of the shirt.
const BODY: Array[String] = ["skin", "eyes", "brows", "lashes", "beard", "under_top"]
const OURS: Array[String] = ["vest", "scarf"]
const HOLES: Array[String] = ["hair", "beard", "brows", "lashes", "eyes"] # and what is clear

static var _made := {}
static var _paints := {}


## The pieces to show over the basics, for these layers and what is worn for good
static func pieces(layers: Array, gear: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if gear.has("coat"): # over the jacket
		out.append("coat")
	elif "jacket" in layers:
		out.append("jacket")
	if "trousers" in layers:
		out.append("trousers")
		out.append("gloves")
	if "scarf" in layers:
		out.append("scarf")
	if gear.has("armor"):
		out.append("vest")
	return out


## The body and the first clothes, without those that were taken off
static func basics(lacks: Array, over: Array) -> Array[String]:
	var out: Array[String] = BODY.duplicate()
	for id in BASICS:
		if id in lacks:
			if BARE[id] != "" and not (id == "jeans" and "trousers" in over):
				out.append(BARE[id])
		elif not (id == "jeans" and "trousers" in over): # those are pulled on in their place
			out.append(id)
	return out


## A piece on its own
static func mesh(piece: String) -> Mesh:
	return shown(piece, [])


## A piece as it shows while the others are worn too: without what they hide
static func shown(piece: String, others: Array) -> Mesh:
	var cloth: Cloth = null
	var key := piece
	if piece not in OURS:
		cloth = load("res://assets/people/Own_%s.res" % piece)
		var hiders := cloth.hiders(others)
		hiders.sort()
		key += str(hiders)
	if not _made.has(key):
		var out: ArrayMesh = cloth.mesh(others) if cloth else load("res://assets/people/Wear_%s.res" % piece).duplicate()
		if out.get_surface_count() > 0:
			out.surface_set_material(0, _paint(piece))
		_made[key] = out
	return _made[key]


static func _paint(piece: String) -> Material:
	if not _paints.has(piece):
		var paint := StandardMaterial3D.new()
		var file := "res://assets/people/%s_%s_%s.res" % ["Wear" if piece in OURS else "Own", piece, "%s"]
		paint.albedo_texture = load(file % "color")
		if ResourceLoader.exists(file % "normal"):
			paint.normal_enabled = true
			paint.normal_texture = load(file % "normal")
		paint.roughness = SHEEN.get(piece, 0.92)
		paint.metallic_specular = 0.3
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED # one sees into sleeves and hems
		if piece in HOLES:
			paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			paint.alpha_scissor_threshold = 0.3
			paint.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
		_paints[piece] = paint
	return _paints[piece]


## The army's rucksack: taller and wider, with side pockets and a rolled mat
static func army_pack(kit: MeshKit) -> void:
	var cloth := Paints.cloth(Color(0.27, 0.27, 0.17))
	var patch := Paints.cloth(Color(0.18, 0.2, 0.12))
	var dark := Paints.cloth(Color(0.1, 0.1, 0.08))
	Figure._soft(kit, Vector3(0, 1.2, 0.27), Vector3(0.38, 0.6, 0.26), cloth)
	Figure._soft(kit, Vector3(0, 1.49, 0.26), Vector3(0.4, 0.15, 0.29), patch) # the lid
	Figure._soft(kit, Vector3(0, 1.1, 0.42), Vector3(0.27, 0.27, 0.11), patch)
	for side: float in [-1.0, 1.0]:
		Figure._soft(kit, Vector3(side * 0.225, 1.09, 0.27), Vector3(0.11, 0.28, 0.17), patch)
		Figure._soft(kit, Vector3(side * 0.225, 1.34, 0.27), Vector3(0.09, 0.17, 0.14), cloth)
		kit.box(Vector3(side * 0.1, 1.27, 0.405), Vector3(0.03, 0.5, 0.012), dark)
		kit.round_box(Vector3(side * 0.1, 1.3, 0.415), Vector3(0.042, 0.03, 0.012), 0.004, Paints.plain(Color(0.3, 0.3, 0.3), 0.4))
	Figure._round(kit, Vector3(0, 1.63, 0.26), Vector3(0.075, 0.5, 0.075), Paints.cloth(Color(0.33, 0.35, 0.27)), Basis(Vector3.BACK, PI / 2))
