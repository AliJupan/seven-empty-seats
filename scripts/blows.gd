class_name Blows
## How a survivor strikes: moves made of a few poses, each saying where the
## right hand is and where the tool points. The arms follow from that.
## Places are measured from the chest: x to the right, y up, -z ahead.

## at: seconds. turn: of the chest, yaw, pitch and roll. hand, tool: of the
## right hand. grip: where along the tool the left hand holds it, or left: its
## place. down: how far the hips sink. legs: thigh and knee, left and right.
## ease: above 1 it starts slowly, below 1 it ends slowly
const POSES := {
	"Bash_A": {"hits": 0.26, "poses": [ # from above the right shoulder, down to the left
		{"at": 0.0, "turn": [0.0, -0.05, 0.0], "hand": [0.3, -0.2, -0.22], "tool": [0.0, 0.5, -0.9], "left": [-0.24, -0.2, -0.2], "legs": [0.12, 0.2, -0.1, 0.15]},
		{"at": 0.14, "turn": [-0.5, 0.06, -0.1], "hand": [0.36, 0.36, 0.08], "tool": [0.15, 0.75, 0.6], "left": [-0.2, 0.05, -0.36], "legs": [0.22, 0.3, -0.22, 0.25], "ease": 0.6},
		{"at": 0.21, "turn": [-0.12, -0.05, 0.0], "hand": [0.32, 0.36, -0.28], "tool": [0.05, 0.98, -0.2], "left": [-0.27, -0.05, -0.24], "legs": [0.3, 0.4, -0.28, 0.25], "ease": 1.5},
		{"at": 0.26, "turn": [0.25, -0.22, 0.06], "hand": [0.12, 0.1, -0.5], "tool": [-0.25, 0.1, -1.0], "left": [-0.3, -0.2, -0.02], "legs": [0.36, 0.5, -0.32, 0.25], "ease": 1.0},
		{"at": 0.36, "turn": [0.5, -0.34, 0.1], "hand": [-0.14, -0.26, -0.42], "tool": [-0.6, -0.55, -0.6], "left": [-0.32, -0.25, 0.08], "legs": [0.38, 0.55, -0.32, 0.25], "ease": 0.6},
		{"at": 0.62, "turn": [0.0, -0.05, 0.0], "hand": [0.3, -0.2, -0.22], "tool": [0.0, 0.5, -0.9], "left": [-0.24, -0.2, -0.2], "legs": [0.12, 0.2, -0.1, 0.15], "ease": 0.8},
	]},
	"Bash_B": {"hits": 0.26, "poses": [ # and back again from the left
		{"at": 0.0, "turn": [0.0, -0.05, 0.0], "hand": [0.3, -0.2, -0.22], "tool": [0.0, 0.5, -0.9], "left": [-0.24, -0.2, -0.2], "legs": [0.12, 0.2, -0.1, 0.15]},
		{"at": 0.14, "turn": [0.62, 0.0, 0.08], "hand": [-0.2, 0.22, -0.24], "tool": [-0.75, 0.6, 0.35], "left": [-0.3, -0.2, -0.06], "legs": [0.16, 0.3, -0.18, 0.25], "ease": 0.6},
		{"at": 0.21, "turn": [0.3, -0.1, 0.0], "hand": [0.0, 0.2, -0.46], "tool": [-0.75, 0.4, -0.55], "left": [-0.32, -0.2, 0.02], "legs": [0.24, 0.4, -0.26, 0.25], "ease": 1.5},
		{"at": 0.26, "turn": [-0.12, -0.16, -0.04], "hand": [0.26, 0.08, -0.5], "tool": [0.1, 0.1, -1.0], "left": [-0.3, -0.16, -0.05], "legs": [0.32, 0.5, -0.3, 0.25], "ease": 1.0},
		{"at": 0.36, "turn": [-0.5, -0.18, -0.08], "hand": [0.54, -0.06, -0.18], "tool": [0.95, -0.15, -0.3], "left": [-0.26, -0.12, -0.18], "legs": [0.34, 0.5, -0.3, 0.25], "ease": 0.6},
		{"at": 0.62, "turn": [0.0, -0.05, 0.0], "hand": [0.3, -0.2, -0.22], "tool": [0.0, 0.5, -0.9], "left": [-0.24, -0.2, -0.2], "legs": [0.12, 0.2, -0.1, 0.15], "ease": 0.8},
	]},
	"Cleave": {"hits": 0.38, "poses": [ # with both hands
		{"at": 0.0, "turn": [-0.1, -0.05, 0.0], "hand": [0.22, -0.22, -0.26], "tool": [-0.35, 0.65, -0.65], "grip": -0.24, "legs": [0.15, 0.25, -0.12, 0.15]},
		{"at": 0.2, "turn": [-0.55, 0.12, -0.08], "hand": [0.3, 0.34, -0.06], "tool": [0.25, 0.7, 0.66], "grip": -0.24, "legs": [0.2, 0.3, -0.24, 0.25], "ease": 0.6},
		{"at": 0.31, "turn": [-0.15, 0.02, 0.0], "hand": [0.18, 0.4, -0.34], "tool": [0.02, 0.98, -0.1], "grip": -0.24, "legs": [0.32, 0.42, -0.3, 0.25], "ease": 1.6},
		{"at": 0.38, "turn": [0.18, -0.26, 0.05], "hand": [0.06, 0.06, -0.52], "tool": [-0.2, 0.1, -1.0], "grip": -0.24, "legs": [0.42, 0.6, -0.34, 0.25], "ease": 1.0},
		{"at": 0.5, "turn": [0.38, -0.44, 0.08], "hand": [-0.06, -0.3, -0.44], "tool": [-0.45, -0.7, -0.55], "grip": -0.24, "legs": [0.45, 0.68, -0.34, 0.25], "ease": 0.6},
		{"at": 0.9, "turn": [-0.1, -0.05, 0.0], "hand": [0.22, -0.22, -0.26], "tool": [-0.35, 0.65, -0.65], "grip": -0.24, "legs": [0.15, 0.25, -0.12, 0.15], "ease": 0.8},
	]},
	"Chop": {"hits": 0.36, "poses": [ # into a trunk, where it sticks for a moment
		{"at": 0.0, "turn": [-0.25, -0.05, 0.0], "hand": [0.28, -0.14, -0.26], "tool": [0.1, 0.55, -0.8], "grip": -0.24, "legs": [0.2, 0.3, -0.18, 0.2]},
		{"at": 0.2, "turn": [-0.85, 0.05, -0.05], "hand": [0.42, 0.2, 0.0], "tool": [0.72, 0.6, 0.34], "grip": -0.24, "legs": [0.2, 0.3, -0.24, 0.25], "ease": 0.6},
		{"at": 0.29, "turn": [-0.4, -0.05, 0.0], "hand": [0.36, 0.14, -0.32], "tool": [0.85, 0.38, -0.3], "grip": -0.24, "legs": [0.28, 0.4, -0.28, 0.25], "ease": 1.6},
		{"at": 0.36, "turn": [0.12, -0.2, 0.04], "hand": [0.14, -0.08, -0.5], "tool": [0.12, 0.02, -1.0], "grip": -0.24, "legs": [0.36, 0.5, -0.32, 0.25], "ease": 1.0},
		{"at": 0.46, "turn": [0.13, -0.21, 0.04], "hand": [0.14, -0.1, -0.5], "tool": [0.1, 0.0, -1.0], "grip": -0.24, "legs": [0.36, 0.52, -0.32, 0.25]},
		{"at": 0.78, "turn": [-0.25, -0.05, 0.0], "hand": [0.28, -0.14, -0.26], "tool": [0.1, 0.55, -0.8], "grip": -0.24, "legs": [0.2, 0.3, -0.18, 0.2], "ease": 0.8},
	]},
	"Sweep_A": {"hits": 0.34, "poses": [ # both hands, level, from the right to the left
		{"at": 0.0, "turn": [-0.2, -0.05, 0.0], "hand": [0.2, -0.24, -0.26], "tool": [0.35, 0.75, -0.5], "grip": -0.24, "legs": [0.18, 0.28, -0.15, 0.18]},
		{"at": 0.18, "turn": [-0.95, 0.02, -0.05], "hand": [0.42, 0.06, 0.06], "tool": [0.55, 0.65, 0.6], "grip": -0.24, "legs": [0.2, 0.3, -0.24, 0.25], "ease": 0.6},
		{"at": 0.27, "turn": [-0.45, -0.05, 0.0], "hand": [0.4, 0.0, -0.28], "tool": [0.95, 0.2, -0.1], "grip": -0.24, "legs": [0.3, 0.4, -0.3, 0.25], "ease": 1.6},
		{"at": 0.34, "turn": [0.15, -0.12, 0.04], "hand": [0.14, -0.04, -0.52], "tool": [0.1, 0.02, -1.0], "grip": -0.24, "legs": [0.38, 0.5, -0.34, 0.25], "ease": 1.0},
		{"at": 0.46, "turn": [0.75, -0.14, 0.06], "hand": [-0.24, -0.02, -0.4], "tool": [-0.95, 0.15, -0.1], "grip": -0.24, "legs": [0.4, 0.55, -0.34, 0.25], "ease": 0.6},
		{"at": 0.9, "turn": [-0.2, -0.05, 0.0], "hand": [0.2, -0.24, -0.26], "tool": [0.35, 0.75, -0.5], "grip": -0.24, "legs": [0.18, 0.28, -0.15, 0.18], "ease": 0.8},
	]},
	"Sweep_B": {"hits": 0.34, "poses": [ # and back
		{"at": 0.0, "turn": [0.2, -0.05, 0.0], "hand": [0.12, -0.2, -0.32], "tool": [-0.3, 0.75, -0.5], "grip": -0.24, "legs": [0.18, 0.28, -0.15, 0.18]},
		{"at": 0.18, "turn": [0.9, 0.02, 0.05], "hand": [-0.24, 0.04, -0.3], "tool": [-0.8, 0.6, 0.2], "grip": -0.24, "legs": [0.2, 0.3, -0.24, 0.25], "ease": 0.6},
		{"at": 0.27, "turn": [0.45, -0.05, 0.0], "hand": [-0.12, 0.0, -0.48], "tool": [-0.95, 0.2, -0.3], "grip": -0.24, "legs": [0.3, 0.4, -0.3, 0.25], "ease": 1.6},
		{"at": 0.34, "turn": [-0.1, -0.12, -0.04], "hand": [0.12, -0.04, -0.54], "tool": [-0.1, 0.02, -1.0], "grip": -0.24, "legs": [0.38, 0.5, -0.34, 0.25], "ease": 1.0},
		{"at": 0.46, "turn": [-0.65, -0.1, -0.06], "hand": [0.46, 0.0, -0.18], "tool": [0.95, 0.15, -0.2], "grip": -0.24, "legs": [0.4, 0.55, -0.34, 0.25], "ease": 0.6},
		{"at": 0.9, "turn": [-0.2, -0.05, 0.0], "hand": [0.2, -0.24, -0.26], "tool": [0.35, 0.75, -0.5], "grip": -0.24, "legs": [0.18, 0.28, -0.15, 0.18], "ease": 0.8},
	]},
	"Stab": {"hits": 0.17, "poses": [ # with a knife, short and quick
		{"at": 0.0, "turn": [-0.2, -0.08, 0.0], "hand": [0.26, -0.2, -0.22], "tool": [-0.1, 0.25, -1.0], "left": [-0.18, -0.08, -0.32], "legs": [0.2, 0.3, -0.16, 0.2]},
		{"at": 0.09, "turn": [-0.6, 0.0, 0.0], "hand": [0.34, -0.12, 0.04], "tool": [-0.1, 0.2, -1.0], "left": [-0.14, 0.0, -0.4], "legs": [0.2, 0.32, -0.24, 0.3], "ease": 0.7},
		{"at": 0.17, "turn": [0.42, -0.2, 0.0], "hand": [0.04, 0.06, -0.55], "tool": [-0.08, 0.12, -1.0], "left": [-0.28, -0.14, -0.08], "legs": [0.42, 0.55, -0.34, 0.2], "ease": 1.5},
		{"at": 0.22, "turn": [0.45, -0.2, 0.0], "hand": [0.04, 0.05, -0.55], "tool": [-0.08, 0.1, -1.0], "left": [-0.28, -0.14, -0.08], "legs": [0.42, 0.55, -0.34, 0.2]},
		{"at": 0.42, "turn": [-0.2, -0.08, 0.0], "hand": [0.26, -0.2, -0.22], "tool": [-0.1, 0.25, -1.0], "left": [-0.18, -0.08, -0.32], "legs": [0.2, 0.3, -0.16, 0.2], "ease": 0.8},
	]},
	"Thrust": {"hits": 0.24, "poses": [ # of a spear
		{"at": 0.0, "turn": [-0.45, -0.05, 0.0], "hand": [0.3, -0.22, -0.06], "tool": [-0.12, 0.12, -1.0], "grip": 0.3, "legs": [0.2, 0.3, -0.2, 0.2]},
		{"at": 0.13, "turn": [-0.8, 0.02, 0.0], "hand": [0.34, -0.16, 0.16], "tool": [-0.16, 0.06, -1.0], "grip": 0.3, "legs": [0.16, 0.3, -0.28, 0.35], "ease": 0.6},
		{"at": 0.24, "turn": [-0.28, -0.24, 0.0], "hand": [0.17, -0.1, -0.35], "tool": [-0.06, 0.08, -1.0], "grip": 0.14, "legs": [0.45, 0.6, -0.4, 0.2], "ease": 1.8},
		{"at": 0.32, "turn": [-0.26, -0.26, 0.0], "hand": [0.17, -0.1, -0.36], "tool": [-0.06, 0.07, -1.0], "grip": 0.14, "legs": [0.46, 0.62, -0.4, 0.2], "ease": 0.7},
		{"at": 0.7, "turn": [-0.45, -0.05, 0.0], "hand": [0.3, -0.22, -0.06], "tool": [-0.12, 0.12, -1.0], "grip": 0.3, "legs": [0.2, 0.3, -0.2, 0.2], "ease": 0.9},
	]},
	"Hammer": {"hits": 0.3, "poses": [ # nails something on, over and over
		{"at": 0.0, "turn": [0.05, -0.16, 0.0], "hand": [0.2, -0.02, -0.44], "tool": [-0.1, 0.1, -1.0], "left": [-0.04, -0.06, -0.5], "legs": [0.22, 0.35, -0.16, 0.2]},
		{"at": 0.2, "turn": [-0.22, -0.08, 0.0], "hand": [0.3, 0.2, -0.24], "tool": [0.0, 0.95, -0.2], "left": [-0.04, -0.06, -0.5], "legs": [0.2, 0.32, -0.16, 0.2], "ease": 0.7},
		{"at": 0.3, "turn": [0.05, -0.17, 0.0], "hand": [0.2, -0.03, -0.45], "tool": [-0.1, 0.06, -1.0], "left": [-0.04, -0.06, -0.5], "legs": [0.22, 0.35, -0.16, 0.2], "ease": 1.9},
		{"at": 0.4, "turn": [0.05, -0.16, 0.0], "hand": [0.2, -0.02, -0.44], "tool": [-0.1, 0.1, -1.0], "left": [-0.04, -0.06, -0.5], "legs": [0.22, 0.35, -0.16, 0.2]},
	]},
}
## The moves of each weapon, one after another. Others are swung with one hand.
const SWINGS := {
	"axe": ["Cleave", "Sweep_A"], "pick": ["Cleave"], "sledge": ["Cleave"], "bat": ["Sweep_A", "Sweep_B"],
	"spear": ["Thrust"], "knife": ["Stab", "Bash_B"],
}
## How weapons for two hands are carried between blows
const CARRY := {"axe": "heavy", "pick": "heavy", "sledge": "heavy", "bat": "heavy", "spear": "spear", "bow": "bow"}
const SHAFT := Vector3(0, -0.08, 0) # from the palm to the middle of what it holds
const HOLDS := {
	"heavy": {"hand": [0.17, -0.05, -0.31], "tool": [0.62, 0.72, -0.3], "grip": -0.27}, # across the body, ready
	"spear": {"hand": [0.25, -0.22, -0.03], "tool": [-0.46, 0.34, -0.8], "grip": 0.36},
	"bow": {"hand": [0.1, 0.02, -0.56], "left": [0.06, 0.03, -0.24]},
	"torch": {"left": [-0.3, -0.02, -0.4]},
}


