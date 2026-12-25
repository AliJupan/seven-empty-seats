class_name Wear
## What the survivor has on, as one sees it. The cloth is cut to their body by
## tools/bake_clothes.gd.

const SHEEN := {"jacket": 0.62, "gloves": 0.6, "hands": 0.6, "head": 0.62, "boots": 0.55, "hair": 0.6} # how rough. Others are of wool
## Worn from the start, over the underwear. Each is an item as well.
const BASICS: Array[String] = ["hat", "shirt", "jeans", "boots"]
## Warm clothes, in the order they are put on
const LAYERS: Array[String] = ["jacket", "trousers", "scarf"]
const LAYER_NAMES := {"jacket": "Padded jacket", "trousers": "Thick trousers and gloves", "scarf": "Scarf"}
const OWN := "res://assets/people/Delivery_Male_01_alive_%s_%s.res"
## What shows in their place
const BARE := {"hat": "hair", "shirt": "under_top", "jeans": "under_legs", "boots": "under_feet"}
## What has the picture of the body or of the head
const CUT := {"hands": "body", "shirt": "body", "jeans": "body", "boots": "body", "head": "head", "hat": "head"}

static var _made := {}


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


static func mesh(piece: String) -> Mesh:
	var under := piece.begins_with("under")
	if not _made.has(piece):
		var out: ArrayMesh = load("res://assets/people/Wear_%s.res" % piece).duplicate()
		var paint := StandardMaterial3D.new()
		var own: String = CUT.get(piece, "body" if piece == "coat" else "")
		paint.albedo_texture = load(OWN % [own, "color"] if CUT.has(piece) and piece != "head" else "res://assets/people/Wear_%s_color.res" % ("under" if under else piece))
		paint.normal_enabled = true
		paint.normal_texture = load(OWN % [own, "normal"] if own != "" else "res://assets/people/Wear_%s_normal.res" % ("under" if under else piece))
		paint.roughness = SHEEN.get(piece, 0.92)
		paint.metallic_specular = 0.3
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED # one sees into sleeves and hems
		out.surface_set_material(0, paint)
		_made[piece] = out
	return _made[piece]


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
