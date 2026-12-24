class_name Skills
extends RefCounted
## The skill tree. Some points are spent before the game starts, and more are
## earned by surviving. Each branch goes from top to bottom: a skill needs the
## one above it.

const BRANCHES := {
	"Fighter": ["easy_blows", "heavy_blows", "tough"],
	"Runner": ["deep_breath", "second_wind", "fast"],
	"Quiet": ["light_feet", "soft_run", "quiet_hands"],
	"Survivor": ["small_appetite", "winter_child", "good_healer"],
	"Builder": ["quick_hands", "carpenter", "big_pack"],
}
const ALL := {
	"easy_blows": ["Easy swing", "Hitting and shoving cost much less breath"],
	"heavy_blows": ["Heavy blows", "Two blows put a zombie down instead of three"],
	"tough": ["Tough", "You survive two more strikes"],
	"deep_breath": ["Deep breath", "You can run half as long again"],
	"second_wind": ["Second wind", "You catch your breath much faster"],
	"fast": ["Fast legs", "You run a tenth faster"],
	"light_feet": ["Light feet", "Your walking is heard from much closer only"],
	"soft_run": ["Soft runner", "Your running is a third quieter"],
	"quiet_hands": ["Quiet hands", "Doors, searching and hammering are half as loud"],
	"small_appetite": ["Small appetite", "You get hungry a third slower"],
	"winter_child": ["Child of winter", "You get cold a third slower"],
	"good_healer": ["Good healer", "You heal twice as fast, and bandages help more"],
	"quick_hands": ["Quick hands", "Searching and boarding up take half the time"],
	"carpenter": ["Carpenter", "Firewood gives five planks instead of three"],
	"big_pack": ["Big backpack", "Eight more places in your backpack"],
}

## The choice at the start of the last game, offered again in the next
static var last: Array[String] = []

var chosen: Array[String] = []
var earned := 0
var kept := 0 # the first so many can't be given back


func has(id: String) -> bool:
	return id in chosen


func points_left() -> int:
	return Config.SKILL_POINTS + earned - chosen.size()


## Points for a night survived. Returns how many, as there are only so many skills.
func earn() -> int:
	var more := clampi(ALL.size() - chosen.size() - points_left(), 0, Config.POINTS_A_NIGHT)
	earned += more
	return more


func is_kept(id: String) -> bool:
	return has(id) and chosen.find(id) < kept


func can_take(id: String) -> bool:
	var above := _above(id)
	return not has(id) and points_left() > 0 and (above == "" or has(above))


## Takes a skill, or gives it back with everything below it.
func toggle(id: String) -> void:
	if can_take(id):
		chosen.append(id)
	elif has(id) and not is_kept(id):
		var branch := _branch(id)
		for below: String in branch.slice(branch.find(id)):
			chosen.erase(below)


## The value when the skill is there, and otherwise 1
func factor(id: String, value: float) -> float:
	return value if has(id) else 1.0


func _branch(id: String) -> Array:
	for branch: Array in BRANCHES.values():
		if id in branch:
			return branch
	return []


func _above(id: String) -> String:
	var branch := _branch(id)
	var at := branch.find(id)
	return branch[at - 1] if at > 0 else ""


func to_dict() -> Dictionary:
	return {"chosen": chosen.duplicate(), "earned": earned}


func from_dict(data: Dictionary) -> void:
	chosen.assign(data.chosen)
	earned = int(data.earned)
