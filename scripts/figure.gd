class_name Figure
extends Node3D
## A person built from simple shapes. The parts follow the turns in Moves.

var _parts: Array[MeshInstance3D] = [] # in the order of Moves. The dead have no HAND_R
var _turns: Array[Quaternion] = []
var _hips := Vector3.ZERO
var _dead := false
var _way := 0.0 # how much of the step is done, 0 to 1
var _waited := 0.0 # seconds since the parts last moved
var _skipped := 0
var _top := "" # a move of the upper body only
var _top_at := 0.0 # seconds
var _top_rate := 1.0
var _push := 0.0 # seconds left of a shove
var _aim := 0.0 # and of holding a pistol out
var _lying := false
var _fall := 1.0 # how much of falling or getting up is done. A little over 1 when at rest
var asleep := false # lies calmly, with empty hands
var _busy := "" # work for the whole body
var _busy_at := 0.0 # from 0 to 1
var _reach := 0.0 # arms stretched out in front

const HIPS := Vector3(0, 0.9, 0)
const HIP := Vector3(0, -0.05, 0) # from the hips, without the side
const HIP_SIDE := 0.11
const KNEE := Vector3(0, -0.42, 0) # from the hip
const ANKLE := Vector3(0, -0.34, 0) # from the knee
const SOLE := 0.08 # below the ankle
const SHOULDER := Vector3(0.24, 1.4, 0)
const ELBOW := -0.3 # from the shoulder
const WRIST := Vector3(0, -0.23, 0) # from the elbow
const NECK := Vector3(0, 1.47, 0)
const FALLS := 0.75 # seconds
const RISES := 0.85
const LIFT := 0.12 # so that the back lies on the ground and not in it
const LIES := 0.5 # meters behind the feet are the hips of someone who lies
const FAR := 30.0 # meters. The dead further away move in fewer pictures
const SWING_HITS := 0.57 # share of the swing after which it hits
const CLAW_HITS := 0.36
const CHOP_HITS := 0.3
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
	_dead = not look.has("bag")
	for part: int in Moves.PARTS:
		var node := MeshInstance3D.new()
		node.mesh = meshes[part]
		add_child(node)
		_parts.append(node)
	_way = randf() if _dead else 0.0
	_turns.assign(Moves.all().turns["Zombie_Idle_Loop" if _dead else "Idle_Loop"].slice(0, Moves.PARTS))
	_hips = Moves.all().hips["Zombie_Idle_Loop" if _dead else "Idle_Loop"][0]
	_place()


