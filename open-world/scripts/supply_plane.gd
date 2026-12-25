class_name SupplyPlane
extends Node3D
## An old plane that crosses the sky and drops a crate on a parachute.
## Only something to look at and listen to: the crate itself is an Event's.

const HIGH := 75.0
const BEFORE := 420.0 # meters from the survivor where it starts

signal cloth_down

var has_landed := false # the crate, not the plane

var _goal := Vector3.ZERO
var _way := Vector3.ZERO
var _left := 60.0
var _sound := AudioStreamPlayer3D.new()
var _props: Array[Node3D] = []
var _chute: Node3D = null
var _load := Node3D.new() # the crate below it
var _down := 0.0 # 1 when the cloth lies flat


func _init(over: Vector3, goal: Vector3) -> void:
	_goal = goal * Vector3(1, 0, 1)
	_way = ((goal - over) * Vector3(1, 0, 1)).normalized()
	position = over * Vector3(1, 0, 1) - _way * BEFORE + Vector3.UP * HIGH
	rotation.y = atan2(-_way.x, -_way.z)
	Shapes.put(self, "supply plane", Transform3D(), PlaneShape.body)
	for at in PlaneShape.ENGINES:
		var prop := Node3D.new()
		prop.position = at + Vector3(0, 0, PlaneShape.PROP)
		Shapes.put(prop, "propeller", Transform3D(), PlaneShape.propeller)
		add_child(prop)
		_props.append(prop)
	_sound.unit_size = 45.0
	_sound.max_distance = 700.0
	_sound.volume_db = -2.0
	_sound.pitch_scale = 1.25
	add_child(_sound)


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
	if _chute and not has_landed:
		_chute.global_position.y = maxf(_chute.global_position.y - delta * 7.0, 0.0)
		_chute.rotation.z = sin(_left * 1.6) * 0.12 * minf(_chute.global_position.y / 8.0, 1.0)
		if _chute.global_position.y <= 0.0:
			has_landed = true
			_load.visible = false # the real one stands there now
	elif _chute and _chute.visible: # the cloth sinks down beside the crate
		_down += delta / 1.6
		_chute.scale = Vector3(1.0, 1.0, 1.0).lerp(Vector3(0.45, 0.02, 0.45), _down * _down)
		_chute.global_position = _goal + Vector3(-2.7, 0.0, 0.9) * _down
		if _down >= 1.0:
			_chute.visible = false
			cloth_down.emit()
	if _left <= 0:
		queue_free()


func _drop() -> void:
	_chute = Node3D.new()
	_chute.top_level = true
	Shapes.put(_chute, "parachute", Transform3D(), PlaneShape.parachute)
	Shapes.put(_load, "crate in the air", Transform3D(), PlaneShape.crate)
	_chute.add_child(_load)
	add_child(_chute)
	_chute.global_position = _goal + Vector3.UP * (HIGH - 3.0)
