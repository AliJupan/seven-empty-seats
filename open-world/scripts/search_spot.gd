class_name SearchSpot
extends Node3D
## Something to look through: a cupboard, a wardrobe, a box or a car.

const NAMES := {"kitchen": "the cupboard", "wardrobe": "the wardrobe", "woodbox": "the wood box", "car": "the car", "attic": "the chest of drawers",
	"medicine": "the medicine", "locker": "the locker", "safe": "the gun safe", "shelf": "the shelf", "timber": "the timber", "tools": "the tools",
	"crash": "the wreck", "armory": "the weapon crate", "ammunition": "the army crate", "infirmary": "the medical chest", "supply": "the supplies",
	"miner": "the miner's chest", "luggage": "the luggage", "freight": "the freight", "engineer": "the engineer's chest"}
const NOTES: Array[String] = ["kitchen", "wardrobe", "attic", "locker", "car"] # where someone may have left one

var kind := ""
var holds: Array[String] = []
var searched := false
var locked := false # behind something that must be opened first
var room := Rect2() # only from in here. Empty for what stands outside


func _init(what: String, seed_number: int, inside := Rect2()) -> void:
	kind = what
	room = inside
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("%s %d" % [what, seed_number])
	holds = Items.find(what, dice)
	add_to_group("usable")
	add_to_group("spots")


func to_dict() -> Dictionary:
	return {"searched": searched, "holds": holds.duplicate()}


func from_dict(data: Dictionary) -> void:
	searched = data.searched
	holds.assign(data.holds)


func middle() -> Vector3:
	return global_position


func can_use(player: Player) -> bool:
	var at := player.global_position
	return not locked and not (searched and holds.is_empty()) and (not room.has_area() or room.has_point(Vector2(at.x, at.z)))


func prompt(_player: Player) -> String:
	return "Hold E: take the rest (%s)" % Items.list(holds) if searched else "Hold E: search " + NAMES[kind]


func time() -> float:
	return 0.4 if searched else Config.SAFE_TIME if kind in ["safe", "armory"] else Config.SEARCH_TIME


func use(player: Player) -> void:
	if not searched and (kind == "safe" or (kind in NOTES and randf() < Config.RUMOR_CHANCE)):
		var note := player.tracks.world.tell_rumor(player)
		if note != "":
			player.says.emit(note)
	if not searched and player.rucksack.finds(kind, player.gear):
		holds.push_front("rucksack")
	searched = true
	Noises.make(get_tree(), global_position, Config.NOISE_SEARCH * player.hands())
	var taken: Array[String] = []
	for id: String in Rucksack.KINDS:
		if id in holds and player.put_on_pack(id):
			holds.erase(id)
			taken.append(id)
	while not holds.is_empty() and player.bag.add(holds[0]):
		taken.append(holds.pop_front())
	if not taken.is_empty():
		player.says.emit("Found: " + Items.list(taken))
	if not holds.is_empty():
		player.says.emit(player.no_room())
	elif taken.is_empty():
		player.says.emit("Nothing useful")
