class_name Radio
extends RefCounted
## What a mended radio in the backpack tells: storms, hordes, planes before
## they come, and rare places. It speaks every morning and evening, and
## whenever one listens.

signal speaks(text: String)

var main: Node3D
var spoken := 0 # half days since the start at which it last spoke
var place := "" # what it said there
var place_on := 0 # the last day on which it told of a rare place


func _init(of: Node3D) -> void:
	main = of


static func half_day(clock: DayClock) -> int:
	return clock.day * 2 + (1 if clock.hour >= Config.RADIO_EVENING else 0) if clock.hour >= Config.RADIO_MORNING else clock.day * 2 - 1


func has_one() -> bool:
	var player: Player = main.player
	return player.bag.count("radio") > 0 or (player.car != null and player.car.trunk.bag.count("radio") > 0)


func update() -> void:
	var now := half_day(main.clock)
	if now == spoken or main.player.sleeping:
		return
	if has_one():
		spoken = now
		listen()


func listen() -> void:
	var player: Player = main.player
	Sounds.play_at(player, player.global_position + Vector3.UP, "radio")
	Noises.make(player.get_tree(), player.global_position, Config.RADIO_NOISE * player.hands())
	if place_on != main.clock.day:
		place_on = main.clock.day
		place = main.world.tell_rumor(player, "Someone speaks of")
	var words := news()
	speaks.emit("\n".join(words))


## The sentences of the moment
func news() -> Array[String]:
	var clock: DayClock = main.clock
	var events: Events = main.events
	var words: Array[String] = []
	var now := clock.total()
	var weather: Weather = main.weather
	if weather.strength(now) > 0.0:
		words.append("The blizzard will last %s" % _hours(weather.begins + weather.lasts - now, "for another %d hours", "less than an hour"))
	elif weather.begins - now < Config.RADIO_KNOWS * Weather.day_long():
		words.append("A blizzard comes %s" % _hours(weather.begins - now, "in %d hours", "within the hour"))
	else:
		words.append("No blizzard in the next %d hours" % roundi(Config.RADIO_KNOWS * 24))
	var days := events.night - clock.day
	var side := Horde.side_of(events.way())
	if events.is_on():
		words.append("The horde is all around you. Hold out until sunrise!")
	elif days <= Config.RADIO_HORDE:
		words.append("A huge horde moves in from the %s. It arrives %s at %d:00" % [side, "this evening" if days == 0 else "tomorrow" if days == 1 else "in %d days" % days, int(Config.HORDE_HOUR)])
	if not events.drop.is_empty():
		events.drop_known = true
		var name: String = main.world.name_of(events.drop_tile())
		if events.drop.landed:
			words.append("Supplies lie near %s. Others hear this too: hurry" % name)
		else:
			words.append("A plane will drop supplies near %s %s. It is on your map" % [name, _hours(float(events.drop.time) - now, "in %d hours", "within the hour")])
	if place != "" and place_on == clock.day:
		words.append(place)
	return words


static func _hours(seconds: float, many: String, less: String) -> String:
	var hours := roundi(seconds / Weather.day_long() * 24.0)
	return less if hours < 1 else (many % hours).replace("1 hours", "1 hour") if hours == 1 else many % hours


func to_dict() -> Dictionary:
	return {"spoken": spoken, "place": place, "place_on": place_on}


func from_dict(data: Dictionary) -> void:
	spoken = int(data.spoken)
	place = data.place
	place_on = int(data.place_on)
