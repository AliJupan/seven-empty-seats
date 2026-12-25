class_name Injuries
extends RefCounted
## Wounds that need more than time: a dirty bite that turns into a fever, a
## sprained leg and frostbitten fingers. None of them kills by itself. Each
## says what helps against it. Only numbers, no drawing.

var dirty := 0.0 # seconds until a bite gets infected
var fever := 0.0 # seconds until it passes by itself
var leg := 0.0 # seconds until one can run properly again
var splint := false
var cold := 0.0 # seconds with fingers too cold
var frost := false


## Returns what the survivor notices, or ""
func update(needs: Needs, place: Needs.Place, delta: float) -> String:
	if not Settings.injuries:
		clear()
		return ""
	var news := ""
	if dirty > 0:
		dirty -= delta
		if dirty <= 0:
			dirty = 0.0
			fever = Config.FEVER_LASTS
			news = "The bite is infected. You have a fever and need medicine"
	if fever > 0:
		fever -= delta
		if fever <= 0:
			fever = 0.0
			news = "The fever is gone"
	if leg > 0:
		leg -= delta
		if leg <= 0:
			leg = 0.0
			splint = false
			news = "Your leg is fine again"
	var before := cold
	if needs.warmth < Config.FROST_BELOW and place != Needs.Place.BY_FIRE:
		cold = minf(cold + delta, Config.FROST_AFTER)
	elif needs.warmth > Config.FROST_ABOVE or place == Needs.Place.BY_FIRE:
		cold = maxf(0.0, cold - delta * (1.0 if place == Needs.Place.BY_FIRE else 0.35))
	if not frost and before < Config.FROST_AFTER / 2 and cold >= Config.FROST_AFTER / 2:
		news = "Your fingers go numb. Get warm soon"
	elif not frost and cold >= Config.FROST_AFTER:
		frost = true
		news = "Your fingers are frostbitten. Warm them by a fire"
	elif frost and cold <= 0:
		frost = false
		news = "You feel your fingers again"
	return news


## roll: from 0 to 1. Returns what the survivor notices, or ""
func bite(roll: float) -> String:
	if not Settings.injuries or dirty > 0 or fever > 0 or roll > Config.BITE_INFECTS:
		return ""
	dirty = Config.BITE_CLEAN
	return "That bite looks bad. Clean it with a bandage soon"


func sprain(roll: float, chance: float) -> String:
	if not Settings.injuries or leg > 0 or roll > chance:
		return ""
	leg = Config.LEG_LASTS
	splint = false
	return "You sprained your leg. A splint would help"


## Whether it did anything
func clean() -> bool:
	var was := dirty > 0
	dirty = 0.0
	return was


func cure() -> bool:
	var was := fever > 0 or dirty > 0
	fever = 0.0
	dirty = 0.0
	return was


func put_splint() -> bool:
	if leg <= 0 or splint:
		return false
	splint = true
	leg *= Config.SPLINT_HELPS
	return true


## Share of the usual running speed
func legs() -> float:
	return 1.0 if leg <= 0 else Config.SPLINT_SPEED if splint else Config.LEG_SPEED


## Times longer that work and blows take
func fingers() -> float:
	return Config.FROST_SLOWS if frost else 1.0


func clear() -> void:
	dirty = 0.0
	fever = 0.0
	leg = 0.0
	splint = false
	cold = 0.0
	frost = false


## For the screen, with what helps
func words() -> String:
	var all: Array[String] = []
	if dirty > 0:
		all.append("Dirty bite: use a bandage (%d s)" % ceili(dirty))
	if fever > 0:
		all.append("Fever: needs medicine")
	if leg > 0:
		all.append("Sprained leg" + (", splinted" if splint else ": needs a splint"))
	if frost:
		all.append("Frostbite: needs a fire")
	return "\n".join(all)


func to_dict() -> Dictionary:
	return {"dirty": dirty, "fever": fever, "leg": leg, "splint": splint, "cold": cold, "frost": frost}


func from_dict(data: Dictionary) -> void:
	dirty = float(data.dirty)
	fever = float(data.fever)
	leg = float(data.leg)
	splint = data.splint
	cold = float(data.cold)
	frost = data.frost
