class_name Needs
extends RefCounted
## Hunger and cold, from 100 (fine) to 0 (it takes your health).

enum Place { OUTSIDE, INSIDE, BY_FIRE }

var food := Config.FOOD_START
var warmth := 100.0
var layers: Array = [] # warm pieces worn, of Wear.LAYERS
var clothes: int: # how many of them
	get: return layers.size()
	set(many): layers = Wear.LAYERS.slice(0, many)
var lacks: Array[String] = [] # of Wear.BASICS, those that were taken off
var hunger_rate := 1.0 # from skills
var cold_rate := 1.0
var fire_warms := Config.FIRE_WARMS # of the fire one is at
var chill := 1.0 # above 1 outside in a blizzard


## Returns the health lost.
func update(place: Place, night: bool, running: bool, delta: float, resting := 1.0) -> float:
	var hunger := 100.0 / (Config.FOOD_LASTS * 60.0)
	food = maxf(0.0, food - resting * hunger * hunger_rate * (Config.HUNGER_RUNNING if running else 1.0) * delta)
	warmth = clampf(warmth + warming(place, night) * delta, 0.0, 100.0)
	var lost := 0.0
	if food == 0:
		lost += Config.STARVING * delta
	if warmth == 0:
		lost += Config.FREEZING * delta
	return lost


## Warmth gained each second, below zero when it is lost
func warming(place: Place, night: bool) -> float:
	if place == Place.BY_FIRE:
		return fire_warms
	var minutes := Config.WARM_INSIDE if place == Place.INSIDE else Config.WARM_OUTSIDE
	var loss := 100.0 / (minutes * 60.0) * (Config.COLD_NIGHT if night else 1.0)
	if place == Place.OUTSIDE:
		loss *= chill
	return -loss * cold_rate * chilled()


## What the clothes make of the cold. 1: a shirt, jeans, boots and a hat
func chilled() -> float:
	var out := pow(Config.CLOTHES_HELP, clothes)
	for piece in lacks:
		out *= Config.BARE[piece]
	return out


func heals() -> bool:
	return food > Config.HEAL_FOOD and warmth > Config.HEAL_WARMTH


func to_dict() -> Dictionary:
	return {"food": food, "warmth": warmth, "clothes": clothes, "layers": layers.duplicate(), "lacks": lacks.duplicate()}


func from_dict(data: Dictionary) -> void:
	food = float(data.food)
	warmth = float(data.warmth)
	clothes = int(data.clothes)
	if data.has("layers"):
		layers = data.layers.duplicate()
	lacks.assign(data.get("lacks", []))
