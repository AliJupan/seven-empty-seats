class_name OldSelf
## Whoever you were in the last game walks through the next world as a zombie,
## with the best of what they had.

const KEEPS := {"armor": 1, "coat": 1, "pick": 1, "pack": 1, "rucksack": 1, "pistol": 1, "rounds": 6, "axe": 1, "spear": 1, "machete": 1, "sledge": 1, "bat": 1, "knife": 1, "bow": 1, "arrow": 6, "medkit": 1, "bandage": 2, "clothes": 1} # at most

static var path := "user://old_self.json"


static func remember(player: Player, clock: DayClock) -> void:
	var had := {}
	for id: String in KEEPS:
		var many: int = player.bag.count(id) + (1 if player.gear.has(id) else 0)
		if many > 0:
			had[id] = mini(many, KEEPS[id])
	if had.is_empty():
		had.bandage = 1
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"day": clock.day, "holds": had}))


static func last() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary and data.has("holds") and data.has("day") else {}


## Somewhere in the first town. Returns what to tell the player, or ""
static func place(horde: Horde) -> String:
	var who := last()
	if who.is_empty():
		return ""
	for i in 300:
		var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var at := horde.player.global_position + way * randf_range(Config.OLD_SELF_NEAR, Config.OLD_SELF_FAR)
		if not horde.is_meadow(at):
			continue
		var zombie := horde.add(at, -1, "old")
		zombie.lives = minf(Config.OLD_SELF_MOST, zombie.lives + int(who.day) * Config.OLD_SELF_DAY)
		for id: String in who.holds:
			if Items.ALL.has(id):
				zombie.holds[id] = int(who.holds[id])
		return "Whoever you were before wanders in the %s of this town, with what they had" % Horde.side_of(way)
	return ""
