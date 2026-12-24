class_name Figure
extends Node3D
## A person built from simple shapes, with swinging arms and legs.

var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _trunk := Node3D.new()
var _stride := 0.0
var _crouch := 0.0


func _init() -> void:
	var coat := Paints.plain(Color(0.16, 0.45, 0.47))
	var trousers := Paints.plain(Color(0.2, 0.22, 0.28))
	var boots := Paints.plain(Color(0.13, 0.1, 0.09))
	var skin := Paints.plain(Color(0.82, 0.64, 0.52))
	var wool := Paints.plain(Color(0.78, 0.55, 0.22))
	var bag := Paints.plain(Color(0.6, 0.36, 0.16))
	add_child(_trunk)

	var kit := MeshKit.new()
	_round(kit, Vector3(0, 1.17, 0), Vector3(0.23, 0.66, 0.17), coat)
	_round(kit, Vector3(0, 0.96, 0), Vector3(0.22, 0.44, 0.17), coat)
	_round(kit, Vector3(0, 1.44, 0), Vector3(0.13, 0.27, 0.13), wool) # scarf
	_ball(kit, Vector3(0, 1.63, 0), Vector3(0.24, 0.29, 0.26), skin)
	_ball(kit, Vector3(0, 1.7, 0.01), Vector3(0.275, 0.24, 0.29), wool) # hat
	_ball(kit, Vector3(0, 1.84, 0.01), Vector3(0.09, 0.09, 0.09), Paints.plain(Color(0.9, 0.88, 0.82)))
	_ball(kit, Vector3(0, 1.6, -0.135), Vector3(0.04, 0.05, 0.05), skin) # nose: the front is -z
	kit.box(Vector3(0, 1.18, 0.23), Vector3(0.36, 0.44, 0.2), bag)
	kit.box(Vector3(0, 1.3, 0.24), Vector3(0.38, 0.14, 0.22), Paints.plain(Color(0.45, 0.26, 0.12)))
	kit.place_in(_trunk)

	for side: float in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(side * 0.11, 0.85, 0)
		var parts := MeshKit.new()
		_round(parts, Vector3(0, -0.36, 0), Vector3(0.095, 0.84, 0.095), trousers)
		_ball(parts, Vector3(0, -0.77, -0.04), Vector3(0.18, 0.17, 0.32), boots)
		parts.place_in(leg)
		add_child(leg)
		_legs.append(leg)

		var arm := Node3D.new()
		arm.position = Vector3(side * 0.27, 1.39, 0)
		arm.rotation.z = side * 0.12
		parts = MeshKit.new()
		_round(parts, Vector3(0, -0.26, 0), Vector3(0.075, 0.62, 0.075), coat)
		_ball(parts, Vector3(0, -0.58, 0), Vector3(0.13, 0.15, 0.13), wool)
		parts.place_in(arm)
		_trunk.add_child(arm)
		_arms.append(arm)


## speed in meters per second
func animate(speed: float, crouching: bool, on_floor: bool, delta: float) -> void:
	_stride += speed * delta * lerpf(2.6, 1.75, clampf(speed / Config.RUN_SPEED, 0, 1))
	_crouch = lerpf(_crouch, 1.0 if crouching else 0.0, 1.0 - exp(-10.0 * delta))
	var swing := clampf(speed / Config.RUN_SPEED, 0, 1) * 0.95 if on_floor else 0.5
	for i in 2:
		var way := sin(_stride + i * PI) * swing
		_legs[i].rotation.x = lerp_angle(_legs[i].rotation.x, way, 0.35)
		_arms[i].rotation.x = lerp_angle(_arms[i].rotation.x, -way * 0.9, 0.35)
	var lean := -0.16 * clampf(speed / Config.RUN_SPEED, 0, 1) - 0.42 * _crouch
	_trunk.rotation.x = lerpf(_trunk.rotation.x, lean, 1.0 - exp(-8.0 * delta))
	_trunk.position = Vector3(0, absf(sin(_stride)) * 0.045 * swing - 0.12 * _crouch, 0.3 * _crouch)


static func _round(kit: MeshKit, middle: Vector3, size: Vector3, paint: Material) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = size.x
	mesh.height = maxf(size.y, size.x * 2)
	mesh.radial_segments = 16
	mesh.rings = 4
	kit.add(mesh, Transform3D(Basis.from_scale(Vector3(1, 1, size.z / size.x)), middle), paint)


static func _ball(kit: MeshKit, middle: Vector3, size: Vector3, paint: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 18
	mesh.rings = 9
	kit.add(mesh, Transform3D(Basis.from_scale(size), middle), paint)
