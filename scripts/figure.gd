class_name Figure
extends Node3D
## A person: a realistic body (see Body) that follows the turns in Moves.

var _body: Body
var _bones: Skeleton3D
var _held := MeshInstance3D.new() # what is in the right hand
var _left := MeshInstance3D.new() # and in the left one
var _weapon := ""
var _in_left := ""
var _slide := 0.0 # meters that a tool is held further up
var _pack: MeshInstance3D # on the back
var _whole := MeshInstance3D.new() # the body of the dead, with its clothes
var _worn := {} # warm and heavy pieces the survivor put on -> MeshInstance3D
var _parts := {} # the same for their body and first clothes
var _pack_back := 0.0 # meters further from the back, over thick clothes
var _turns: Array[Quaternion] = []
var _hips := Vector3.ZERO
var _dead := false
var _way := 0.0 # how much of the step is done, 0 to 1
var _waited := 0.0 # seconds since the parts last moved
var _skipped := 0
var _top := "" # a move of the upper body only
var _top_at := 0.0 # seconds
var _top_rate := 1.0
var _stall := 0.0 # seconds a blow is stuck
var _blows := 0 # one after another
var _since_blow := 9.0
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
const _GRIPPING := ["", "Cleave", "Chop", "Sweep_A", "Sweep_B", "Thrust"] # moves with both hands on the tool
const PALM := Vector3(0, -0.02, 0) # from the wrist, for the moves
const FIST := Vector3(-0.027, -0.081, 0) # from the wrist to where a handle lies in the right hand
const SHAFT := Vector3(0, -0.07, 0) # and where handles are drawn
const SHOULDER := Vector3(0.24, 1.4, 0)
const ELBOW := -0.3 # from the shoulder
const WRIST := Vector3(0, -0.23, 0) # from the elbow
const NECK := Vector3(0, 1.47, 0)
const FALLS := 0.75 # seconds
const RISES := 0.85
const LIFT := 0.12 # so that the back lies on the ground and not in it
const LIES := 0.5 # meters behind the feet are the hips of someone who lies
const FAR := 30.0 # meters. The dead further away move in fewer pictures
const CLAW_HITS := 0.36 # share of the move after which it hits
const PUSH := 0.35
const SURVIVOR := {"body": "Survivor", "bag": true} # without a mesh: they consist of pieces (see Wear)
const DEAD: Array[Dictionary] = [
	{"body": "Male_Adult_07"},
	{"body": "Female_Adult_09"},
	{"body": "Male_Adult_07", "tint": Color(0.82, 0.74, 0.62)},
	{"body": "Female_Adult_12"},
	{"body": "Female_Adult_09", "tint": Color(0.7, 0.78, 0.86)},
]
const SORTS := {
	"runner": {"body": "Male_Adult_18"}, # rusty red
	"screamer": {"body": "Female_Adult_07"}, # almost white
	"old": {"body": "Old_Self", "pack": true},
	"climber": {"body": "Military_Male_05"}, # green
	"lurker": {"body": "Male_Adult_05"}, # frozen
	"brute": {"body": "Fire_Male_06"}, # a burnt firefighter
}

static var _meshes := {} # by name, so that a horde shares them


func _init(look: Dictionary = SURVIVOR) -> void:
	var tint: Color = look.get("tint", Color.WHITE)
	var id: String = look.body + tint.to_html()
	_body = Body.of(look.body)
	if not _meshes.has(id):
		_meshes[id] = _body.dressed(tint) if _body.mesh else null
	_dead = not look.has("bag")
	_bones = _body.bones()
	add_child(_bones)
	_whole.mesh = _meshes[id]
	_bones.add_child(_whole)
	_whole.skeleton = NodePath("..")
	if not _dead:
		add_child(_held)
		add_child(_left)
		hold("crowbar")
	if look.has("bag") or look.has("pack"):
		_pack = MeshInstance3D.new()
		_pack.mesh = _backpack(_dead)
		add_child(_pack)
	_way = randf() if _dead else 0.0
	_turns.assign(Moves.all().turns["Zombie_Idle_Loop" if _dead else "Idle_Loop"].slice(0, Moves.PARTS))
	_hips = Moves.all().hips["Zombie_Idle_Loop" if _dead else "Idle_Loop"][0]
	if not _dead:
		dress([])
	_place()