## The meshes of all parts, in the order of Moves
static func _model(look: Dictionary) -> Array:
	var alive: bool = look.has("bag")
	var coat := Paints.plain(look.coat)
	var seam := Paints.plain(look.coat.darkened(0.3))
	var trousers := Paints.plain(look.trousers)
	var dark := Paints.plain(Color(0.09, 0.08, 0.08))
	var skin := Paints.plain(look.get("skin", Color(0.5, 0.56, 0.5)))
	var trunk := MeshKit.new()
	var head := MeshKit.new()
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
	_ball(head, Vector3(0, 1.65, 0), Vector3(0.215, 0.26, 0.235), skin)
	_ball(head, Vector3(0, 1.575, -0.03), Vector3(0.16, 0.13, 0.18), skin) # jaw
	_ball(head, Vector3(0, 1.63, -0.122), Vector3(0.036, 0.06, 0.05), skin) # nose: the front is -z
	for side: float in [-1.0, 1.0]:
		_ball(head, Vector3(side * 0.108, 1.64, 0.005), Vector3(0.03, 0.06, 0.045), skin)
	if alive:
		var wool := Paints.plain(look.wool)
		for side: float in [-1.0, 1.0]:
			_ball(head, Vector3(side * 0.045, 1.668, -0.105), Vector3(0.034, 0.024, 0.02), Paints.plain(Color(0.95, 0.95, 0.93), 0.4))
			_ball(head, Vector3(side * 0.045, 1.668, -0.114), Vector3(0.015, 0.018, 0.012), dark)
			head.box(Vector3(side * 0.046, 1.697, -0.108), Vector3(0.042, 0.009, 0.015), Paints.plain(Color(0.25, 0.16, 0.1)), Basis(Vector3.BACK, -side * 0.1))
		head.box(Vector3(0, 1.578, -0.112), Vector3(0.05, 0.008, 0.02), Paints.plain(Color(0.55, 0.32, 0.27)))
		_round(trunk, Vector3(0, 1.47, 0), Vector3(0.115, 0.2, 0.12), wool) # scarf
		trunk.box(Vector3(0.07, 1.33, -0.17), Vector3(0.075, 0.24, 0.03), wool, Basis(Vector3.BACK, 0.12))
		_ball(head, Vector3(0, 1.735, 0.012), Vector3(0.25, 0.2, 0.265), wool) # hat
		_tube(head, Vector3(0, 1.7, 0.012), Vector3(0, 1.745, 0.012), 0.127, 0.127, Paints.plain(look.wool.darkened(0.2)), 1.06)
		_ball(head, Vector3(0, 1.85, 0.012), Vector3(0.08, 0.08, 0.08), Paints.plain(Color(0.9, 0.88, 0.82)))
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
		_ball(head, Vector3(0, 1.71, 0.03), Vector3(0.232, 0.18, 0.232), hair)
		for i in 5: # in strands
			head.box(Vector3(-0.09 + i * 0.045, 1.62 - i % 2 * 0.03, 0.105), Vector3(0.035, 0.18, 0.02), hair, Basis(Vector3.BACK, (i - 2) * 0.12))
		for side: float in [-1.0, 1.0]: # pale eyes in dark hollows, seen from the front
			_ball(head, Vector3(side * 0.045, 1.662, -0.098), Vector3(0.062, 0.05, 0.035), Paints.plain(look.get("skin", Color(0.5, 0.56, 0.5)).darkened(0.6)))
			_ball(head, Vector3(side * 0.045, 1.662, -0.112), Vector3(0.034, 0.03, 0.02), Paints.plain(Color(0.9, 0.94, 0.86), 0.3))
		_ball(head, Vector3(0, 1.55, -0.1), Vector3(0.08, 0.06, 0.05), dark) # an open mouth
		_ball(head, Vector3(0.012, 1.52, -0.105), Vector3(0.07, 0.05, 0.035), blood)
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
	_tube(thigh, Vector3(0, 0.04, 0), KNEE, 0.105, 0.075, trousers)
	_ball(thigh, KNEE, Vector3(0.15, 0.15, 0.15), trousers)
	var shin := MeshKit.new()
	_tube(shin, Vector3.ZERO, Vector3(0, -0.3, 0), 0.074, 0.06, trousers)
	var boots := Paints.plain(Color(0.16, 0.11, 0.09))
	_tube(shin, Vector3(0, -0.21, 0), Vector3(0, -0.36, 0), 0.077, 0.068, boots)
	var foot := MeshKit.new()
	_ball(foot, Vector3(0, -0.005, 0.005), Vector3(0.138, 0.14, 0.15), boots)
	_ball(foot, Vector3(0, -0.025, -0.05), Vector3(0.145, 0.11, 0.27), boots)
	foot.box(Vector3(0, -0.055, -0.045), Vector3(0.115, 0.05, 0.22), dark)
	var upper := MeshKit.new()
	_ball(upper, Vector3(0, -0.01, 0), Vector3(0.17, 0.18, 0.17), coat)
	_tube(upper, Vector3.ZERO, Vector3(0, ELBOW, 0), 0.08, 0.063, coat)
	_ball(upper, Vector3(0, ELBOW, 0), Vector3(0.126, 0.126, 0.126), coat)
	var arm := upper.build()
	var leg := thigh.build()
	var lower := shin.build()
	var shoe := foot.build()
	var left := _forearm(look, true)
	var right := _forearm(look, not alive)
	return [trunk.build(), head.build(), arm, arm, left, right, _hand(look, "crowbar") if alive else null, leg, leg, lower, lower, shoe, shoe]


static func _forearm(look: Dictionary, with_hand: bool) -> Mesh:
	var arm := MeshKit.new()
	var coat := Paints.plain(look.coat)
	_tube(arm, Vector3.ZERO, Vector3(0, -0.22, 0), 0.063, 0.052, coat)
	_tube(arm, Vector3(0, -0.2, 0), Vector3(0, -0.24, 0), 0.057, 0.057, Paints.plain(look.coat.darkened(0.3)))
	if with_hand:
		_fist(arm, look, WRIST)
		for i in 4: # fingers
			arm.box(Vector3(0, -0.36 - i % 2 * 0.008, -0.03 + i * 0.02), Vector3(0.022, 0.07, 0.016), Paints.plain(look.get("wool", look.get("skin", Color(0.5, 0.56, 0.5)))))
	return arm.build()


