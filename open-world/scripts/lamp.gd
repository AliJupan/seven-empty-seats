class_name Lamp
extends StaticBody3D
## A headlight on a post that runs on a car battery. It shines only by night,
## so that one sees who comes. Zombies don't care for a light that stands
## still.

var left := 0.0 # seconds of light in the battery
var on := true
var player: Player
var _light := OmniLight3D.new()
var _glow := MeshInstance3D.new()

static var _bulb: Mesh


func _init() -> void:
	collision_layer = 8 # zombies step over it, so it can't block a way
	add_to_group("usable")
	add_to_group("built")
	add_to_group("post_lamps")
	var kit := MeshKit.new()
	var wood := Paints.photo("planks", Color(0.45, 0.33, 0.22))
	var iron := Paints.plain(Color(0.2, 0.21, 0.23), 0.4)
	kit.box(Vector3(0, 0.95, 0), Vector3(0.1, 1.9, 0.1), wood)
	kit.box(Vector3(0, 0.05, 0), Vector3(0.7, 0.08, 0.1), wood)
	kit.box(Vector3(0, 0.05, 0), Vector3(0.1, 0.08, 0.7), wood)
	kit.box(Vector3(0.24, 0.2, 0.2), Vector3(0.3, 0.22, 0.2), iron) # the battery
	for x: float in [0.16, 0.32]:
		kit.box(Vector3(x, 0.33, 0.2), Vector3(0.04, 0.05, 0.04), Paints.plain(Color(0.7, 0.16, 0.12)))
	Figure._tube(kit, Vector3(0, 1.86, 0), Vector3(0, 1.92, 0), 0.17, 0.17, iron)
	Figure._tube(kit, Vector3(0, 2.12, 0), Vector3(0, 2.18, 0), 0.19, 0.12, iron)
	kit.place_in(self)
	MeshKit.solid(self, Vector3(0, 0.9, 0), Vector3(0.3, 1.8, 0.3))
	if _bulb == null:
		var glass := MeshKit.new()
		Figure._tube(glass, Vector3(0, 1.92, 0), Vector3(0, 2.12, 0), 0.14, 0.14, Paints.glow(Color(1.0, 0.92, 0.75), 2.6))
		_bulb = glass.build()
	_glow.mesh = _bulb
	_glow.visible = false
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)
	_light.position.y = 2.35
	_light.light_color = Color(1.0, 0.92, 0.76)
	_light.light_energy = 3.2
	_light.omni_range = Config.LAMP_REACH
	_light.shadow_enabled = true
	_light.visible = false
	add_child(_light)


func shines() -> bool:
	return on and left > 0 and player != null and player.night


func burn(seconds: float) -> void:
	if shines():
		left = maxf(0.0, left - seconds)
		if left == 0:
			player.says.emit("A lamp goes out. Its battery is empty")


## While nobody was near, it shone in the nights only.
func pass_away(seconds: float) -> void:
	if on:
		left = maxf(0.0, left - seconds * (24.0 - Config.SUNSET + Config.SUNRISE) / 24.0)


func to_dict() -> Dictionary:
	return {"thing": "lamp", "at": SaveGame.numbers(position), "turn": rotation.y, "left": left, "on": on}


func from_dict(data: Dictionary) -> void:
	left = float(data.left)
	on = data.on


func middle() -> Vector3:
	return global_position + Vector3.UP


func can_use(_player: Player) -> bool:
	return true


func prompt(by: Player) -> String:
	if left <= 0:
		return "E: put in the car battery" if by.bag.count("battery") > 0 else "The lamp needs a car battery"
	return "E: switch the lamp %s  (%d%%, it shines by night)" % ["off" if on else "on", ceili(left / Config.LAMP_LASTS * 100)]


func time() -> float:
	return 0.0


func use(by: Player) -> void:
	if left > 0:
		on = not on
	elif by.bag.take("battery"):
		left = Config.LAMP_LASTS
		on = true
	else:
		by.says.emit("The lamp needs a car battery")
		return
	Sounds.play_at(self, middle(), "click")


func _process(delta: float) -> void:
	burn(delta)
	_light.visible = shines()
	_glow.visible = shines()
