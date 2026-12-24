class_name Bag
extends RefCounted
## The backpack, or a chest: how many of each item.

signal changed

var counts := {}
var most := Config.BAG_SIZE


## Places taken. Small things share one.
func size() -> int:
	var all := 0
	for id: String in counts:
		all += ceili(float(counts[id]) / Items.ALL[id].get("stack", 1))
	return all


func count(id: String) -> int:
	return counts.get(id, 0)


## False when it is full
func add(id: String) -> bool:
	if size() >= most and count(id) % int(Items.ALL[id].get("stack", 1)) == 0:
		return false
	counts[id] = count(id) + 1
	changed.emit()
	return true


func take(id: String) -> bool:
	if count(id) == 0:
		return false
	counts[id] -= 1
	if counts[id] == 0:
		counts.erase(id)
	changed.emit()
	return true


## The food that fills you up with the least waste, or ""
func meal(hungry_for: float) -> String:
	var best := ""
	var least := INF
	for id: String in counts:
		if not Items.ALL[id].has("food"):
			continue
		var gap := hungry_for - float(Items.ALL[id].food)
		var waste := gap if gap >= 0 else 100.0 - gap
		if waste < least:
			least = waste
			best = id
	return best


func to_dict() -> Dictionary:
	return counts.duplicate()


func from_dict(data: Dictionary) -> void:
	counts.clear()
	for id: String in data:
		counts[id] = int(data[id])
	changed.emit()