## Shows what is worn: pieces of Wear, and the army's backpack or the old one.
## lacks: those of Wear.BASICS that were taken off
func dress(pieces: Array[String], army := false, lacks: Array[String] = []) -> void:
	var parts := Wear.basics(lacks, pieces)
	var all := parts + pieces
	_put_on(_worn, pieces, all)
	_put_on(_parts, parts, all)
	_pack_back = 0.045 if "vest" in pieces else 0.022 if "jacket" in pieces or "coat" in pieces else 0.0
	if _pack:
		_pack.mesh = Shapes.ready("army pack", Wear.army_pack) if army else _backpack(_dead)
	_place()


func _put_on(on: Dictionary, pieces: Array[String], all: Array[String]) -> void:
	for piece: String in on.keys():
		if piece not in pieces:
			on[piece].queue_free()
			on.erase(piece)
	for piece in pieces:
		if not on.has(piece):
			var node := MeshInstance3D.new()
			_bones.add_child(node)
			node.skeleton = NodePath("..")
			on[piece] = node
		on[piece].mesh = Wear.shown(piece, all)


## Whether there is a backpack on the back
func carry_pack(on: bool) -> void:
	_pack.visible = on


static func _backpack(old: bool) -> Mesh:
	var id := "pack %s" % old
	if _meshes.has(id):
		return _meshes[id]
	var kit := MeshKit.new()
	var cloth := Paints.cloth(Color(0.2, 0.21, 0.17) if old else Color(0.33, 0.35, 0.25))
	var dark := Paints.cloth(Color(0.14, 0.13, 0.11))
	_soft(kit, Vector3(0, 1.2, 0.235), Vector3(0.31, 0.44, 0.2), cloth)
	_soft(kit, Vector3(0, 1.4, 0.23), Vector3(0.33, 0.13, 0.23), cloth) # the lid
	_soft(kit, Vector3(0, 1.12, 0.335), Vector3(0.22, 0.2, 0.09), cloth)
	for side: float in [-1.0, 1.0]:
		_soft(kit, Vector3(side * 0.18, 1.1, 0.23), Vector3(0.08, 0.2, 0.13), cloth)
		kit.box(Vector3(side * 0.085, 1.22, 0.345), Vector3(0.025, 0.4, 0.012), dark)
	_round(kit, Vector3(0, 0.95, 0.235), Vector3(0.065, 0.42, 0.065), Paints.cloth(Color(0.26, 0.3, 0.36)), Basis(Vector3.BACK, PI / 2)) # a sleeping mat
	_meshes[id] = kit.build()
	return _meshes[id]


## A box with round edges, as if stuffed
static func _soft(kit: MeshKit, middle: Vector3, size: Vector3, paint: Material) -> void:
	var round_ := minf(size.x, minf(size.y, size.z)) * 0.36
	var mesh := CapsuleMesh.new()
	mesh.radial_segments = 20
	mesh.rings = 5
	mesh.radius = 0.5
	mesh.height = 1.0 + 0.55
	# Four thick edges and a filling
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.add(mesh, Transform3D(Basis.from_scale(Vector3(round_ * 2, size.y / 1.55, round_ * 2)), middle + Vector3(x * (size.x / 2 - round_), 0, z * (size.z / 2 - round_))), paint)
	kit.box(middle, size - Vector3(round_ * 2, round_ * 0.75, 0.004), paint)
	kit.box(middle, size - Vector3(0.004, round_ * 0.75, round_ * 2), paint)


## What is held in the right hand
static func _hand(weapon: String) -> Mesh:
	var arm := MeshKit.new()
	tool_shape(arm, weapon)
	return arm.build()


