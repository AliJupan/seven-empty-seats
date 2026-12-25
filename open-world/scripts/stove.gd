class_name Stove
extends Node3D
## Burns firewood and warms the whole house.

var left := 0.0 # seconds it still burns
var room := Rect2()
var _light := OmniLight3D.new()
var _embers := Paints.glow(Color(1.0, 0.36, 0.08), 0.0)


func _init(inside: Rect2) -> void:
	_embers.albedo_color = Color(0.05, 0.035, 0.03) # soot when it is cold
	room = inside
	add_to_group("usable")
	if _shape == null:
		_shape = _build()
	var hull := MeshInstance3D.new()
	hull.mesh = _shape
	add_child(hull)
	var fire := MeshInstance3D.new()
	fire.mesh = _window
	fire.material_override = _embers
	fire.position = Vector3(0, 0.62, 0.306)
	add_child(fire)
	_light.position = Vector3(0, 0.8, 0.9)
	_light.light_color = Color(1.0, 0.6, 0.28)
	_light.omni_range = 9.0
	_light.shadow_enabled = true
	_light.visible = false
	add_child(_light)


static var _shape: Mesh # all are the same
static var _window: BoxMesh


static func _build() -> Mesh:
	var kit := MeshKit.new()
	var iron := Paints.photo("iron", Color(0.09, 0.09, 0.095), 0.01, 0.0)
	var steel := Paints.plain(Color(0.5, 0.49, 0.46), 0.35)
	kit.round_box(Vector3(0, 0.55, 0), Vector3(0.66, 0.74, 0.56), 0.05, iron)
	kit.round_box(Vector3(0, 0.945, 0), Vector3(0.76, 0.06, 0.66), 0.025, iron)
	kit.round_box(Vector3(0, 0.17, 0.02), Vector3(0.74, 0.05, 0.66), 0.02, iron)
	for x: float in [-0.28, 0.28]:
		for z: float in [-0.22, 0.24]:
			Figure._tube(kit, Vector3(x, 0.0, z), Vector3(x, 0.16, z), 0.022, 0.035, iron)
	# The door, with a window, a frame around it and a handle
	kit.round_box(Vector3(0, 0.6, 0.285), Vector3(0.5, 0.46, 0.04), 0.018, iron)
	for i in 4:
		kit.box(Vector3((i - 1.5) * 0.086, 0.62, 0.312), Vector3(0.012, 0.27, 0.012), iron)
	kit.round_box(Vector3(0.22, 0.6, 0.325), Vector3(0.025, 0.15, 0.03), 0.01, steel)
	kit.round_box(Vector3(0, 0.29, 0.285), Vector3(0.44, 0.09, 0.04), 0.015, iron)
	Figure._ball(kit, Vector3(0, 0.29, 0.32), Vector3.ONE * 0.035, steel)
	for x: float in [-0.17, 0.17]: # where pots stand
		Figure._tube(kit, Vector3(x, 0.97, 0.08), Vector3(x, 0.985, 0.08), 0.115, 0.115, iron)
	Figure._tube(kit, Vector3(0, 0.97, -0.16), Vector3(0, 2.95, -0.16), 0.075, 0.075, iron)
	for high: float in [1.0, 1.75, 2.45]:
		Figure._tube(kit, Vector3(0, high, -0.16), Vector3(0, high + 0.05, -0.16), 0.086, 0.086, iron)
	_window = BoxMesh.new()
	_window.size = Vector3(0.34, 0.26, 0.006)
	return kit.build()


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
