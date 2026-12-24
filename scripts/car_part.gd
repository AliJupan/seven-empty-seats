class_name CarPart
extends Node3D
## A place at a car where one can do something: get in, or mend it.

const PLACES := {"door": Vector3(-0.95, 1.0, 0.1), "other_door": Vector3(0.95, 1.0, 0.1), "hood": Vector3(0, 1.0, -2.1), "wheel": Vector3(-0.95, 0.8, -1.3), "tank": Vector3(0.95, 0.9, 1.4)}
const HINT := "Wheels and batteries come from cars you strip. Fuel is in trunks"

var car: Car
var what := ""


func _init(of: Car, which: String) -> void:
	car = of
	what = which
	position = PLACES[which]
	add_to_group("usable")


func middle() -> Vector3:
	return global_position


func can_use(_player: Player) -> bool:
	if car.driver:
		return false
	match what:
		"hood": return not car.battery or car.condition <= 100.0 - Config.CAR_MENDS / 2
		"wheel": return not car.wheel
		"tank": return car.fuel <= Config.TANK - 0.5
	return true


func prompt(player: Player) -> String:
	match what:
		"hood":
			if not car.battery:
				return "Hold E: put the battery in" if player.bag.count("battery") > 0 else "It has no battery. Some cars you strip still have a good one"
			return "Hold E: mend the car, now at %d%% (%d nails)" % [roundi(car.condition), Config.CAR_NAILS] if player.bag.count("nails") >= Config.CAR_NAILS else "The car is at %d%%. Mending takes %d nails" % [roundi(car.condition), Config.CAR_NAILS]
		"wheel": return "Hold E: put the wheel on" if player.bag.count("wheel") > 0 else "A wheel is missing. Many cars you strip still have a good one"
		"tank":
			var full := "The tank is %d%% full" % roundi(car.fuel / Config.TANK * 100)
			return "Hold E: pour in a can of fuel. " + full if player.bag.count("fuel") > 0 else full + ". Some cars have a can of fuel in the trunk"
	return "E: get in" if car.runs() else "It needs %s\n%s" % [car.needs(), HINT]


func time() -> float:
	return 0.0 if what in ["door", "other_door"] else Config.CAR_WORK


func use(player: Player) -> void:
	match what:
		"hood":
			if not car.battery:
				car.battery = player.bag.take("battery")
				_done(player, car.battery, "The battery is in")
			elif player.bag.count("nails") >= Config.CAR_NAILS:
				for i in Config.CAR_NAILS:
					player.bag.take("nails")
				car.condition = minf(100.0, car.condition + Config.CAR_MENDS)
				_done(player, true, "The car is at %d%%" % roundi(car.condition))
		"wheel":
			car.wheel = player.bag.take("wheel")
			car._show_parts()
			_done(player, car.wheel, "The wheel is on")
		"tank":
			var poured := player.bag.take("fuel")
			if poured:
				car.fuel = minf(Config.TANK, car.fuel + 1.0)
			_done(player, poured, "The tank is %d%% full" % roundi(car.fuel / Config.TANK * 100))
		_:
			if car.runs():
				player.get_in(car)
			else:
				player.says.emit("It needs " + car.needs())


func _done(player: Player, worked: bool, words: String) -> void:
	if not worked:
		return
	Sounds.play_at(self, middle(), "nail" if what != "tank" else "rustle")
	Noises.make(get_tree(), global_position, Config.NOISE_CRAFT * player.hands())
	player.says.emit(words + (". It can go!" if car.runs() and what != "tank" else ""))