static func tool_shape(arm: MeshKit, weapon: String) -> void:
	var iron := Paints.photo("iron", Color(0.3, 0.31, 0.33), 6.0, 0.3)
	var wood := Paints.photo("planks", Color(0.46, 0.33, 0.21), 2.5)
	match weapon:
		"pick":
			arm.round_box(Vector3(0, -0.07, -0.3), Vector3(0.034, 0.042, 0.9), 0.013, wood)
			for side: float in [-1.0, 1.0]:
				arm.box(Vector3(0, -0.07 + side * 0.14, -0.7 + 0.02), Vector3(0.05, 0.26, 0.055), iron, Basis(Vector3.RIGHT, side * 0.2))
				arm.box(Vector3(0, -0.07 + side * 0.31, -0.63), Vector3(0.03, 0.14, 0.035), iron, Basis(Vector3.RIGHT, side * 0.4))
		"spear":
			_club(arm, 0.5, -1.4, 0.0155, 0.0145, wood)
			arm.box(Vector3(0, -0.07, -1.48), Vector3(0.025, 0.06, 0.2), iron)
			arm.box(Vector3(0, -0.07, -1.36), Vector3(0.05, 0.05, 0.08), Paints.plain(Color(0.6, 0.55, 0.45)))
		"torch":
			_club(arm, 0.12, -0.48, 0.0155, 0.019, wood)
			_ball(arm, Vector3(0, -0.07, -0.5), Vector3(0.1, 0.1, 0.16), Paints.plain(Color(0.25, 0.2, 0.16)))
			_ball(arm, Vector3(0, -0.02, -0.56), Vector3(0.16, 0.2, 0.24), Paints.glow(Color(1.0, 0.5, 0.12), 2.4))
			_ball(arm, Vector3(0, 0.05, -0.58), Vector3(0.09, 0.2, 0.13), Paints.glow(Color(1.0, 0.78, 0.35), 3.0))
		"hammer":
			ItemShapes.hammer(arm)
		"knife":
			arm.round_box(Vector3(0, -0.07, 0.0), Vector3(0.024, 0.034, 0.13), 0.009, Paints.plain(Color(0.13, 0.09, 0.07), 0.5))
			arm.round_box(Vector3(0, -0.072, -0.072), Vector3(0.028, 0.044, 0.014), 0.004, iron)
			_blade(arm, 0.2, 0.036)
		"machete":
			arm.round_box(Vector3(0, -0.07, 0.01), Vector3(0.028, 0.038, 0.15), 0.01, Paints.plain(Color(0.1, 0.1, 0.09), 0.6))
			for z: float in [-0.03, 0.04]:
				arm.box(Vector3(0, -0.07, z), Vector3(0.031, 0.01, 0.01), iron)
			_blade(arm, 0.48, 0.062)
		"bat":
			var ash := Paints.photo("planks", Color(0.66, 0.5, 0.31), 1.5)
			_club(arm, 0.12, -0.28, 0.017, 0.021, ash)
			_club(arm, -0.26, -0.72, 0.021, 0.036, ash)
			_ball(arm, Vector3(0, -0.07, -0.72), Vector3(0.072, 0.072, 0.05), ash)
			_ball(arm, Vector3(0, -0.07, 0.13), Vector3(0.05, 0.05, 0.025), ash)
			_club(arm, 0.11, -0.16, 0.0195, 0.0215, Paints.cloth(Color(0.14, 0.13, 0.13)))
		"sledge":
			arm.round_box(Vector3(0, -0.07, -0.33), Vector3(0.034, 0.044, 0.92), 0.013, wood)
			arm.round_box(Vector3(0, -0.07, -0.76), Vector3(0.075, 0.2, 0.08), 0.012, iron)
			for side: float in [-1.0, 1.0]:
				arm.round_box(Vector3(0, -0.07 + side * 0.095, -0.76), Vector3(0.082, 0.026, 0.088), 0.008, Paints.plain(Color(0.42, 0.43, 0.45), 0.35))
		"bow": # across the arm, so that it stands upright when the arm is raised
			for side: float in [-1.0, 1.0]:
				for i in 4:
					var turn := Basis(Vector3.RIGHT, -side * (0.1 + i * 0.17))
					arm.box(Vector3(0, -0.08 + [0.005, 0.035, 0.09, 0.165][i], side * [0.08, 0.23, 0.37, 0.49][i]), Vector3(0.035 - i * 0.004, 0.035 - i * 0.004, 0.17), wood, turn)
			arm.box(Vector3(0, 0.12, 0), Vector3(0.006, 0.006, 1.08), Paints.plain(Color(0.9, 0.88, 0.8)))


