class_name Campfire
extends StaticBody3D
## A fire in the open, inside a ring of stones. It warms and cooks like a
## stove, but only close by. A blizzard eats its wood, and by night it is
## seen from all sides.

var left := 0.0 # seconds it still burns
var player: Player
var _light := OmniLight3D.new()
var _flames := MeshInstance3D.new()

static var _flame: Mesh


func _init() -> void:
	collision_layer = 8 # zombies step over it, so it can't block a way
	add_to_group("usable")
	add_to_group("campfires")
	var kit := MeshKit.new()
	var stone := Paints.rough(Color(0.42, 0.44, 0.48), 0.6)
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 7
	ball.rings = 4
	for i in 9:
		var angle := i * TAU / 9
		var size := 0.24 + 0.05 * (i % 3)
		kit.add(ball, Transform3D(Basis(Vector3.UP, angle).scaled(Vector3(size, size * 0.8, size * 1.2)), Vector3(cos(angle), 0.0, sin(angle)) * 0.45 + Vector3.UP * 0.07), stone)
	var bark := Paints.rough(Color(0.2, 0.14, 0.1), 0.9)
	for i in 4:
		var turn := Basis(Vector3.UP, i * TAU / 4 + 0.3) * Basis(Vector3.RIGHT, 0.75)
		kit.box(turn * Vector3(0, 0.2, 0) + Vector3(0, 0.05, 0), Vector3(0.09, 0.55, 0.09), bark, turn)
	kit.place_in(self)
	MeshKit.solid(self, Vector3(0, 0.12, 0), Vector3(0.9, 0.24, 0.9))
	_flames.mesh = _flame_mesh()
	_flames.position.y = 0.1
	_flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flames.visible = false
	add_child(_flames)
	_light.position.y = 0.9
	_light.light_color = Color(1.0, 0.58, 0.26)
	_light.omni_range = 11.0
	_light.shadow_enabled = true
	_light.visible = false
	add_child(_light)


static func _flame_mesh() -> Mesh:
	if _flame == null:
		var kit := MeshKit.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.5
		cone.height = 1.0
		cone.radial_segments = 6
		cone.rings = 1
		kit.add(cone, Transform3D(Basis.from_scale(Vector3(0.3, 0.75, 0.3)), Vector3(0, 0.37, 0)), Paints.glow(Color(1.0, 0.7, 0.25), 2.2))
		for i in 3:
			var angle := i * TAU / 3
			kit.add(cone, Transform3D(Basis(Vector3.UP, angle).scaled(Vector3(0.26, 0.45 + i * 0.06, 0.26)), Vector3(cos(angle) * 0.14, 0.24, sin(angle) * 0.14)), Paints.glow(Color(1.0, 0.36, 0.08), 1.8))
		_flame = kit.build()
	return _flame


func burns() -> bool:
	return left > 0


func burn(seconds: float) -> void:
	left = maxf(0.0, left - seconds * lerpf(1.0, Config.CAMPFIRE_STORM, player.storm if player else 0.0))


func warms(at: Vector3) -> bool:
	return burns() and global_position.distance_to(at) < Config.CAMPFIRE_REACH


func to_dict() -> Dictionary:
	return {"at": SaveGame.numbers(position), "turn": rotation.y, "burns": left}


func from_dict(data: Dictionary) -> void:
	left = float(data.burns)


func middle() -> Vector3:
	return global_position + Vector3.UP * 0.4


func can_use(_player: Player) -> bool:
	return true


func prompt(by: Player) -> String:
	if by.bag.count("wood") == 0:
		return "The fire burns" if burns() else "The fire is out. You need firewood"
	if left > Config.CAMPFIRE_MOST - Config.FIRE_TIME:
		return "No more wood fits on the fire"
	return "Hold E: put wood on the fire" if burns() else "Hold E: light the fire"


func time() -> float:
	return Config.FIRE_LIGHT_TIME


func use(by: Player) -> void:
	if left <= Config.CAMPFIRE_MOST - Config.FIRE_TIME and by.bag.take("wood"):
		left += Config.FIRE_TIME
		Sounds.play_at(self, middle(), "chop")


func _process(delta: float) -> void:
	if burns():
		burn(delta)
	_light.visible = burns()
	_flames.visible = burns()
	if not burns():
		return
	var now := Time.get_ticks_msec()
	var power := minf(1.0, 0.25 + left / 20.0)
	_light.light_energy = 2.8 * power * (1.0 + 0.14 * sin(now * 0.011) * sin(now * 0.0043))
	_flames.scale = Vector3(1.0 + 0.1 * sin(now * 0.009), 1.0 + 0.22 * sin(now * 0.013) * sin(now * 0.0051), 1.0 + 0.1 * cos(now * 0.008)) * power
	_flames.rotation.y = now * 0.0015
