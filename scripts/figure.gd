class_name Figure
extends Node3D
## A person built from simple shapes, with arms and legs that swing and bend.

var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _dead := false
var _trunk := Node3D.new()
var _stride := 0.0
var _crouch := 0.0
var _strike := 0.0 # seconds left of a blow
var _push := 0.0 # and of a shove
var _aim := 0.0 # and of holding a pistol out
var _fallen := 0.0 # 1 when lying on the ground
var _reach := 0.0 # arms stretched out in front

const KNEE := -0.42 # from the hip
const ELBOW := -0.3 # from the shoulder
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
	_dead = not look.has("bag")
	for side: float in [-1.0, 1.0]:
		var leg := _joint(self, Vector3(side * 0.11, 0.85, 0), meshes[1])
		_legs.append(leg)
		_knees.append(_joint(leg, Vector3(0, KNEE, 0), meshes[2]))
		var arm := _joint(_trunk, Vector3(side * 0.26, 1.4, 0), meshes[3])
		arm.rotation.z = side * 0.12
		_arms.append(arm)
		_elbows.append(_joint(arm, Vector3(0, ELBOW, 0), meshes[5] if side > 0 and meshes.size() > 5 else meshes[4]))


func _joint(parent: Node3D, at: Vector3, mesh: Mesh) -> Node3D:
	var node := Node3D.new()
	node.position = at
	_part(node, mesh)
	parent.add_child(node)
	return node


func _part(parent: Node3D, mesh: Mesh) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	parent.add_child(node)


