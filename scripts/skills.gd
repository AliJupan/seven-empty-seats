class_name Skills
extends RefCounted
## What the survivor is good at: five skills, each a number from 1 to 10.
## Some points are spent before the game starts, and more are earned by
## surviving. Every single point makes everything about its skill a bit better.
## What a level does is in Config.SKILLS.

const NAMES := {"fighter": "Fighter", "runner": "Runner", "quiet": "Quiet", "survivor": "Survivor", "builder": "Builder"}
const LOWEST := 1
const HIGHEST := 10
## From before there were numbers, when each skill had three steps
const OLD := {
	"fighter": ["easy_blows", "heavy_blows", "tough"], "runner": ["deep_breath", "second_wind", "fast"],
	"quiet": ["light_feet", "soft_run", "quiet_hands"], "survivor": ["small_appetite", "winter_child", "good_healer"],
	"builder": ["quick_hands", "carpenter", "big_pack"],
}

## The choice at the start of the last game, offered again in the next
static var last := {}

var levels := {}
var earned := 0
var kept := {} # what can't be given back


func _init(from := {}) -> void:
	for id: String in NAMES:
		levels[id] = int(from.get(id, LOWEST))


func spent() -> int:
	var sum := 0
	for id: String in levels:
		sum += levels[id] - LOWEST
	return sum


static func most() -> int:
	return NAMES.size() * (HIGHEST - LOWEST)


func points_left() -> int:
	return Config.SKILL_POINTS + earned - spent()


## Points for a night survived. Returns how many, as every skill ends at ten.
func earn(many := Config.POINTS_A_NIGHT) -> int:
	var more := clampi(most() - spent() - points_left(), 0, many)
	earned += more
	return more


func can_raise(id: String) -> bool:
	return levels[id] < HIGHEST and points_left() > 0


func can_lower(id: String) -> bool:
	return levels[id] > int(kept.get(id, LOWEST))


func raise(id: String) -> void:
	if can_raise(id):
		levels[id] += 1


func lower(id: String) -> void:
	if can_lower(id):
		levels[id] -= 1


## What a skill gives at its level now, such as value("fighter", "health")
func value(id: String, what: String) -> float:
	return at_level(id, what, levels[id])


static func at_level(id: String, what: String, level: int) -> float:
	var ends: Array = Config.SKILLS[id][what]
	return lerpf(ends[0], ends[1], float(level - LOWEST) / (HIGHEST - LOWEST))


## The same in words
static func text(id: String, level: int) -> String:
	var v := func(what: String) -> float: return at_level(id, what, level)
	var less := func(what: String) -> int: return roundi((1.0 - v.call(what)) * 100)
	var more := func(what: String) -> int: return roundi((v.call(what) - 1.0) * 100)
	match id:
		"fighter":
			return "Blows +%d%%  ·  Health +%d  ·  Breath for a blow -%d%%" % [more.call("blows"), roundi(v.call("health")), less.call("breath")]
		"runner":
			return "Breath +%d%%  ·  Recovery +%d%%  ·  Speed +%d%%" % [more.call("breath"), more.call("recovery"), more.call("speed")]
		"quiet":
			return "Noise of walking -%d%%  ·  Running -%d%%  ·  Hands -%d%%" % [less.call("walking"), less.call("running"), less.call("hands")]
		"survivor":
			return "Hunger -%d%%  ·  Cold -%d%%  ·  Healing +%d%%" % [less.call("hunger"), less.call("cold"), more.call("healing")]
	var planks := whole(v.call("planks"))
	return "Time for work -%d%%  ·  Backpack +%d%s" % [less.call("work"), whole(v.call("room")), "  ·  Planks from firewood +%d" % planks if planks > 0 else ""]


## Things that only come in one piece
static func whole(amount: float) -> int:
	return floori(amount + 0.001)


func to_dict() -> Dictionary:
	return {"levels": levels.duplicate(), "earned": earned}


func from_dict(data: Dictionary) -> void:
	if data.has("chosen"):
		_from_steps(data)
		return
	for id: String in NAMES:
		levels[id] = clampi(int(data.levels.get(id, LOWEST)), LOWEST, HIGHEST)
	earned = int(data.earned)


## Each of the old steps is worth three levels, and so is each unspent point.
func _from_steps(data: Dictionary) -> void:
	for id: String in OLD:
		levels[id] = LOWEST + 3 * OLD[id].filter(func(step: String) -> bool: return step in data.chosen).size()
	var unspent: int = 5 + int(data.earned) - data.chosen.size()
	earned = spent() + 3 * unspent - Config.SKILL_POINTS