## A round piece of a handle from one z to another, wider or narrower at the end
static func _club(arm: MeshKit, from: float, to: float, wide_from: float, wide_to: float, paint: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = wide_from
	mesh.top_radius = wide_to
	mesh.height = from - to
	mesh.radial_segments = 16
	mesh.rings = 1
	arm.add(mesh, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, -0.07, (from + to) / 2)), paint)


## From the hand along -z, with the edge down
static func _blade(arm: MeshKit, long: float, high: float) -> void:
	var steel := Paints.plain(Color(0.55, 0.57, 0.6), 0.25)
	# Outline of the side, from the handle along the back to the tip and home along the edge
	var line: Array[Vector2] = [Vector2(0, 0.45), Vector2(0.72, 0.5), Vector2(0.9, 0.32), Vector2(1.0, 0.0), Vector2(0.93, -0.36), Vector2(0.8, -0.5), Vector2(0.06, -0.5), Vector2(0, -0.35)]
	var out := [PackedVector3Array(), PackedVector3Array()]
	for side: float in [-1.0, 1.0]:
		for i in line.size():
			for at: Vector2 in ([Vector2(0.5, 0.1), line[i], line[(i + 1) % line.size()]] if side > 0 else [Vector2(0.5, 0.1), line[(i + 1) % line.size()], line[i]]):
				out[1].append(Vector3(side, -0.35 if at.y < -0.3 else 0.1, 0).normalized())
				out[0].append(Vector3(side * (0.0035 if at.y > -0.2 else 0.0004), -0.07 + at.y * high, -0.075 - at.x * long))
	arm._append(out, Transform3D(), steel)


## Another weapon in the right hand
func hold(weapon: String) -> void:
	var name_of := "hand " + weapon
	if not _meshes.has(name_of):
		_meshes[name_of] = Models.of(weapon) if weapon in ["crowbar", "axe", "pistol"] else _hand(weapon)
	_held.mesh = _meshes[name_of]
	_weapon = weapon
	_slide = 0.0
	if Blows.CARRY.get(weapon, "") == "heavy": # the handle goes on behind the right hand, for the left one
		_slide = 0.33 - _held.mesh.get_aabb().end.z


## Something in the left hand, or ""
func hold_left(what: String) -> void:
	if what == _in_left:
		return
	_in_left = what
	if what != "" and not _meshes.has("hand " + what):
		_meshes["hand " + what] = _hand(what)
	_left.mesh = _meshes["hand " + what] if what != "" else null


## A blow that lands after so many seconds, as the rules say. with: what is in
## the hand
func strike(lands: float, with := "crowbar") -> void:
	if _dead:
		_play("Zombie_Scratch", lands / CLAW_HITS)
		return
	_blows = _blows + 1 if _since_blow < 1.4 else 0
	_since_blow = 0.0
	_swing(Blows.with(with, _blows), lands)


func _swing(move: String, lands: float) -> void:
	_top = move
	_top_at = 0.0
	_top_rate = Blows.POSES[move].hits / lands


## The tool meets something and stops for a moment.
func jolt() -> void:
	_stall = 0.07


func aim() -> void:
	_aim = 0.7