static func _fist(kit: MeshKit, look: Dictionary, wrist: Vector3) -> void:
	var hand := Paints.plain(look.get("wool", look.get("skin", Color(0.5, 0.56, 0.5))))
	_ball(kit, wrist + Vector3(0, -0.06, 0), Vector3(0.085, 0.12, 0.1), hand)
	kit.box(wrist + Vector3(0, -0.06, -0.055), Vector3(0.024, 0.06, 0.024), hand, Basis(Vector3.RIGHT, 0.6))


## The right hand of a survivor, with what is held in it
static func _hand(look: Dictionary, weapon: String) -> Mesh:
	var arm := MeshKit.new()
	_fist(arm, look, Vector3.ZERO)
	var iron := Paints.plain(Color(0.33, 0.36, 0.4), 0.35)
	var wood := Paints.plain(Color(0.5, 0.36, 0.22))
	match weapon:
		"crowbar":
			arm.box(Vector3(0, -0.07, -0.3), Vector3(0.035, 0.035, 0.75), iron)
			arm.box(Vector3(0, -0.13, -0.66), Vector3(0.035, 0.14, 0.035), iron)
		"axe":
			arm.box(Vector3(0, -0.07, -0.3), Vector3(0.04, 0.045, 0.85), wood)
			arm.box(Vector3(0, -0.15, -0.64), Vector3(0.04, 0.2, 0.13), iron)
			arm.box(Vector3(0, -0.26, -0.64), Vector3(0.025, 0.06, 0.18), Paints.plain(Color(0.7, 0.73, 0.77), 0.25))
		"pick":
			arm.box(Vector3(0, -0.07, -0.3), Vector3(0.045, 0.045, 0.9), wood)
			for side: float in [-1.0, 1.0]:
				arm.box(Vector3(0, -0.07 + side * 0.14, -0.7 + 0.02), Vector3(0.05, 0.26, 0.055), iron, Basis(Vector3.RIGHT, side * 0.2))
				arm.box(Vector3(0, -0.07 + side * 0.31, -0.63), Vector3(0.03, 0.14, 0.035), iron, Basis(Vector3.RIGHT, side * 0.4))
		"spear":
			arm.box(Vector3(0, -0.07, -0.45), Vector3(0.035, 0.035, 1.9), wood)
			arm.box(Vector3(0, -0.07, -1.48), Vector3(0.025, 0.06, 0.2), iron)
			arm.box(Vector3(0, -0.07, -1.36), Vector3(0.05, 0.05, 0.08), Paints.plain(Color(0.6, 0.55, 0.45)))
		"torch":
			arm.box(Vector3(0, -0.07, -0.18), Vector3(0.04, 0.04, 0.6), wood)
			_ball(arm, Vector3(0, -0.07, -0.5), Vector3(0.1, 0.1, 0.16), Paints.plain(Color(0.25, 0.2, 0.16)))
			_ball(arm, Vector3(0, -0.02, -0.56), Vector3(0.16, 0.2, 0.24), Paints.glow(Color(1.0, 0.5, 0.12), 2.4))
			_ball(arm, Vector3(0, 0.05, -0.58), Vector3(0.09, 0.2, 0.13), Paints.glow(Color(1.0, 0.78, 0.35), 3.0))
		"bow": # across the arm, so that it stands upright when the arm is raised
			for side: float in [-1.0, 1.0]:
				for i in 4:
					var turn := Basis(Vector3.RIGHT, -side * (0.1 + i * 0.17))
					arm.box(Vector3(0, -0.08 + [0.005, 0.035, 0.09, 0.165][i], side * [0.08, 0.23, 0.37, 0.49][i]), Vector3(0.035 - i * 0.004, 0.035 - i * 0.004, 0.17), wood, turn)
			arm.box(Vector3(0, 0.12, 0), Vector3(0.006, 0.006, 1.08), Paints.plain(Color(0.9, 0.88, 0.8)))
		"pistol": # along the arm, so that it points ahead when the arm is raised
			var black := Paints.plain(Color(0.09, 0.09, 0.1), 0.4)
			arm.box(Vector3(0, -0.21, -0.02), Vector3(0.04, 0.22, 0.06), black)
			arm.box(Vector3(0, -0.11, 0.05), Vector3(0.036, 0.06, 0.12), black)
	return arm.build()