## Trunk, thigh, shin, upper arm, forearm, and for a survivor the forearm
## with the crowbar
static func _model(look: Dictionary) -> Array:
	var alive: bool = look.has("bag")
	var coat := Paints.plain(look.coat)
	var seam := Paints.plain(look.coat.darkened(0.3))
	var trousers := Paints.plain(look.trousers)
	var dark := Paints.plain(Color(0.09, 0.08, 0.08))
	var skin := Paints.plain(look.get("skin", Color(0.5, 0.56, 0.5)))
	var trunk := MeshKit.new()
	# A coat: wide at the shoulders, with a hem, a belt and a zipper
	_tube(trunk, Vector3(0, 0.8, 0), Vector3(0, 1.14, 0), 0.225, 0.2, coat, 0.76)
	_tube(trunk, Vector3(0, 1.12, 0), Vector3(0, 1.38, 0), 0.2, 0.235, coat, 0.72)
	_ball(trunk, Vector3(0, 1.38, 0), Vector3(0.5, 0.2, 0.33), coat)
	_tube(trunk, Vector3(0, 0.79, 0), Vector3(0, 0.84, 0), 0.232, 0.232, seam, 0.77)
	_tube(trunk, Vector3(0, 1.05, 0), Vector3(0, 1.1, 0), 0.212, 0.21, dark, 0.76)
	trunk.box(Vector3(0, 1.23, -0.158), Vector3(0.022, 0.3, 0.02), seam)
	for side: float in [-1.0, 1.0]: # pockets
		trunk.box(Vector3(side * 0.12, 0.95, -0.15), Vector3(0.1, 0.09, 0.03), seam, Basis(Vector3.UP, -side * 0.35))
	# Head
	_tube(trunk, Vector3(0, 1.42, 0), Vector3(0, 1.54, 0), 0.062, 0.058, skin)
	_ball(trunk, Vector3(0, 1.65, 0), Vector3(0.215, 0.26, 0.235), skin)
	_ball(trunk, Vector3(0, 1.575, -0.03), Vector3(0.16, 0.13, 0.18), skin) # jaw
	_ball(trunk, Vector3(0, 1.63, -0.122), Vector3(0.036, 0.06, 0.05), skin) # nose: the front is -z
	for side: float in [-1.0, 1.0]:
		_ball(trunk, Vector3(side * 0.108, 1.64, 0.005), Vector3(0.03, 0.06, 0.045), skin)
	if alive:
		var wool := Paints.plain(look.wool)
		for side: float in [-1.0, 1.0]:
			_ball(trunk, Vector3(side * 0.045, 1.668, -0.105), Vector3(0.034, 0.024, 0.02), Paints.plain(Color(0.95, 0.95, 0.93), 0.4))
			_ball(trunk, Vector3(side * 0.045, 1.668, -0.114), Vector3(0.015, 0.018, 0.012), dark)
			trunk.box(Vector3(side * 0.046, 1.697, -0.108), Vector3(0.042, 0.009, 0.015), Paints.plain(Color(0.25, 0.16, 0.1)), Basis(Vector3.BACK, -side * 0.1))
		trunk.box(Vector3(0, 1.578, -0.112), Vector3(0.05, 0.008, 0.02), Paints.plain(Color(0.55, 0.32, 0.27)))
		_round(trunk, Vector3(0, 1.47, 0), Vector3(0.115, 0.2, 0.12), wool) # scarf
		trunk.box(Vector3(0.07, 1.33, -0.17), Vector3(0.075, 0.24, 0.03), wool, Basis(Vector3.BACK, 0.12))
		_ball(trunk, Vector3(0, 1.735, 0.012), Vector3(0.25, 0.2, 0.265), wool) # hat
		_tube(trunk, Vector3(0, 1.7, 0.012), Vector3(0, 1.745, 0.012), 0.127, 0.127, Paints.plain(look.wool.darkened(0.2)), 1.06)
		_ball(trunk, Vector3(0, 1.85, 0.012), Vector3(0.08, 0.08, 0.08), Paints.plain(Color(0.9, 0.88, 0.82)))
		var leather := Paints.plain(Color(0.6, 0.36, 0.16))
		var strap := Paints.plain(Color(0.36, 0.21, 0.1))
		trunk.box(Vector3(0, 1.18, 0.25), Vector3(0.34, 0.42, 0.18), leather)
		trunk.box(Vector3(0, 1.36, 0.25), Vector3(0.36, 0.12, 0.2), Paints.plain(Color(0.45, 0.26, 0.12)))
		trunk.box(Vector3(0, 1.08, 0.35), Vector3(0.24, 0.17, 0.05), Paints.plain(Color(0.5, 0.29, 0.13)))
		_round(trunk, Vector3(0, 1.48, 0.25), Vector3(0.07, 0.4, 0.07), Paints.plain(Color(0.33, 0.4, 0.3)), Basis(Vector3.BACK, PI / 2)) # a blanket
		for side: float in [-1.0, 1.0]:
			trunk.box(Vector3(side * 0.13, 1.25, -0.155), Vector3(0.045, 0.34, 0.02), strap, Basis(Vector3.RIGHT, 0.05))
			trunk.box(Vector3(side * 0.13, 1.17, 0.345), Vector3(0.03, 0.34, 0.02), strap)
	else:
		var hair := Paints.plain(look.hair)
		var blood := Paints.plain(Color(0.23, 0.05, 0.05), 0.6)
		_ball(trunk, Vector3(0, 1.71, 0.03), Vector3(0.232, 0.18, 0.232), hair)
		for i in 5: # in strands
			trunk.box(Vector3(-0.09 + i * 0.045, 1.62 - i % 2 * 0.03, 0.105), Vector3(0.035, 0.18, 0.02), hair, Basis(Vector3.BACK, (i - 2) * 0.12))
		for side: float in [-1.0, 1.0]: # pale eyes in dark hollows, seen from the front
			_ball(trunk, Vector3(side * 0.045, 1.662, -0.098), Vector3(0.062, 0.05, 0.035), Paints.plain(look.get("skin", Color(0.5, 0.56, 0.5)).darkened(0.6)))
			_ball(trunk, Vector3(side * 0.045, 1.662, -0.112), Vector3(0.034, 0.03, 0.02), Paints.plain(Color(0.9, 0.94, 0.86), 0.3))
		_ball(trunk, Vector3(0, 1.55, -0.1), Vector3(0.08, 0.06, 0.05), dark) # an open mouth
		_ball(trunk, Vector3(0.012, 1.52, -0.105), Vector3(0.07, 0.05, 0.035), blood)
		_ball(trunk, Vector3(0.08, 1.24, -0.12), Vector3(0.17, 0.22, 0.09), Paints.plain(look.coat.darkened(0.5))) # a dark stain
		for i in 7: # the hem hangs in rags
			var angle := i * TAU / 7
			trunk.box(Vector3(cos(angle) * 0.215, 0.76 - i % 3 * 0.025, sin(angle) * 0.165), Vector3(0.11, 0.13, 0.02), coat if i % 2 else seam, Basis(Vector3.UP, -angle + PI / 2) * Basis(Vector3.BACK, (i % 3 - 1) * 0.2))
		for i in 3: # ribs in a tear
			trunk.box(Vector3(-0.12, 1.2 + i * 0.05, -0.148), Vector3(0.09, 0.016, 0.03), Paints.plain(Color(0.7, 0.68, 0.58)), Basis(Vector3.UP, 0.4))
	if look.has("pack"): # what is left of a survivor
		trunk.box(Vector3(0, 1.18, 0.24), Vector3(0.34, 0.42, 0.18), Paints.plain(Color(0.42, 0.26, 0.13)))
		trunk.box(Vector3(0.04, 1.34, 0.26), Vector3(0.34, 0.12, 0.2), Paints.plain(Color(0.3, 0.18, 0.1)), Basis(Vector3.BACK, 0.15))
	var thigh := MeshKit.new()
	_tube(thigh, Vector3(0, 0.04, 0), Vector3(0, KNEE, 0), 0.105, 0.075, trousers)
	_ball(thigh, Vector3(0, KNEE, 0), Vector3(0.15, 0.15, 0.15), trousers)
	var shin := MeshKit.new()
	_tube(shin, Vector3.ZERO, Vector3(0, -0.3, 0), 0.074, 0.06, trousers)
	var boots := Paints.plain(Color(0.16, 0.11, 0.09))
	_tube(shin, Vector3(0, -0.21, 0), Vector3(0, -0.38, 0), 0.077, 0.07, boots)
	_ball(shin, Vector3(0, -0.365, -0.05), Vector3(0.145, 0.11, 0.27), boots)
	shin.box(Vector3(0, -0.395, -0.045), Vector3(0.115, 0.05, 0.22), dark)
	var upper := MeshKit.new()
	_ball(upper, Vector3(0, -0.01, 0), Vector3(0.17, 0.18, 0.17), coat)
	_tube(upper, Vector3.ZERO, Vector3(0, ELBOW, 0), 0.08, 0.063, coat)
	_ball(upper, Vector3(0, ELBOW, 0), Vector3(0.126, 0.126, 0.126), coat)
	var parts: Array = [trunk.build(), thigh.build(), shin.build(), upper.build(), _forearm(look, "")]
	if alive:
		parts.append(_forearm(look, "crowbar"))
	return parts


