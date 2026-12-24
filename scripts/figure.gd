class_name Figure
extends Node3D
## A person built from simple shapes, with swinging arms and legs.

var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _trunk := Node3D.new()
var _stride := 0.0
var _crouch := 0.0
var _strike := 0.0 # seconds left of a blow
var _push := 0.0 # and of a shove
var _aim := 0.0 # and of holding a pistol out
var _fallen := 0.0 # 1 when lying on the ground
var _reach := 0.0 # arms stretched out in front

const STRIKE := 0.45
const PUSH := 0.35
const SURVIVOR := {"name": "dani", "coat": Color(0.16, 0.45, 0.47), "trousers": Color(0.2, 0.22, 0.28),
	"skin": Color(0.82, 0.64, 0.52), "wool": Color(0.78, 0.55, 0.22), "bag": true}
const DEAD: Array[Dictionary] = [
	{"name": "dead1", "coat": Color(0.33, 0.37, 0.33), "trousers": Color(0.2, 0.2, 0.22), "hair": Color(0.2, 0.17, 0.14)},
	{"name": "dead2", "coat": Color(0.31, 0.29, 0.38), "trousers": Color(0.25, 0.22, 0.2), "hair": Color(0.36, 0.34, 0.32)},
	{"name": "dead3", "coat": Color(0.42, 0.36, 0.28), "trousers": Color(0.17, 0.2, 0.26), "hair": Color(0.12, 0.11, 0.11)},
	{"name": "dead4", "coat": Color(0.27, 0.34, 0.4), "trousers": Color(0.22, 0.22, 0.2), "hair": Color(0.3, 0.22, 0.14)},
	{"name": "dead5", "coat": Color(0.45, 0.44, 0.4), "trousers": Color(0.27, 0.24, 0.24), "hair": Color(0.4, 0.38, 0.36)},
]

const SORTS := {
	"runner": {"name": "runner", "coat": Color(0.62, 0.3, 0.2), "trousers": Color(0.14, 0.14, 0.17), "hair": Color(0.5, 0.24, 0.16)},
	"screamer": {"name": "screamer", "coat": Color(0.78, 0.78, 0.74), "trousers": Color(0.6, 0.6, 0.58), "hair": Color(0.86, 0.85, 0.8)},
	"old": {"name": "old", "coat": Color(0.13, 0.33, 0.35), "trousers": Color(0.17, 0.18, 0.23), "hair": Color(0.62, 0.43, 0.17), "pack": true},
	"climber": {"name": "climber", "coat": Color(0.3, 0.42, 0.16), "trousers": Color(0.16, 0.18, 0.12), "hair": Color(0.7, 0.62, 0.2)},
	"lurker": {"name": "lurker", "coat": Color(0.45, 0.52, 0.6), "trousers": Color(0.36, 0.4, 0.46), "hair": Color(0.75, 0.8, 0.86)},
	"brute": {"name": "brute", "coat": Color(0.17, 0.16, 0.19), "trousers": Color(0.12, 0.12, 0.14), "hair": Color(0.08, 0.08, 0.08)},
}

static var _meshes := {} # by name, so that a horde shares them


func _init(look: Dictionary = SURVIVOR) -> void:
	if not _meshes.has(look.name):
		_meshes[look.name] = _model(look)
	var meshes: Array = _meshes[look.name]
	add_child(_trunk)
	_part(_trunk, meshes[0])
	for side: float in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(side * 0.11, 0.85, 0)
		_part(leg, meshes[1])
		add_child(leg)
		_legs.append(leg)
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.27, 1.39, 0)
		arm.rotation.z = side * 0.12
		_part(arm, meshes[3] if side > 0 and meshes.size() > 3 else meshes[2])
		_trunk.add_child(arm)
		_arms.append(arm)


func _part(parent: Node3D, mesh: Mesh) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	parent.add_child(node)