## Another weapon in the right hand
func hold(weapon: String) -> void:
	var name_of := "hand " + weapon
	if not _meshes.has(name_of):
		_meshes[name_of] = _hand(SURVIVOR, weapon)
	_parts[Moves.HAND_R].mesh = _meshes[name_of]


## A blow that lands after so many seconds, as the rules say
func strike(lands: float) -> void:
	_play("Zombie_Scratch" if _dead else "Sword_Regular_A", lands / (CLAW_HITS if _dead else SWING_HITS))


func aim() -> void:
	_aim = 0.7


func push() -> void:
	_push = PUSH


## Falls over or gets up. reaching: arms towards whoever it wants
func pose(fallen: bool, reaching: float, delta: float) -> void:
	_reach = move_toward(_reach, reaching, delta * 5.0)
	if fallen != _lying:
		_lying = fallen
		_fall = 0.0
		_top = ""
	if _fall >= 1.3:
		return
	_fall += delta / (FALLS if fallen else RISES)
	var done := minf(_fall, 1.0)
	var moves := Moves.all()
	var move := "Death01" if fallen and not asleep else "LayToIdle"
	var frame := 0 if asleep and fallen else int(lerpf(0.12, 0.999, done) * moves.frames(move))
	var soft := 1.0 - exp(-22.0 * delta)
	var from: Array[Quaternion] = moves.turns[move]
	for part: int in Moves.PARTS:
		_turns[part] = _turns[part].slerp(from[frame * Moves.PARTS + part], soft)
	var hips: Vector3 = moves.hips[move][frame]
	if not fallen or asleep:
		hips.z += (LIES - 0.19) * (1.0 if fallen else 1.0 - done)
	hips.y += LIFT * (done if fallen else 1.0 - done)
	_hips = _hips.lerp(hips, soft)
	_place()


## Work that takes the whole body, and how far it is. "" for none
func busy(move: String, share := 0.0) -> void:
	_busy = move
	_busy_at = clampf(share, 0.0, 0.999)


## Someone struck it.
func flinch() -> void:
	_play("Hit_Chest", 0.35)


func eat() -> void:
	_play("Consume", 1.1)


## A blow at a tree or a thing, that lands after so many seconds
func chop(lands: float) -> void:
	_play("TreeChopping_Loop", lands / CHOP_HITS)


func _play(move: String, seconds: float) -> void:
	_top = move
	_top_at = 0.0
	_top_rate = Moves.all().seconds(move) / seconds


func _move_for(speed: float, crouching: bool, on_floor: bool) -> String:
	if _dead:
		return "Zombie_Idle_Loop" if speed < 0.15 else ("Zombie_Walk_Fwd_Loop" if speed < 1.7 else "Zombie_Run")
	if not on_floor:
		return "Jump_Loop"
	if crouching:
		return "Crouch_Idle_Loop" if speed < 0.15 else "Crouch_Fwd_Loop"
	if speed < 0.15:
		return "Idle_Loop"
	return "Walk_Loop" if speed < 1.9 else ("Brisk" if speed < 4.4 else "Jog_Fwd_Loop")


