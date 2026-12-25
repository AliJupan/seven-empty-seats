class_name Wear
## What the survivor has on, as one sees it. The cloth is cut to their body by
## tools/bake_clothes.gd.

const SHEEN := {"jacket": 0.62, "gloves": 0.6} # how rough. Others are of wool

static var _made := {}


## The pieces to show for so many warm clothes and what is worn for good
static func pieces(clothes: int, gear: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if gear.has("coat"): # over the jacket
		out.append("coat")
	elif clothes >= 1:
		out.append("jacket")
	if clothes >= 2:
		out.append("trousers")
		out.append("gloves")
	if clothes >= 3:
		out.append("scarf")
	if gear.has("armor"):
		out.append("vest")
	return out


static func mesh(piece: String) -> Mesh:
	if not _made.has(piece):
		var out: ArrayMesh = load("res://assets/people/Wear_%s.res" % piece).duplicate()
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = load("res://assets/people/Wear_%s_color.res" % piece)
		paint.normal_enabled = true
		paint.normal_texture = load("res://assets/people/Wear_%s_normal.res" % piece) if piece != "coat" else load("res://assets/people/Delivery_Male_01_alive_body_normal.res")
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
