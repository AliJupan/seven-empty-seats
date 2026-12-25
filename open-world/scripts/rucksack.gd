class_name Rucksack
extends RefCounted
## The rules of what one carries things in: pockets at first, then a rucksack
## or the army's backpack. Only one can be worn, and it is part of the
## player's gear. Whoever has none finds one before long.

const KINDS: Array[String] = ["pack", "rucksack"] # the bigger one first

static var at_start := false # tests begin with a rucksack

var vain := 0 # places searched for one without finding it


## The one that is worn, or ""
static func worn(gear: Dictionary) -> String:
	for id in KINDS:
		if gear.has(id):
			return id
	return ""


## Places for things, without those that skills add
static func places(gear: Dictionary) -> int:
	match worn(gear):
		"pack": return Config.BAG_SIZE + Config.PACK_ROOM
		"rucksack": return Config.BAG_SIZE
	return Config.POCKETS


static func full(gear: Dictionary) -> String:
	return "Your pockets are full. A rucksack would help" if worn(gear) == "" else "Your backpack is full"


## Whether this search finds one: only where people keep them, and only for
## those who have none
func finds(where: String, gear: Dictionary) -> bool:
	if where not in Config.RUCKSACK_IN or worn(gear) != "":
		return false
	vain += 1
	if vain < Config.RUCKSACK_SURE and randf() > Config.RUCKSACK_CHANCE:
		return false
	vain = 0
	return true


## Takes out what no longer fits. Food and bandages stay longest, and the
## weapon in the hand is never taken.
static func spill(bag: Bag, weapon: String) -> Dictionary:
	var order := Items.ALL.keys()
	order.reverse()
	var rest := {}
	for id: String in order:
		while bag.size() > bag.most and bag.count(id) > (1 if id == weapon else 0) and bag.take(id):
			rest[id] = rest.get(id, 0) + 1
	return rest


## Reads what the player saved, and fits the gear to it
func from_dict(data: Dictionary, gear: Dictionary) -> void:
	if not data.has("without_pack") and worn(gear) == "": # before 0.44.0 everybody had one
		gear.rucksack = true
	vain = int(data.get("without_pack", 0))
