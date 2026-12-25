class_name Items
## Everything that fits in a backpack, and where it is found.

const ALL := {
	"beans": {"name": "Canned beans", "food": 38.0},
	"soup": {"name": "Canned soup", "food": 30.0},
	"bread": {"name": "Dry bread", "food": 20.0},
	"chocolate": {"name": "Chocolate", "food": 14.0},
	"roast": {"name": "Roast meat", "food": 30.0},
	"fried_fish": {"name": "Fried fish", "food": 18.0},
	"baked": {"name": "Baked potato", "food": 16.0},
	"potato": {"name": "Potato", "stack": 3},
	"meat": {"name": "Raw meat"},
	"fish": {"name": "Raw fish"},
	"bandage": {"name": "Bandage", "health": 35.0},
	"medkit": {"name": "First aid kit", "health": 80.0},
	"medicine": {"name": "Medicine", "cures": true},
	"splint": {"name": "Splint", "splint": true},
	"clothes": {"name": "Warm clothes", "wear": true},
	"hat": {"name": "Woolen hat", "basic": true},
	"shirt": {"name": "Plaid shirt", "basic": true},
	"jeans": {"name": "Jeans", "basic": true},
	"boots": {"name": "Boots", "basic": true},
	"armor": {"name": "Body armor", "gear": true},
	"rucksack": {"name": "Rucksack", "gear": true},
	"pack": {"name": "Army backpack", "gear": true},
	"coat": {"name": "Conductor's coat", "gear": true},
	"pick": {"name": "Pickaxe", "weapon": true},
	"axe": {"name": "Axe", "weapon": true},
	"hammer": {"name": "Hammer", "weapon": true},
	"knife": {"name": "Knife", "weapon": true},
	"machete": {"name": "Machete", "weapon": true},
	"bat": {"name": "Baseball bat", "weapon": true},
	"sledge": {"name": "Sledgehammer", "weapon": true},
	"spear": {"name": "Spear", "weapon": true},
	"torch": {"name": "Torch", "weapon": true},
	"bow": {"name": "Bow", "weapon": true},
	"arrow": {"name": "Arrow", "stack": 12},
	"pistol": {"name": "Pistol", "weapon": true},
	"rounds": {"name": "Rounds", "stack": 12, "gives": 3},
	"wood": {"name": "Firewood"},
	"cloth": {"name": "Cloth", "stack": 5},
	"nails": {"name": "Nails", "stack": 12, "gives": 4},
	"planks": {"name": "Planks", "stack": 4},
	"stone": {"name": "Stone", "stack": 3},
	"iron": {"name": "Iron ore", "stack": 4},
	"plate": {"name": "Iron plate", "stack": 2},
	"hide": {"name": "Hide"},
	"old_radio": {"name": "Broken radio"},
	"radio": {"name": "Radio", "listen": true},
	"battery": {"name": "Car battery"},
	"wheel": {"name": "Wheel"},
	"fuel": {"name": "Can of fuel"},
	"ram": {"name": "Ram for the car"},
	"big_tank": {"name": "Bigger tank"},
	"chains": {"name": "Snow chains"},
	"muffler": {"name": "Muffler"},
	"spikes": {"name": "Spike trap", "place": true},
	"chest": {"name": "Chest", "place": true},
	"snare": {"name": "Snare", "place": true},
	"rod": {"name": "Fishing rod"},
	"door": {"name": "Door"},
	"campfire": {"name": "Campfire"},
	"wall": {"name": "Wall"},
	"slit": {"name": "Wall with a slit"},
	"gate": {"name": "Gate"},
	"lure": {"name": "Alarm"},
	"lamp": {"name": "Lamp"},
	"roof": {"name": "Roof"},
	"bed": {"name": "Bed"},
	"planter": {"name": "Potato bed"},
}