## From the elbow to the hand, with what is held in it
static func _forearm(look: Dictionary, weapon: String) -> Mesh:
	var arm := MeshKit.new()
	var coat := Paints.plain(look.coat)
	var hand := Paints.plain(look.get("wool", look.get("skin", Color(0.5, 0.56, 0.5))))
	_tube(arm, Vector3.ZERO, Vector3(0, -0.22, 0), 0.063, 0.052, coat)
	_tube(arm, Vector3(0, -0.2, 0), Vector3(0, -0.24, 0), 0.057, 0.057, Paints.plain(look.coat.darkened(0.3)))
	_ball(arm, Vector3(0, -0.29, 0), Vector3(0.085, 0.12, 0.1), hand)
	if weapon == "": # fingers
		for i in 4:
			arm.box(Vector3(0, -0.36 - i % 2 * 0.008, -0.03 + i * 0.02), Vector3(0.022, 0.07, 0.016), hand)
	arm.box(Vector3(0, -0.29, -0.055), Vector3(0.024, 0.06, 0.024), hand, Basis(Vector3.RIGHT, 0.6))
	var iron := Paints.plain(Color(0.33, 0.36, 0.4), 0.35)
	var wood := Paints.plain(Color(0.5, 0.36, 0.22))
	match weapon:
		"crowbar":
			arm.box(Vector3(0, -0.3, -0.3), Vector3(0.035, 0.035, 0.75), iron)
			arm.box(Vector3(0, -0.36, -0.66), Vector3(0.035, 0.14, 0.035), iron)
		"axe":
			arm.box(Vector3(0, -0.3, -0.3), Vector3(0.04, 0.045, 0.85), wood)
			arm.box(Vector3(0, -0.38, -0.64), Vector3(0.04, 0.2, 0.13), iron)
			arm.box(Vector3(0, -0.49, -0.64), Vector3(0.025, 0.06, 0.18), Paints.plain(Color(0.7, 0.73, 0.77), 0.25))
		"spear":
			arm.box(Vector3(0, -0.3, -0.45), Vector3(0.035, 0.035, 1.9), wood)
			arm.box(Vector3(0, -0.3, -1.48), Vector3(0.025, 0.06, 0.2), iron)
			arm.box(Vector3(0, -0.3, -1.36), Vector3(0.05, 0.05, 0.08), Paints.plain(Color(0.6, 0.55, 0.45)))
		"pistol": # along the arm, so that it points ahead when the arm is raised
			var black := Paints.plain(Color(0.09, 0.09, 0.1), 0.4)
			arm.box(Vector3(0, -0.44, -0.02), Vector3(0.04, 0.22, 0.06), black)
			arm.box(Vector3(0, -0.34, 0.05), Vector3(0.036, 0.06, 0.12), black)
	return arm.build()


