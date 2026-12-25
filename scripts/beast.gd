class_name Beast
extends Node3D
## The realistic body of a deer or a wolf. Its legs swing, bend and stretch
## out, and its head goes down to graze.

enum {TRUNK, NECK, HEAD, TAIL, LEGS} # then for each leg: upper, lower, paw

var _body: Body
var _bones: Skeleton3D

static var _dressed := {}


## eyes: a glowing paint for them, or null
func _init(what: String, eyes: Material = null) -> void:
	_body = Body.of(what)
	if not _dressed.has(what):
		_dressed[what] = _body.dressed()
	_bones = _body.bones()
	add_child(_bones)
	var shape := MeshInstance3D.new()
	shape.mesh = _dressed[what]
	_bones.add_child(shape)
	shape.skeleton = NodePath("..")
	if eyes:
		var kit := MeshKit.new()
		for spot in _body.eyes:
			Figure._ball(kit, spot - _body.joints[HEAD], Vector3.ONE * 0.022, eyes)
		var both := kit.place_in(_bones)
		both.name = "Eyes"
	pose([0.0, 0.0, 0.0, 0.0], 0.0, 0.0)


## swings: of each leg (front left, front right, hind left, hind right) in
## radians, forward above 0. bent: 0 to 1, a crouch. down: the head, 0 to 1
func pose(swings: Array, bent: float, down: float, tail := 0.0) -> void:
	var at := _body.joints
	var sink := Vector3.DOWN * bent * 0.13
	_put(TRUNK, Quaternion(Vector3.RIGHT, -0.05 * bent), at[TRUNK] + sink)
	var neck := Quaternion(Vector3.RIGHT, -1.15 * down - 0.35 * bent)
	_put(NECK, neck, at[NECK] + sink)
	var head := Quaternion(Vector3.RIGHT, -0.75 * down + 0.05 * bent)
	var there := at[NECK] + sink + neck * (at[HEAD] - at[NECK])
	_put(HEAD, head, there)
	var eyes := _bones.get_node_or_null("Eyes")
	if eyes:
		eyes.transform = Transform3D(Basis(head), there)
	_put(TAIL, Quaternion(Vector3.RIGHT, tail), at[TAIL] + sink)
	for leg in 4:
		var first := LEGS + leg * 3
		var front := leg < 2
		var swing: float = swings[leg]
		var lift := maxf(0.0, sin(swing * 1.4 + 0.5)) * minf(absf(swing) * 1.6, 1.0) # the paw leaves the ground on its way forward
		var upper := Quaternion(Vector3.RIGHT, swing + bent * (-0.55 if front else 0.5))
		var lower := Quaternion(Vector3.RIGHT, swing + (-lift * 0.9 + bent * 0.6 if front else -lift * 0.5 - bent * 0.6))
		var paw := Quaternion(Vector3.RIGHT, swing * 0.6 - lift * 0.7)
		var spot := at[first] + sink
		_put(first, upper, spot)
		spot += upper * (at[first + 1] - at[first])
		_put(first + 1, lower, spot)
		spot += lower * (at[first + 2] - at[first + 1])
		_put(first + 2, paw, spot)


func _put(bone: int, turn: Quaternion, at: Vector3) -> void:
	_bones.set_bone_pose_rotation(bone, turn)
	_bones.set_bone_pose_position(bone, at)