## Where a tool for one hand points while nobody strikes: standing, and on the
## move, when it must stay clear of the face
const POINTS := {
	"crowbar": [[0.12, -0.25, -1.0], [0.55, -0.15, -1.0]],
	"torch": [[0.3, 0.75, -0.8], [0.6, 0.65, -0.8]],
	"pistol": [[0.1, -0.9, -0.6], [0.1, -0.25, -1.0]],
}
const WRIST_BENDS := 1.1 # radians


## The right hand between blows, no further bent than a wrist goes
static func wrist(forearm: Quaternion, chest: Quaternion, weapon: String, moving: float) -> Quaternion:
	var points: Array = POINTS.get(weapon, POINTS.crowbar)
	return grasp(forearm, (chest * _vector(points[0]).lerp(_vector(points[1]), moving)).normalized())


## A hand around a tool that points there, as far as the wrist allows
static func grasp(forearm: Quaternion, tool: Vector3) -> Quaternion:
	var goal := _hand(forearm, tool)
	var bent := forearm.angle_to(goal)
	return goal if bent <= WRIST_BENDS else forearm.slerp(goal, WRIST_BENDS / bent)


## The move for this weapon. number: of the blow, so that they take turns
static func with(weapon: String, number: int) -> String:
	var moves: Array = SWINGS.get(weapon, ["Bash_A", "Bash_B"])
	return moves[number % moves.size()]


