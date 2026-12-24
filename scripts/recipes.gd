class_name Recipes
## What can be made by hand from what is in the backpack.

const ALL := {
	"planks": {"needs": {"wood": 1}, "makes": 3},
	"bandage": {"needs": {"cloth": 2}, "makes": 1},
	"clothes": {"needs": {"cloth": 5}, "makes": 1},
	"spear": {"needs": {"planks": 2, "nails": 2, "cloth": 1}, "makes": 1},
	"spikes": {"needs": {"planks": 3, "nails": 3}, "makes": 1},
	"chest": {"needs": {"planks": 5, "nails": 4}, "makes": 1},
	"door": {"needs": {"planks": 5, "nails": 4}, "makes": 1},
}


static func can_make(id: String, bag: Bag) -> bool:
	for need: String in ALL[id].needs:
		if bag.count(need) < ALL[id].needs[need]:
			return false
	return true


## All or nothing: without room for the result, nothing is used up.
static func make(id: String, bag: Bag, more := 0) -> bool:
	if not can_make(id, bag):
		return false
	var before := bag.to_dict()
	for need: String in ALL[id].needs:
		for i: int in ALL[id].needs[need]:
			bag.take(need)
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
	return Items.list(ids)