## Another weapon in the right hand
func hold(weapon: String) -> void:
	var name_of := "arm " + weapon
	if not _meshes.has(name_of):
		_meshes[name_of] = _forearm(SURVIVOR, weapon)
	(_elbows[1].get_child(0) as MeshInstance3D).mesh = _meshes[name_of]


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
		_legs[i].rotation.x = lerp_angle(_legs[i].rotation.x, way + swing * 0.18 + _crouch * 0.75, 0.35)
		# The knee bends while the leg comes forward.
		var bend := maxf(0.0, cos(_stride + i * PI)) * swing * 1.35 + 0.06 + _crouch * 1.15 + (0.0 if on_floor else 0.5)
		_knees[i].rotation.x = lerp_angle(_knees[i].rotation.x, -bend, 0.35)
		_arms[i].rotation.x = lerp_angle(_arms[i].rotation.x, -way * 0.9, 0.35)
		_elbows[i].rotation.x = lerpf(_elbows[i].rotation.x, 0.18 + swing * 0.8, 0.3)
	_strike = maxf(0.0, _strike - delta)
	_push = maxf(0.0, _push - delta)
	if _reach > 0.0:
		for i in 2:
			_arms[i].rotation.x = lerpf(_arms[i].rotation.x, 1.3 + i * 0.12 + 0.12 * sin(_stride * 0.7 + i * 2.0), _reach)
			_elbows[i].rotation.x = lerpf(_elbows[i].rotation.x, 0.25 - i * 0.12, _reach)
	if _strike > 0.0:
		var done := 1.0 - _strike / STRIKE
		_arms[1].rotation.x = lerpf(0.4, 2.7, done / 0.3) if done < 0.3 else lerpf(2.7, 0.5, minf(1.0, (done - 0.3) / 0.25))
		_elbows[1].rotation.x = lerpf(0.2, 0.9, done / 0.3) if done < 0.3 else lerpf(0.9, 0.05, minf(1.0, (done - 0.3) / 0.2))
	elif _push > 0.0:
		var out := sin(_push / PUSH * PI)
		for arm in _arms:
			arm.rotation.x = 0.7 + out * 0.95
		for elbow in _elbows:
			elbow.rotation.x = 1.3 * (1.0 - out)
	_aim = maxf(0.0, _aim - delta)
	if _aim > 0.0:
		_arms[1].rotation.x = lerpf(_arms[1].rotation.x, 1.5, minf(1.0, _aim * 4.0))
		_elbows[1].rotation.x = lerpf(_elbows[1].rotation.x, 0.0, minf(1.0, _aim * 4.0))
	# The dead hang forward and to one side.
	_trunk.rotation.z = 0.07 + 0.05 * sin(_stride) if _dead else 0.0
	var lean := (-0.13 if _dead else 0.0) - 0.16 * clampf(speed / Config.RUN_SPEED, 0, 1) - 0.42 * _crouch
	_trunk.rotation.x = lerpf(_trunk.rotation.x, lean, 1.0 - exp(-8.0 * delta))
	_trunk.position = Vector3(0, absf(sin(_stride)) * 0.045 * swing - 0.16 * _crouch, 0.3 * _crouch)
	for leg in _legs:
		leg.position.y = 0.85 - 0.16 * _crouch


static func _round(kit: MeshKit, middle: Vector3, size: Vector3, paint: Material, turn := Basis()) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = size.x
	mesh.height = maxf(size.y, size.x * 2)
	mesh.radial_segments = 16
	mesh.rings = 4
	kit.add(mesh, Transform3D(turn * Basis.from_scale(Vector3(1, 1, size.z / size.x)), middle), paint)


static func _ball(kit: MeshKit, middle: Vector3, size: Vector3, paint: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 18
	mesh.rings = 9
	kit.add(mesh, Transform3D(Basis.from_scale(size), middle), paint)


## From one height to another, wider or narrower at the end. flat: its depth
static func _tube(kit: MeshKit, from: Vector3, to: Vector3, wide_from: float, wide_to: float, paint: Material, flat := 1.0) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = wide_from if from.y < to.y else wide_to
	mesh.top_radius = wide_to if from.y < to.y else wide_from
	mesh.height = absf(to.y - from.y)
	mesh.radial_segments = 14
	mesh.rings = 1
	kit.add(mesh, Transform3D(Basis.from_scale(Vector3(1, 1, flat)), (from + to) / 2), paint)