## The arms of someone who holds something this way: left arm and forearm, right
## arm and forearm, and the right hand
static func held(joints: PackedVector3Array, chest: Quaternion, how: String, sway: Vector3) -> Array[Quaternion]:
	var pose: Dictionary = HOLDS[how]
	if not pose.has("hand"):
		return arm(joints, Body.ARM_L, chest, chest * (_vector(pose.left) + sway), Vector3(-0.7, -0.75, 0.3))
	var hand := chest * (_vector(pose.hand) + sway)
	var right := arm(joints, Body.ARM_R, chest, hand, Vector3(0.7, -0.7, 0.45))
	var tool := chest * _vector(pose.tool).normalized() if pose.has("tool") else Vector3.ZERO
	var left := arm(joints, Body.ARM_L, chest, hand + tool * float(pose.grip) + _hand(right[1], tool) * SHAFT if pose.has("grip") else chest * _vector(pose.left), Vector3(-0.7, -0.75 if pose.has("grip") else 0.1, 0.3))
	return [left[0], left[1], right[0], right[1], _hand(right[1], tool) if pose.has("tool") else right[1]]


## Works them all out and puts them beside the others
static func add_to(moves: Moves) -> void:
	var body := Body.of(Figure.SURVIVOR.body)
	for move: String in POSES:
		_make(moves, body.joints, move)


