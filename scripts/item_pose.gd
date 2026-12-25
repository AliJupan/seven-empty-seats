class_name ItemPose
## How things are turned on their pictures, for tools/bake_icons.gd and tools/items.gd

const TURNS := {"axe": 1, "crowbar": 1, "pistol": 2, "pick": 1, "spear": 1, "torch": 1, "bow": 1, "hammer": 1, "knife": 1, "machete": 1, "bat": 1, "sledge": 1, "arrow": 3, "rod": 3, "planks": 3, "splint": 3, "pack": 4, "rucksack": 4, "wall": 5, "slit": 5, "gate": 5, "door": 5, "snare": 5, "hat": 6, "shirt": 6, "jeans": 6, "boots": 6}


static func of(id: String) -> Basis:
	match TURNS.get(id, 0):
		1: return Basis(Vector3.BACK, -PI / 4) * Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.BACK, PI / 2)
		2: return Basis(Vector3.BACK, 0.25) * Basis(Vector3.UP, PI / 2)
		3: return Basis(Vector3.BACK, -PI / 4) * Basis(Vector3.RIGHT, 1.15)
		4: return Basis(Vector3.RIGHT, 0.2) * Basis(Vector3.UP, 0.5)
		5: return Basis(Vector3.RIGHT, 0.2) * Basis(Vector3.UP, -0.5)
		6: return Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.UP, PI + 0.35)
	return Basis(Vector3.RIGHT, 0.6) * Basis(Vector3.UP, -0.65)
