class_name Recipes
## What can be made by hand from what is in the backpack.

const ALL := {
	"roast": {"needs": {"meat": 1}, "makes": 1, "fire": true},
	"fried_fish": {"needs": {"fish": 1}, "makes": 1, "fire": true},
	"baked": {"needs": {"potato": 1}, "makes": 1, "fire": true},
	"planks": {"needs": {"wood": 1}, "makes": 3},
	"nails": {"needs": {"iron": 1}, "makes": 4, "fire": true},
	"plate": {"needs": {"iron": 2}, "makes": 1, "fire": true},
	"cloth": {"needs": {"hide": 1}, "makes": 3},
	"bandage": {"needs": {"cloth": 2}, "makes": 1},
	"splint": {"needs": {"planks": 1, "cloth": 1}, "makes": 1},
	"clothes": {"needs": {"cloth": 5}, "makes": 1},
	"hammer": {"needs": {"wood": 1, "stone": 1}, "makes": 1},
	"axe": {"needs": {"wood": 1, "stone": 2, "cloth": 1}, "makes": 1},
	"knife": {"needs": {"iron": 1, "cloth": 1}, "makes": 1, "fire": true},
	"machete": {"needs": {"iron": 3, "cloth": 1}, "makes": 1, "fire": true},
	"bat": {"needs": {"wood": 2, "nails": 4, "cloth": 1}, "makes": 1},
	"sledge": {"needs": {"wood": 1, "iron": 4}, "makes": 1, "fire": true},
	"spear": {"needs": {"planks": 2, "nails": 2, "cloth": 1}, "makes": 1},
	"bow": {"needs": {"planks": 2, "cloth": 2}, "makes": 1},
	"arrow": {"needs": {"planks": 1, "nails": 1}, "makes": 4},
	"torch": {"needs": {"wood": 1, "cloth": 1}, "makes": 2},
	"radio": {"needs": {"old_radio": 1, "battery": 1, "nails": 2}, "makes": 1},
	"ram": {"needs": {"iron": 3, "planks": 4, "nails": 6}, "makes": 1, "fire": true},
	"big_tank": {"needs": {"iron": 3, "nails": 4, "fuel": 1}, "makes": 1, "fire": true},
	"chains": {"needs": {"iron": 2, "nails": 8}, "makes": 1, "fire": true},
	"muffler": {"needs": {"iron": 2, "nails": 3, "cloth": 3}, "makes": 1, "fire": true},
	"campfire": {"needs": {"stone": 4, "wood": 1}, "makes": 1, "built": true},
	"wall": {"needs": {"planks": 3, "nails": 1}, "makes": 1, "built": true},
	"slit": {"needs": {"planks": 3, "nails": 2}, "makes": 1, "built": true},
	"gate": {"needs": {"planks": 5, "nails": 3}, "makes": 1, "built": true},
	"roof": {"needs": {"planks": 3, "nails": 1}, "makes": 1, "built": true},
	"bed": {"needs": {"planks": 3, "nails": 2, "cloth": 2}, "makes": 1, "built": true},
	"planter": {"needs": {"planks": 4, "nails": 2, "cloth": 2}, "makes": 1, "built": true},
	"spikes": {"needs": {"planks": 3, "nails": 3}, "makes": 1, "built": true},
	"lure": {"needs": {"iron": 1, "planks": 1, "nails": 3}, "makes": 1, "built": true},
	"lamp": {"needs": {"iron": 1, "planks": 1, "nails": 2}, "makes": 1, "built": true},
	"snare": {"needs": {"planks": 1, "nails": 1, "cloth": 1}, "makes": 1, "built": true},
	"rod": {"needs": {"planks": 1, "nails": 1, "cloth": 2}, "makes": 1},
	"chest": {"needs": {"planks": 5, "nails": 4}, "makes": 1, "built": true},
	"door": {"needs": {"planks": 5, "nails": 4}, "makes": 1, "built": true},
}


## Cooking needs a burning stove.
static func needs_fire(id: String) -> bool:
	return ALL[id].get("fire", false)


static func can_make(id: String, bag: Bag) -> bool:
	for need: String in ALL[id].needs:
		if bag.count(need) < ALL[id].needs[need]:
			return false
	return true


## These aren't made for the backpack, but built where they stand.
static func is_built(id: String) -> bool:
	return ALL[id].get("built", false)


## Nails don't go in by hand.
static func needs_hammer(id: String) -> bool:
	return is_built(id) and ALL[id].needs.has("nails")


## Uses up what it takes, or nothing when something is missing
static func spend(id: String, bag: Bag) -> bool:
	if not can_make(id, bag):
		return false
	for need: String in ALL[id].needs:
		for i: int in ALL[id].needs[need]:
			bag.take(need)
	return true


## All or nothing: without room for the result, nothing is used up.
static func make(id: String, bag: Bag, more := 0) -> bool:
	var before := bag.to_dict()
	if not spend(id, bag):
		return false
	for i: int in ALL[id].makes + more:
		if not bag.add(id):
			bag.from_dict(before)
			return false
	return true


## "3 x Planks, 3 x Nails"
static func text(id: String) -> String:
	var ids: Array[String] = []
	for need: String in ALL[id].needs:
		for i: int in ALL[id].needs[need]:
			ids.append(need)
	return Items.list(ids) + (", by a fire" if needs_fire(id) else "")