static func _make(moves: Moves, joints: PackedVector3Array, move: String) -> void:
	var poses: Array = POSES[move].poses
	var turns: Array[Quaternion] = []
	var hips := PackedVector3Array()
	var i := 0
	for frame in int(poses[-1].at * Moves.RATE) + 1:
		var time := frame / Moves.RATE
		while i < poses.size() - 2 and time > poses[i + 1].at:
			i += 1
		var from: Dictionary = poses[i]
		var to: Dictionary = poses[i + 1]
		var share := pow(clampf(inverse_lerp(from.at, to.at, time), 0.0, 1.0), to.get("ease", 1.0))
		var mix := func(name: String) -> Vector3: return _vector(from[name]).lerp(_vector(to[name]), share)
		var turn: Vector3 = mix.call("turn")
		var chest := Quaternion(Vector3.UP, turn.x) * Quaternion(Vector3.RIGHT, turn.y) * Quaternion(Vector3.BACK, turn.z)
		var hand: Vector3 = mix.call("hand")
		var tool := (mix.call("tool") as Vector3).normalized()
		var right := arm(joints, Body.ARM_R, chest, hand, Vector3(0.7, -0.7, 0.45))
		var left_at: Vector3 = hand + tool * lerpf(from.grip, to.grip, share) + _hand(right[1], tool) * SHAFT if to.has("grip") else mix.call("left")
		var left := arm(joints, Body.ARM_L, chest, left_at, Vector3(-0.7, -0.75, 0.3))
		turns.append(chest)
		turns.append(chest.slerp(Quaternion(Vector3.RIGHT, -0.06), 0.78)) # the eyes stay on the goal
		turns.append_array([left[0], right[0], left[1], right[1], _hand(right[1], tool)])
		var legs: Array = range(4).map(func(k: int) -> float: return lerpf(from.legs[k], to.legs[k], share))
		var aside := [Quaternion(Vector3.BACK, -0.08), Quaternion(Vector3.BACK, 0.08)]
		for side in 2:
			turns.append(aside[side] * Quaternion(Vector3.RIGHT, legs[side * 2]))
		for side in 2:
			turns.append(aside[side] * Quaternion(Vector3.RIGHT, legs[side * 2] - legs[side * 2 + 1]))
		for side in 2:
			turns.append(Quaternion(Vector3.UP, 0.12 - side * 0.35))
		hips.append(Vector3(0, -0.05, -0.12 * sin(maxf(legs[0], 0.0))))
	moves.turns[move] = turns
	moves.hips[move] = hips
	moves.strides[move] = 0.0


