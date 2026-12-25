class_name Weather
extends RefCounted
## When blizzards come and how strong they are. Only numbers, no drawing.
## All times are seconds of the clock's total.

static var calm := false # for tests: no blizzards and no wandering groups

var begins := randf_range(Config.STORM_FIRST, Config.STORM_FIRST + 1.0) * day_long()
var lasts := _length()
var _warned := false


static func day_long() -> float:
	return Config.DAY_MINUTES * 60.0


## A random number of seconds
static func _length() -> float:
	return randf_range(Config.STORM_SHORT, Config.STORM_LONG) / 24.0 * day_long()


## 0 for calm, 1 for a full blizzard
func strength(now: float) -> float:
	if calm:
		return 0.0
	return minf(smoothstep(begins, begins + Config.STORM_RISES, now), 1.0 - smoothstep(begins + lasts - Config.STORM_RISES, begins + lasts, now))


## Plans the next one after this. Returns what the survivor notices, or "".
func update(now: float) -> String:
	if calm:
		return ""
	if now > begins + lasts:
		begins = now + randf_range(Config.STORM_PAUSE, Config.STORM_PAUSE * 2.5) * day_long()
		lasts = _length()
		_warned = false
		return "The blizzard is over"
	if not _warned and now > begins - Config.STORM_WARNS:
		_warned = true
		return "The wind is rising. A blizzard is coming"
	return ""


func to_dict() -> Dictionary:
	return {"begins": begins, "lasts": lasts, "warned": _warned}


func from_dict(data: Dictionary) -> void:
	begins = float(data.begins)
	lasts = float(data.lasts)
	_warned = data.warned