## What a place can hold. The first number is how often it comes up.
const FOUND := {
	"kitchen": [[4, "beans"], [5, "soup"], [5, "bread"], [2, "chocolate"], [3, "wood"], [2, "potato"], [2, "knife"], [5, ""]],
	"wardrobe": [[3, "bandage"], [1, "medicine"], [2, "clothes"], [1, "chocolate"], [1, "wood"], [5, "cloth"], [2, "nails"], [1, "bat"], [2, ""]],
	"woodbox": [[6, "wood"], [4, "nails"], [1, ""]],
	"attic": [[2, "hammer"], [1, "bat"], [1, "sledge"], [3, "cloth"], [2, "nails"], [2, "clothes"], [1, "chocolate"], [2, "bandage"], [1, "rounds"], [1, "axe"], [2, "old_radio"], [4, ""]],
	"medicine": [[6, "bandage"], [4, "medicine"], [2, "medkit"], [3, "cloth"], [1, "chocolate"], [3, ""]],
	"locker": [[4, "rounds"], [3, "old_radio"], [2, "clothes"], [2, "bandage"], [1, "chocolate"], [3, ""]],
	"safe": [[1, "rounds"]],
	"shelf": [[5, "beans"], [5, "soup"], [4, "bread"], [3, "chocolate"], [3, "potato"], [11, ""]],
	"timber": [[8, "wood"], [4, "nails"], [1, ""]],
	"tools": [[2, "sledge"], [2, "machete"], [3, "nails"], [2, "wood"], [3, "fuel"], [2, "old_radio"]],
	"car": [[3, "chocolate"], [2, "bandage"], [1, "wood"], [1, "clothes"], [1, "beans"], [3, "nails"], [2, "cloth"], [4, "fuel"], [3, ""]],
	"crash": [[5, "rounds"], [2, "chocolate"], [2, "cloth"], [1, ""]],
	"armory": [[1, "rounds"]],
	"ammunition": [[2, "machete"], [5, "rounds"], [2, "old_radio"], [2, "beans"], [2, "bandage"], [2, "nails"], [2, "fuel"], [1, ""]],
	"infirmary": [[2, "medkit"], [3, "medicine"], [5, "bandage"], [2, "cloth"], [1, ""]],
	"miner": [[2, "sledge"], [3, "iron"], [2, "nails"], [2, "torch"], [2, "bandage"], [1, "splint"]],
	"luggage": [[4, "clothes"], [4, "cloth"], [3, "chocolate"], [2, "bandage"], [1, "medicine"], [1, "rounds"]],
	"freight": [[3, "beans"], [3, "soup"], [2, "fuel"], [2, "nails"], [2, "medkit"]],
	"engineer": [[3, "nails"], [2, "battery"], [2, "medicine"], [2, "chocolate"]],
	"supply": [[3, "beans"], [2, "medicine"], [2, "chocolate"], [3, "rounds"], [2, "bandage"], [3, "nails"], [2, "clothes"], [2, "fuel"]],
}
## What is certain to be there
const ALWAYS := {"miner": ["pick"], "freight": ["coat"], "engineer": ["radio"], "safe": ["pistol"], "tools": ["axe", "hammer"], "crash": ["pack", "medkit"], "armory": ["armor", "pistol"], "infirmary": ["medkit"], "supply": ["medkit", "fuel", "beans", "beans"]}
const DRAWS := {"kitchen": 2, "wardrobe": 2, "woodbox": 3, "car": 2, "attic": 2, "medicine": 2, "locker": 2, "safe": 3, "shelf": 2, "timber": 3, "tools": 2, "crash": 3, "armory": 3, "ammunition": 3, "infirmary": 3, "supply": 5, "miner": 4, "luggage": 4, "freight": 5, "engineer": 3}


static func find(kind: String, dice: RandomNumberGenerator) -> Array[String]:
	var found: Array[String] = []
	found.assign(ALWAYS.get(kind, []))
	var total := 0
	for entry: Array in FOUND[kind]:
		total += entry[0]
	for i in DRAWS[kind]:
		var roll := dice.randi_range(1, total)
		for entry: Array in FOUND[kind]:
			roll -= entry[0]
			if roll <= 0:
				if entry[1] != "":
					for n: int in ALL[entry[1]].get("gives", 1):
						found.append(entry[1])
				break
	return found


## "Canned beans, 2 Firewood"
static func list(ids: Array[String]) -> String:
	var counts := {}
	for id in ids:
		counts[id] = counts.get(id, 0) + 1
	var words: Array[String] = []
	for id: String in counts:
		words.append(ALL[id].name if counts[id] == 1 else "%d x %s" % [counts[id], ALL[id].name])
	return ", ".join(words)