## Trunk, leg, arm, and for a survivor the arm with the crowbar
static func _model(look: Dictionary) -> Array:
	var alive: bool = look.has("bag")
	var coat := Paints.plain(look.coat)
	var trousers := Paints.plain(look.trousers)
	var boots := Paints.plain(Color(0.13, 0.1, 0.09))
	var skin := Paints.plain(look.get("skin", Color(0.5, 0.56, 0.5)))
	var trunk := MeshKit.new()
	_round(trunk, Vector3(0, 1.17, 0), Vector3(0.23, 0.66, 0.17), coat)
	_round(trunk, Vector3(0, 0.96, 0), Vector3(0.22, 0.44, 0.17), coat)
	_ball(trunk, Vector3(0, 1.63, 0), Vector3(0.24, 0.29, 0.26), skin)
	_ball(trunk, Vector3(0, 1.6, -0.135), Vector3(0.04, 0.05, 0.05), skin) # nose: the front is -z
	if alive:
		var wool := Paints.plain(look.wool)
		_round(trunk, Vector3(0, 1.44, 0), Vector3(0.13, 0.27, 0.13), wool) # scarf
		_ball(trunk, Vector3(0, 1.7, 0.01), Vector3(0.275, 0.24, 0.29), wool) # hat
		_ball(trunk, Vector3(0, 1.84, 0.01), Vector3(0.09, 0.09, 0.09), Paints.plain(Color(0.9, 0.88, 0.82)))
		trunk.box(Vector3(0, 1.18, 0.23), Vector3(0.36, 0.44, 0.2), Paints.plain(Color(0.6, 0.36, 0.16)))
		trunk.box(Vector3(0, 1.3, 0.24), Vector3(0.38, 0.14, 0.22), Paints.plain(Color(0.45, 0.26, 0.12)))
	else:
		_ball(trunk, Vector3(0, 1.71, 0.03), Vector3(0.25, 0.18, 0.26), Paints.plain(look.hair))
		_ball(trunk, Vector3(0, 1.43, 0), Vector3(0.15, 0.2, 0.15), skin)
		for side: float in [-1.0, 1.0]: # pale eyes, seen from the front
			_ball(trunk, Vector3(side * 0.055, 1.65, -0.112), Vector3(0.05, 0.04, 0.04), Paints.plain(Color(0.88, 0.92, 0.85), 0.3))
		_ball(trunk, Vector3(0, 1.545, -0.105), Vector3(0.09, 0.05, 0.05), Paints.plain(Color(0.1, 0.09, 0.09)))
		_ball(trunk, Vector3(0.09, 1.2, -0.12), Vector3(0.16, 0.2, 0.12), Paints.plain(look.coat.darkened(0.45))) # a dark stain
	if look.has("pack"): # what is left of a survivor
		trunk.box(Vector3(0, 1.18, 0.23), Vector3(0.36, 0.44, 0.2), Paints.plain(Color(0.42, 0.26, 0.13)))
		trunk.box(Vector3(0.03, 1.32, 0.25), Vector3(0.36, 0.12, 0.22), Paints.plain(Color(0.3, 0.18, 0.1)))
	var leg := MeshKit.new()
	_round(leg, Vector3(0, -0.36, 0), Vector3(0.095, 0.84, 0.095), trousers)
	_ball(leg, Vector3(0, -0.77, -0.04), Vector3(0.18, 0.17, 0.32), boots)
	var parts: Array = [trunk.build(), leg.build()]
	parts.append(_arm(look, ""))
	if alive:
		parts.append(_arm(look, "crowbar"))
	return parts


