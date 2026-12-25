class_name Stamina
extends RefCounted
## How long someone can run. Once it is used up they must catch their breath.

var most := Config.STAMINA
var back := Config.STAMINA_BACK
var left := most
var spent := false


## Returns whether they are running now.
func update(wants_to_run: bool, delta: float) -> bool:
	if spent and left >= Config.STAMINA_TO_START:
		spent = false
	if wants_to_run and not spent:
		left = maxf(0.0, left - delta)
		spent = left == 0.0
		return true
	left = minf(most, left + back * delta)
	return false


## Effort for a blow. Returns false when there is no breath left for it.
func spend(seconds: float) -> bool:
	if spent:
		return false
	left = maxf(0.0, left - seconds)
	spent = left == 0.0
	return true


## Time that passes in sleep
func rest() -> void:
	left = most
	spent = false


func share() -> float:
	return left / most