func push() -> void:
	_top = ""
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
	_swing("Chop", lands)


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
		_stall -= delta
		if _stall <= 0.0:
			_top_at += delta * _top_rate
		if _top_at >= moves.seconds(_top):
			_top = ""
		else:
			from = moves.turns[_top]
			first = int(_top_at * Moves.RATE) * Moves.PARTS
			soft = 1.0 - exp(-(55.0 if not _dead else 40.0) * delta)
	_since_blow += delta
	_push = maxf(0.0, _push - delta)
	_aim = maxf(0.0, _aim - delta)
	if _top == "" and _busy == "" and _aim > 0.0:
		from = moves.turns["Pistol_Idle_Loop"]
		first = 0
	var carries := _carried()
	# On the move, a tool is carried low and points ahead
	var tool_low := 0.0 if _dead or _top != "" or _busy != "" or _aim > 0.0 or _weapon in ["torch", "bow"] else 0.6 * clampf(speed / 3.0, 0.0, 1.0)
	for part in Moves.THIGH_L:
		if part not in carries:
			var goal := from[first + part]
			if part == Moves.FOREARM_R and tool_low > 0.0:
				goal = goal.slerp(from[first + Moves.ARM_R], tool_low)
			_turns[part] = _turns[part].slerp(goal, soft)
	if _top == "" and _busy == "" and (_reach > 0.0 or _push > 0.0):
		_stretch(delta)
	elif not carries.is_empty():
		_carry(carries, 1.0 - exp(-18.0 * delta))
	if not _dead and _top == "" and _busy == "" and _aim <= 0.0 and _push <= 0.0 and not Blows.CARRY.has(_weapon):
		_turns[Moves.HAND_R] = Blows.wrist(_turns[Moves.FOREARM_R], _turns[Moves.CHEST], _weapon, clampf(speed / 3.0, 0.0, 1.0))
	_place()


## The parts that hold something in a way of their own, whatever the rest does:
## both arms for a long tool or a drawn bow, the left one for a torch
func _carried() -> Array:
	if _dead or _busy != "" or _push > 0.0:
		return []
	if _top == "" and Blows.CARRY.has(_weapon) and (_weapon != "bow" or _aim > 0.0):
		return [Moves.ARM_L, Moves.FOREARM_L, Moves.ARM_R, Moves.FOREARM_R, Moves.HAND_R]
	return [Moves.ARM_L, Moves.FOREARM_L] if _in_left != "" else []


