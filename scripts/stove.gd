class_name Stove
extends Node3D
## Burns firewood and warms the whole house.

var left := 0.0 # seconds it still burns
var room := Rect2()
var _light := OmniLight3D.new()
var _embers := Paints.glow(Color(1.0, 0.42, 0.12), 0.0)


func _init(inside: Rect2) -> void:
	room = inside
	add_to_group("usable")
	var kit := MeshKit.new()
	var iron := Paints.plain(Color(0.16, 0.17, 0.19), 0.5)
	kit.box(Vector3(0, 0.5, 0), Vector3(0.7, 0.9, 0.62), iron)
	kit.box(Vector3(0, 0.97, 0), Vector3(0.78, 0.06, 0.7), iron)
	kit.box(Vector3(0, 1.98, -0.12), Vector3(0.15, 2.0, 0.15), iron)
	kit.box(Vector3(0, 0.55, 0.315), Vector3(0.36, 0.26, 0.02), _embers)
	kit.place_in(self)
	_light.position = Vector3(0, 0.8, 0.9)
	_light.light_color = Color(1.0, 0.6, 0.28)
	_light.omni_range = 9.0
	_light.shadow_enabled = true
	_light.visible = false
	add_child(_light)


func burns() -> bool:
	return left > 0


func middle() -> Vector3:
	return global_position + Vector3.UP * 0.8


func can_use(player: Player) -> bool:
	return room.has_point(Vector2(player.global_position.x, player.global_position.z))


func prompt(player: Player) -> String:
	if player.bag.count("wood") == 0:
		return "The stove burns" if burns() else "The stove is cold. You need firewood"
	if left > Config.FIRE_MOST - Config.FIRE_TIME:
		return "The stove is full"
	return "Hold E: put wood on the fire" if burns() else "Hold E: light the stove"


func time() -> float:
	return Config.FIRE_LIGHT_TIME


func use(player: Player) -> void:
	if left <= Config.FIRE_MOST - Config.FIRE_TIME and player.bag.take("wood"):
		left += Config.FIRE_TIME
		Sounds.play_at(self, middle(), "door")


func _process(delta: float) -> void:
	if left <= 0:
		return
	left = maxf(0.0, left - delta)
	var flicker := 1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.011) * sin(Time.get_ticks_msec() * 0.0043)
	var power := minf(1.0, left / 12.0) * flicker
	_light.visible = left > 0
	_light.light_energy = 2.4 * power
	_embers.emission_energy_multiplier = 3.0 * power
