class_name ItemShapes
## What each item looks like when it lies on the ground, and on its picture in
## the backpack (made by tools/bake_icons.gd). All stand on y = 0.

const BAKED: Array[String] = [
	"pick", "spear", "torch", "bow", "knife", "machete", "bat", "sledge", "hammer", "arrow", "one_arrow",
	"beans", "soup", "bread", "chocolate", "roast", "meat", "fish", "fried_fish", "potato", "baked", "bandage", "medicine", "splint",
	"clothes", "coat", "armor", "cloth", "rounds", "wood", "planks", "nails", "stone", "iron", "hide", "plate",
	"radio", "old_radio", "battery", "wheel", "fuel", "ram", "big_tank", "chains", "muffler", "rod",
]

static var _made := {}


static func of(id: String) -> Mesh:
	if not _made.has(id):
		_made[id] = _make(id)
	return _made[id]


static func _make(id: String) -> Mesh:
	match id:
		"medkit": return Models.of("first_aid")
		"pistol", "axe", "crowbar": return Models.of(id)
		"hat", "shirt", "jeans", "boots": return Wear.mesh(id)
		"rucksack": return Figure._backpack(false)
		"chest", "spikes", "snare":
			var thing := Placing.make(id)
			var mesh: Mesh = thing.find_children("*", "MeshInstance3D", true, false)[0].mesh
			thing.free()
			return mesh
	if id in BAKED:
		return _baked(id)
	return drawn(id)


## From assets/items, where tools/bake_items.gd puts them: working one out
## takes so long that the game would stop for a moment
static func _baked(id: String) -> Mesh:
	var mesh: ArrayMesh = load("res://assets/items/%s.res" % id)
	var paints: Array = mesh.get_meta("paints")
	for i in paints.size():
		mesh.surface_set_material(i, Paints.again(paints[i]))
	return mesh


static func drawn(id: String) -> ArrayMesh:
	var kit := MeshKit.new()
	_draw(kit, id)
	return kit.build()


## How it lies on the ground
static func lying(id: String) -> Transform3D:
	match id:
		"pistol": return Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.1, 0.02, 0.1))
		"axe", "crowbar", "pick", "spear", "torch", "hammer", "knife", "machete", "bat", "sledge": return Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.07, 0.03, 0.2))
		"bow": return Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.07, 0.03, 0))
		"rucksack": return Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.36, 1.2))
		"pack": return Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.36, 1.2))
		"hat": return Transform3D(Basis(), Vector3(0, -1.61, 0))
		"shirt": return Transform3D(Basis.from_scale(Vector3(1, 0.3, 1)) * Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.05, -1.2)) # flat on its back
		"jeans": return Transform3D(Basis.from_scale(Vector3(1, 0.3, 1)) * Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.05, -0.6))
	return Transform3D()


static func _draw(kit: MeshKit, id: String) -> void:
	match id:
		"pack": kit.piece("army pack", Transform3D(), Wear.army_pack)
		"pick", "spear", "torch", "bow", "knife", "machete", "bat", "sledge", "hammer", "arrow", "one_arrow": ToolModels.draw(kit, id)
		_:
			if not GoodsModels.draw(kit, id) and not GearModels.draw(kit, id):
				_thing(kit, id)


## What is built stands there as it is, only smaller
static func _thing(kit: MeshKit, id: String) -> void:
	var wood := Paints.photo("planks", Color(0.5, 0.37, 0.23), 1.0)
	match id:
		"door":
			kit.round_box(Vector3(0, 0.5, 0), Vector3(0.48, 1.0, 0.04), 0.008, wood)
			for y: float in [0.28, 0.72]:
				kit.round_box(Vector3(0, y, 0.022), Vector3(0.34, 0.32, 0.012), 0.004, Paints.photo("planks", Color(0.4, 0.28, 0.17)))
			Figure._ball(kit, Vector3(0.18, 0.5, 0.04), Vector3.ONE * 0.04, Paints.plain(Color(0.75, 0.6, 0.25), 0.3))