func _carry(parts: Array, soft: float) -> void:
	var how: String = Blows.CARRY[_weapon] if parts.size() == 5 else "torch"
	var sway := Vector3(0, sin(_way * TAU * 2.0) * 0.012, 0)
	var turns := Blows.held(_body.joints, _turns[Moves.CHEST], how, sway)
	for i in parts.size():
		_turns[parts[i]] = _turns[parts[i]].slerp(turns[i], soft)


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
	var at := _body.joints
	var chest := _turns[Moves.CHEST]
	var thighs := _turns[Moves.THIGH_L].slerp(_turns[Moves.THIGH_R], 0.5)
	var pelvis := chest.slerp(thighs, 0.45)
	var middle := at[Body.PELVIS] + _hips
	middle.y += _lowest(HIP, KNEE, ANKLE, SOLE, HIPS.y) - _lowest(
		(at[Body.THIGH_R] - at[Body.PELVIS]) * Vector3(0, 1, 1), at[Body.SHIN_R] - at[Body.THIGH_R], at[Body.FOOT_R] - at[Body.SHIN_R], at[Body.FOOT_R].y, at[Body.PELVIS].y)
	_put(Body.PELVIS, pelvis, middle)
	var spot := middle + pelvis * (at[Body.SPINE] - at[Body.PELVIS])
	var waist := pelvis.slerp(chest, 0.5)
	_put(Body.SPINE, waist, spot)
	spot += waist * (at[Body.CHEST] - at[Body.SPINE])
	_put(Body.CHEST, chest, spot)
	var trunk := spot - chest * at[Body.CHEST]
	if _pack:
		_pack.transform = Transform3D(Basis(chest), trunk + chest * Vector3(0, 0, _pack_back))
	var head := _turns[Moves.HEAD]
	var neck := chest.slerp(head, 0.5)
	spot = trunk + chest * at[Body.NECK]
	_put(Body.NECK, neck, spot)
	_put(Body.HEAD, head, spot + neck * (at[Body.HEAD] - at[Body.NECK]))
	for side: int in [1, 0]: # the left hand may hold on to what is in the right one
		var arm := _turns[Moves.ARM_L + side]
		var forearm := _turns[Moves.FOREARM_L + side]
		var hand := _turns[Moves.HAND_R] if side == 1 and not _dead else forearm
		if side == 0 and _both_hands():
			var tool := -_held.transform.basis.z
			var shaft := _held.transform * (SHAFT + Vector3(0, 0, -float(Blows.HOLDS[Blows.CARRY[_weapon]].grip) - _slide))
			hand = Blows.grasp(forearm, tool)
			for i in 3: # the arm and the hand depend on each other
				var goal := shaft - hand * (FIST * Vector3(-1, 1, 1)) - (trunk + chest * at[Body.CHEST]) + PALM
				var turns := Blows.arm(at, Body.ARM_L, chest, goal, Vector3(-0.7, -0.75, 0.3))
				arm = turns[0]
				forearm = turns[1]
				hand = Blows.grasp(forearm, tool)
		spot = trunk + chest * at[Body.ARM_L + side]
		_put(Body.ARM_L + side, arm, spot)
		spot += arm * (at[Body.FOREARM_L + side] - at[Body.ARM_L + side])
		_put(Body.FOREARM_L + side, forearm, spot)
		spot += forearm * (at[Body.HAND_L + side] - at[Body.FOREARM_L + side])
		if side == 1 and not _dead:
			_held.transform = Transform3D(Basis(hand), spot + hand * (FIST - SHAFT + Vector3(0, 0, _slide)))
		elif side == 0 and _in_left != "":
			hand = Blows.grasp(forearm, chest * Vector3(-0.25, 1.0, -0.3).normalized())
			_left.transform = Transform3D(Basis(hand), spot + hand * (FIST * Vector3(-1, 1, 1) - SHAFT))
		_put(Body.HAND_L + side, hand, spot)
	for side in 2:
		var thigh := _turns[Moves.THIGH_L + side]
		var shin := _turns[Moves.SHIN_L + side]
		spot = middle + (at[Body.THIGH_L + side] - at[Body.PELVIS])
		_put(Body.THIGH_L + side, thigh, spot)
		spot += thigh * (at[Body.SHIN_L + side] - at[Body.THIGH_L + side])
		_put(Body.SHIN_L + side, shin, spot)
		spot += shin * (at[Body.FOOT_L + side] - at[Body.SHIN_L + side])
		_put(Body.FOOT_L + side, _turns[Moves.FOOT_L + side], spot)


func _both_hands() -> bool:
	return not _dead and _busy == "" and _push <= 0.0 and Blows.HOLDS.get(Blows.CARRY.get(_weapon, ""), {}).has("grip") and _top in _GRIPPING


func _put(bone: int, turn: Quaternion, at: Vector3) -> void:
	_bones.set_bone_pose_rotation(bone, turn)
	_bones.set_bone_pose_position(bone, at)


## The height of the lower foot with legs of these lengths. The moves are made
## for others than these bodies have.
func _lowest(hip: Vector3, knee: Vector3, ankle: Vector3, sole: float, high: float) -> float:
	var low := INF
	for side in 2:
		var foot := _turns[Moves.FOOT_L + side]
		var y := high + hip.y + (_turns[Moves.THIGH_L + side] * knee).y + (_turns[Moves.SHIN_L + side] * ankle).y
		low = minf(low, y + minf((foot * Vector3(0, -sole, 0.06)).y, (foot * Vector3(0, -sole, -0.17)).y))
	return low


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
