class_name FishHole
extends Node3D
## A hole in the ice of a lake.

var caught := 0
var since := 0.0 # when the first of them was caught


func _init() -> void:
	add_to_group("usable")
	add_to_group("holes")


func to_dict() -> Dictionary:
	return {"caught": caught, "since": since}


func from_dict(data: Dictionary) -> void:
	caught = int(data.caught)
	since = float(data.since)


func middle() -> Vector3:
	return global_position + Vector3.UP * 0.5


func can_use(_player: Player) -> bool:
	return true


## Why there is nothing to do here, or ""
func why_not(player: Player) -> String:
	if player.bag.count("rod") == 0:
		return "A hole in the ice. You need a fishing rod"
	if _left(player) == 0:
		return "Nothing bites here any more today"
	return ""


func _left(player: Player) -> int:
	return Config.FISH_A_DAY if player.now - since > Weather.day_long() else Config.FISH_A_DAY - caught


func prompt(player: Player) -> String:
	var why := why_not(player)
	return "Hold E: fish" if why == "" else why


func time() -> float:
	return Config.FISH_TIME


func use(player: Player) -> void:
	if player.bag.size() >= player.bag.most:
		player.says.emit("Your backpack is full")
		return
	if player.now - since > Weather.day_long():
		since = player.now
		caught = 0
	if randf() < Config.FISH_CHANCE:
		caught += 1
		player.bag.add("fish")
		player.says.emit("Found: Raw fish")
		player.practise("survivor", "hunt")
	else:
		player.says.emit("It got away")