static func _arm(look: Dictionary, weapon: String) -> Mesh:
	var arm := MeshKit.new()
	_round(arm, Vector3(0, -0.26, 0), Vector3(0.075, 0.62, 0.075), Paints.plain(look.coat))
	_ball(arm, Vector3(0, -0.58, 0), Vector3(0.13, 0.15, 0.13), Paints.plain(look.get("wool", look.get("skin", Color(0.5, 0.56, 0.5)))))
	var iron := Paints.plain(Color(0.33, 0.36, 0.4), 0.35)
	var wood := Paints.plain(Color(0.5, 0.36, 0.22))
	match weapon:
		"crowbar":
			arm.box(Vector3(0, -0.6, -0.3), Vector3(0.035, 0.035, 0.75), iron)
			arm.box(Vector3(0, -0.66, -0.66), Vector3(0.035, 0.14, 0.035), iron)
		"axe":
			arm.box(Vector3(0, -0.6, -0.3), Vector3(0.04, 0.045, 0.85), wood)
			arm.box(Vector3(0, -0.68, -0.64), Vector3(0.04, 0.26, 0.15), iron)
		"spear":
			arm.box(Vector3(0, -0.6, -0.45), Vector3(0.035, 0.035, 1.9), wood)
			arm.box(Vector3(0, -0.6, -1.48), Vector3(0.025, 0.06, 0.2), iron)
		"pistol": # along the arm, so that it points ahead when the arm is raised
			var dark := Paints.plain(Color(0.09, 0.09, 0.1), 0.4)
			arm.box(Vector3(0, -0.74, -0.02), Vector3(0.04, 0.22, 0.06), dark)
			arm.box(Vector3(0, -0.64, 0.05), Vector3(0.036, 0.06, 0.12), dark)
	return arm.build()


## Another weapon in the right hand
func hold(weapon: String) -> void:
	var name_of := "arm " + weapon
	if not _meshes.has(name_of):
		_meshes[name_of] = _arm(SURVIVOR, weapon)
	(_arms[1].get_child(0) as MeshInstance3D).mesh = _meshes[name_of]


func strike() -> void:
	_strike = STRIKE


func aim() -> void:
	_aim = 0.7


func push() -> void:
	_push = PUSH


## Falls over or gets up. reaching: arms towards whoever it wants
func pose(fallen: bool, reaching: float, delta: float) -> void:
	_fallen = move_toward(_fallen, 1.0 if fallen else 0.0, delta * (4.5 if fallen else 1.6))
	_reach = move_toward(_reach, reaching, delta * 5.0)
	rotation.x = ease(_fallen, 0.6) * PI / 2
	position.y = 0.14 * _fallen


## speed in meters per second
func animate(speed: float, crouching: bool, on_floor: bool, delta: float) -> void:
	_stride += speed * delta * lerpf(2.6, 1.75, clampf(speed / Config.RUN_SPEED, 0, 1))
	_crouch = lerpf(_crouch, 1.0 if crouching else 0.0, 1.0 - exp(-10.0 * delta))
	var swing := clampf(speed / Config.RUN_SPEED, 0, 1) * 0.95 if on_floor else 0.5
	for i in 2:
		var way := sin(_stride + i * PI) * swing
		_legs[i].rotation.x = lerp_angle(_legs[i].rotation.x, way, 0.35)
		_arms[i].rotation.x = lerp_angle(_arms[i].rotation.x, -way * 0.9, 0.35)
	_strike = maxf(0.0, _strike - delta)
	_push = maxf(0.0, _push - delta)
	if _reach > 0.0:
		for i in 2:
			_arms[i].rotation.x = lerpf(_arms[i].rotation.x, 1.45 + 0.12 * sin(_stride * 0.7 + i * 2.0), _reach)
	if _strike > 0.0:
		var done := 1.0 - _strike / STRIKE
		_arms[1].rotation.x = lerpf(0.4, 2.7, done / 0.3) if done < 0.3 else lerpf(2.7, 0.5, minf(1.0, (done - 0.3) / 0.25))
	elif _push > 0.0:
		var out := sin(_push / PUSH * PI)
		for arm in _arms:
			arm.rotation.x = 0.7 + out * 0.95
	_aim = maxf(0.0, _aim - delta)
	if _aim > 0.0:
		_arms[1].rotation.x = lerpf(_arms[1].rotation.x, 1.5, minf(1.0, _aim * 4.0))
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
