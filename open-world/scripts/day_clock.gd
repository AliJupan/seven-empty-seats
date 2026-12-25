class_name DayClock
extends RefCounted
## What day and hour it is. No drawing in here, so it can be tested alone.

var day := 1
var hour := Config.START_HOUR


func advance(seconds: float) -> void:
	hour += seconds * 24.0 / (Config.DAY_MINUTES * 60.0)
	while hour >= 24.0:
		hour -= 24.0
		day += 1


## 1 in full daylight, 0 in the night, in between at dawn and dusk
func daylight() -> float:
	var half := Config.TWILIGHT / 2.0
	var up := smoothstep(Config.SUNRISE - half, Config.SUNRISE + half, hour)
	var down := smoothstep(Config.SUNSET - half, Config.SUNSET + half, hour)
	return up * (1.0 - down)


## 0 at sunrise, 1 at sunset. Outside of that the sun is below the ground.
func sun_way() -> float:
	return (hour - Config.SUNRISE) / (Config.SUNSET - Config.SUNRISE)


func is_night() -> bool:
	return daylight() < 0.5


func text() -> String:
	var minutes := int(hour * 60.0)
	return "%02d:%02d" % [floori(minutes / 60.0), minutes % 60]


## Real seconds since the first midnight
func total() -> float:
	return (day - 1 + hour / 24.0) * Config.DAY_MINUTES * 60.0


func to_dict() -> Dictionary:
	return {"day": day, "hour": hour}


func from_dict(data: Dictionary) -> void:
	day = int(data.day)
	hour = float(data.hour)