## speed in meters per second
func animate(speed: float, crouching: bool, on_floor: bool, delta: float) -> void:
	if _lying or _fall < 1.0:
		if speed < 0.5 or _lying:
			return
		_fall = 1.3 # no time to get up slowly
	_waited += delta
	if _dead and _skipped < 3 and _is_far():
		_skipped += 1
		return
	delta = _waited
	_waited = 0.0
	_skipped = 0
	var moves := Moves.all()
	var move := _move_for(speed, crouching, on_floor)
	var stride: float = moves.strides[move]
	_way = fposmod(_way + (speed * delta / (stride * scale.y) if stride > 0.1 else delta / moves.seconds(move)), 1.0)
	var frame := int(_way * moves.frames(move))
	if _busy != "":
		move = _busy
		frame = int(_busy_at * moves.frames(move))
	elif _top != "" and speed < 0.3 and not crouching: # standing still, the legs take part as well
		move = _top
		frame = mini(int(_top_at * Moves.RATE), moves.frames(move) - 1)
	var from: Array[Quaternion] = moves.turns[move]
	var first := frame * Moves.PARTS
	var soft := 1.0 - exp(-22.0 * delta) # goes over from one move to the next
	_hips = _hips.lerp(moves.hips[move][frame], soft)
	for part in range(Moves.THIGH_L, Moves.PARTS):
		_turns[part] = _turns[part].slerp(from[first + part], soft)

	if _top != "" and _busy == "":
		_top_at += delta * _top_rate
		if _top_at >= moves.seconds(_top):
			_top = ""
		else:
			from = moves.turns[_top]
			first = int(_top_at * Moves.RATE) * Moves.PARTS
			soft = 1.0 - exp(-40.0 * delta)
	_push = maxf(0.0, _push - delta)
	_aim = maxf(0.0, _aim - delta)
	if _top == "" and _busy == "" and _aim > 0.0:
		from = moves.turns["Pistol_Idle_Loop"]
		first = 0
	for part in Moves.THIGH_L:
		_turns[part] = _turns[part].slerp(from[first + part], soft)
	if _top == "" and _busy == "" and (_reach > 0.0 or _push > 0.0):
		_stretch(delta)
	_place()


## Both arms out in front: the dead towards someone, the living for a shove
func _stretch(delta: float) -> void:
	var out := sin(_push / PUSH * PI) if _push > 0.0 else _reach
	var soft := 1.0 - exp(-22.0 * delta)
	for side in 2:
		var sway := 0.12 * sin(_way * TAU + side * 2.0) if _dead else 0.0
		var upper := _turns[Moves.CHEST] * Quaternion(Vector3.RIGHT, (1.3 + side * 0.12 + sway) if _dead else 0.7 + out * 0.85)
		var lower := upper * Quaternion(Vector3.RIGHT, (0.3 - side * 0.14) if _dead else 1.3 * (1.0 - out))
		var much := soft * (_reach if _dead else 1.0)
		_turns[Moves.ARM_L + side] = _turns[Moves.ARM_L + side].slerp(upper, much)
		_turns[Moves.FOREARM_L + side] = _turns[Moves.FOREARM_L + side].slerp(lower, much)


func _is_far() -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera != null and camera.global_position.distance_squared_to(global_position) > FAR * FAR


## Each part begins where the one before it ends.
func _place() -> void:
	var middle := HIPS + _hips
	var chest := Basis(_turns[Moves.CHEST])
	var trunk := middle - chest * HIPS
	_parts[Moves.CHEST].transform = Transform3D(chest, trunk)
	var head := Basis(_turns[Moves.HEAD])
	_parts[Moves.HEAD].transform = Transform3D(head, trunk + chest * NECK - head * NECK)
	for side in 2:
		var x := -1.0 if side == 0 else 1.0
		var at := trunk + chest * Vector3(SHOULDER.x * x, SHOULDER.y, 0)
		_parts[Moves.ARM_L + side].transform = Transform3D(Basis(_turns[Moves.ARM_L + side]), at)
		at += _turns[Moves.ARM_L + side] * Vector3(0, ELBOW, 0)
		_parts[Moves.FOREARM_L + side].transform = Transform3D(Basis(_turns[Moves.FOREARM_L + side]), at)
		if side == 1 and not _dead:
			_parts[Moves.HAND_R].transform = Transform3D(Basis(_turns[Moves.HAND_R]), at + _turns[Moves.FOREARM_R] * WRIST)
		at = middle + HIP + Vector3(HIP_SIDE * x, 0, 0)
		_parts[Moves.THIGH_L + side].transform = Transform3D(Basis(_turns[Moves.THIGH_L + side]), at)
		at += _turns[Moves.THIGH_L + side] * KNEE
		_parts[Moves.SHIN_L + side].transform = Transform3D(Basis(_turns[Moves.SHIN_L + side]), at)
		at += _turns[Moves.SHIN_L + side] * ANKLE
		_parts[Moves.FOOT_L + side].transform = Transform3D(Basis(_turns[Moves.FOOT_L + side]), at)


## For pictures: one moment of a move, for the whole body
func show_moment(move: String, share: float) -> void:
	var moves := Moves.all()
	var frame := mini(int(share * moves.frames(move)), moves.frames(move) - 1)
	_turns.assign(moves.turns[move].slice(frame * Moves.PARTS, (frame + 1) * Moves.PARTS))
	_hips = moves.hips[move][frame]
	_place()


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
