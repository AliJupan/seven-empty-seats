class_name Items
## Everything that fits in a backpack, and where it is found.

const ALL := {
	"beans": {"name": "Canned beans", "food": 38.0},
	"soup": {"name": "Canned soup", "food": 30.0},
	"bread": {"name": "Dry bread", "food": 20.0},
	"chocolate": {"name": "Chocolate", "food": 14.0},
	"bandage": {"name": "Bandage", "health": 35.0},
	"clothes": {"name": "Warm clothes", "wear": true},
	"wood": {"name": "Firewood"},
	"cloth": {"name": "Cloth", "stack": 5},
	"nails": {"name": "Nails", "stack": 12, "gives": 4},
	"planks": {"name": "Planks", "stack": 4},
	"spikes": {"name": "Spike trap", "place": true},
	"chest": {"name": "Chest", "place": true},
	"door": {"name": "Door"},
}

## What a place can hold. The first number is how often it comes up.
const FOUND := {
	"kitchen": [[4, "beans"], [5, "soup"], [5, "bread"], [2, "chocolate"], [3, "wood"], [7, ""]],
	"wardrobe": [[3, "bandage"], [2, "clothes"], [1, "chocolate"], [1, "wood"], [5, "cloth"], [2, "nails"], [3, ""]],
	"woodbox": [[6, "wood"], [4, "nails"], [1, ""]],
	"car": [[3, "chocolate"], [2, "bandage"], [1, "wood"], [1, "clothes"], [1, "beans"], [3, "nails"], [2, "cloth"], [3, ""]],
}
const DRAWS := {"kitchen": 2, "wardrobe": 2, "woodbox": 3, "car": 2}


static func find(kind: String, dice: RandomNumberGenerator) -> Array[String]:
	var found: Array[String] = []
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
