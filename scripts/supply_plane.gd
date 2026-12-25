class_name SupplyPlane
extends Node3D
## An old plane that crosses the sky and drops a crate on a parachute.
## Only something to look at and listen to: the crate itself is an Event's.

const HIGH := 75.0
const BEFORE := 420.0 # meters from the survivor where it starts

var _goal := Vector3.ZERO
var _way := Vector3.ZERO
var _left := 60.0
var _sound := AudioStreamPlayer3D.new()
var _props: Array[Node3D] = []
var _chute: Node3D = null


func _init(over: Vector3, goal: Vector3) -> void:
	_goal = goal * Vector3(1, 0, 1)
	_way = ((goal - over) * Vector3(1, 0, 1)).normalized()
	position = over * Vector3(1, 0, 1) - _way * BEFORE + Vector3.UP * HIGH
	rotation.y = atan2(-_way.x, -_way.z)
	var kit := MeshKit.new()
	var paint := Paints.plain(Color(0.34, 0.39, 0.32), 0.5)
	var dark := Paints.plain(Color(0.1, 0.11, 0.12), 0.4)
	Figure._ball(kit, Vector3(0, 0, 0), Vector3(2.8, 3.0, 17.0), paint)
	kit.box(Vector3(0, 0.9, -1.5), Vector3(25.0, 0.35, 3.2), paint)
	kit.box(Vector3(0, 1.0, 7.4), Vector3(9.0, 0.25, 1.9), paint)
	kit.box(Vector3(0, 2.6, 7.6), Vector3(0.3, 3.6, 2.2), paint)
	Figure._ball(kit, Vector3(0, 0.7, -6.6), Vector3(1.9, 1.3, 2.4), dark)
	for x: float in [-5.0, 5.0]:
		Figure._ball(kit, Vector3(x, 0.6, -2.8), Vector3(1.4, 1.4, 4.6), paint)
		var prop := Node3D.new()
		prop.position = Vector3(x, 0.6, -5.2)
		var blades := MeshKit.new()
		for i in 3:
			blades.box(Vector3.ZERO, Vector3(0.22, 3.6, 0.06), dark, Basis(Vector3.BACK, i * TAU / 6))
		blades.place_in(prop)
		add_child(prop)
		_props.append(prop)
	kit.place_in(self)
	_sound.unit_size = 45.0
	_sound.max_distance = 700.0
	_sound.volume_db = -2.0
	_sound.pitch_scale = 1.25
	add_child(_sound)


static func cloth(number: int) -> Material:
	return Paints.plain(Color(0.85, 0.85, 0.82) if number % 2 else Color(0.85, 0.45, 0.15))


func _process(delta: float) -> void:
	if _sound.stream == null and Sounds.loop("engine"):
		_sound.stream = Sounds.loop("engine")
		_sound.play()
	global_position += _way * Config.PLANE_SPEED * delta
	for prop in _props:
		prop.rotation.z += delta * 30.0
	_left -= delta
	if _chute == null and (_goal - global_position).dot(_way) < 0.0:
		_drop()
	if _chute:
		_chute.global_position.y -= delta * 7.0
		_chute.rotation.z = sin(_left * 1.6) * 0.12
		if _chute.global_position.y < 0.5:
			_chute.visible = false
	if _left <= 0:
		queue_free()


func _drop() -> void:
	_chute = Node3D.new()
	_chute.top_level = true
	var kit := MeshKit.new()
	kit.box(Vector3(0, 0.5, 0), Vector3(1.2, 1.0, 1.2), Paints.photo("planks", Color(0.5, 0.38, 0.24)))
	for i in 8:
		var turn := Basis(Vector3.UP, i * TAU / 8)
		Figure._ball(kit, turn * Vector3(0, 6.6, -1.9), Vector3(1.9, 1.5, 3.2), cloth(i))
		Figure._tube(kit, Vector3(0, 1.0, 0), turn * Vector3(0, 6.4, -3.0), 0.02, 0.02, Paints.plain(Color(0.2, 0.2, 0.2)))
	Figure._ball(kit, Vector3(0, 7.1, 0), Vector3(3.4, 1.3, 3.4), cloth(1))
	kit.place_in(_chute)
	add_child(_chute)
	_chute.global_position = _goal + Vector3.UP * (HIGH - 3.0)