static func _vector(from: Array) -> Vector3:
	return Vector3(from[0], from[1], from[2])


## Upper arm and forearm, so that the hand gets there. The elbow goes to pole.
static func arm(joints: PackedVector3Array, bone: int, chest: Quaternion, hand: Vector3, pole: Vector3) -> Array[Quaternion]:
	var elbow := joints[bone + 2] - joints[bone]
	var wrist := joints[bone + 4] - joints[bone + 2]
	var shoulder := chest * (joints[bone] - joints[Body.CHEST])
	var a := elbow.length()
	var b := wrist.length()
	var way := hand - Figure.PALM - shoulder
	var far := clampf(way.length(), absf(a - b) + 0.02, a + b - 0.012)
	way = way.normalized()
	var side := chest * pole
	side = (side - way * side.dot(way)).normalized()
	var along := (a * a - b * b + far * far) / (2.0 * far)
	var bent := way * along + side * sqrt(maxf(a * a - along * along, 0.0))
	var axis := way.cross(side) # the hinge of the elbow
	return [_aim(elbow, bent, axis, bone == Body.ARM_L), _aim(wrist, way * far - bent, axis, bone == Body.ARM_L)]


## Turns a bone from hanging down to way, with its hinge along axis
static func _aim(rest: Vector3, way: Vector3, axis: Vector3, _left: bool) -> Quaternion:
	var down := -way.normalized()
	var x := axis.normalized()
	if x.dot(Vector3.RIGHT) < 0.0:
		x = -x
	x = (x - down * x.dot(down)).normalized()
	var goal := Basis(x, down, x.cross(down))
	return goal.get_rotation_quaternion() * Quaternion(rest.normalized(), Vector3.DOWN)


static func _hand(forearm: Quaternion, tool: Vector3) -> Quaternion:
	var up := forearm * Vector3.UP
	var z := -tool
	var x := up.cross(z)
	if x.length() < 0.15:
		x = forearm * Vector3.RIGHT
	x = x.normalized()
	return Basis(x, z.cross(x).normalized(), z).orthonormalized().get_rotation_quaternion()
