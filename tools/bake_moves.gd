extends SceneTree
## Reads the moves the game uses from the Universal Animation Library 1 and 2
## (Standard, the _RM.glb files, in packs/) and saves them in assets/moves.res.
## godot --headless --path . -s res://tools/bake_moves.gd

const FILES := {
	"UAL1_Standard_RM": ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Sprint_Loop", "Crouch_Idle_Loop", "Crouch_Fwd_Loop", "Jump_Loop", "Pistol_Idle_Loop", "Pistol_Shoot", "Death01", "Sword_Attack", "Push_Loop", "Hit_Chest", "Fixing_Kneeling", "Interact", "PickUp_Table", "Driving_Loop"],
	"UAL2_Standard_RM": ["Zombie_Idle_Loop", "Zombie_Walk_Fwd_Loop", "Zombie_Scratch", "Sword_Regular_A", "Sword_Regular_B", "TreeChopping_Loop", "Hit_Knockback", "LayToIdle", "Farm_PlantSeed", "Farm_Harvest", "Consume", "ClimbUp_1m", "Chest_Open"],
}
const BONES := ["spine_02", "Head", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_r", "thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r"]


func _initialize() -> void:
	var out := Moves.new()
	for file: String in FILES:
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		doc.append_from_file(ProjectSettings.globalize_path("res://packs/%s.glb" % file), state)
		var scene := doc.generate_scene(state, 60.0)
		root.add_child(scene)
		var skeleton: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
		var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
		for move: String in FILES[file]:
			_bake(out, skeleton, player, move)
		scene.free()
	# Between walking and running, and the dead when they run after someone
	_mix(out, "Brisk", "Walk_Loop", "Jog_Fwd_Loop", 0.5, 0.5)
	_mix(out, "Zombie_Run", "Zombie_Walk_Fwd_Loop", "Jog_Fwd_Loop", 0.25, 0.6)
	for move: String in out.hips:
		_to_our_size(out, move)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets"))
	print("saved: ", ResourceSaver.save(out, "res://assets/moves.res", ResourceSaver.FLAG_COMPRESS))
	quit()


## The skeleton itself only works this out in a running game.
func _where(skeleton: Skeleton3D, bone: int) -> Transform3D:
	var at := skeleton.get_bone_pose(bone)
	var parent := skeleton.get_bone_parent(bone)
	return _where(skeleton, parent) * at if parent >= 0 else at


## A new move from two, step by step. top, legs: how much of the second
func _mix(out: Moves, name: String, one: String, two: String, top: float, legs: float) -> void:
	var count := int((out.frames(one) + out.frames(two)) / 2.0)
	var turns: Array[Quaternion] = []
	var hips := PackedVector3Array()
	for frame in count:
		var a := int(float(frame) / count * out.frames(one))
		var b := int(float(frame) / count * out.frames(two))
		for part: int in Moves.PARTS:
			turns.append(out.turns[one][a * Moves.PARTS + part].slerp(out.turns[two][b * Moves.PARTS + part], legs if part >= Moves.THIGH_L else top))
		hips.append(out.hips[one][a].lerp(out.hips[two][b], legs))
	out.turns[name] = turns
	out.hips[name] = hips
	out.strides[name] = lerpf(out.strides[one], out.strides[two], legs)


## Our legs are a little shorter. The hips move so that the feet are as high
## above the ground as theirs.
func _to_our_size(out: Moves, move: String) -> void:
	for frame in out.frames(move):
		var hip: Vector3 = out.hips[move][frame]
		var theirs := INF
		var ours := INF
		for side in 2:
			var turn := func(part: int) -> Quaternion: return out.turns[move][frame * Moves.PARTS + part + side]
			var ankle: Vector3 = hip + Vector3(0, 0.932, 0) + turn.call(Moves.THIGH_L) * Vector3(0, -0.4, 0) + turn.call(Moves.SHIN_L) * Vector3(0, -0.428, 0)
			var own: Vector3 = hip + Figure.HIPS + Figure.HIP + turn.call(Moves.THIGH_L) * Figure.KNEE + turn.call(Moves.SHIN_L) * Figure.ANKLE
			for z: float in [0.06, -0.17]:
				theirs = minf(theirs, (ankle + turn.call(Moves.FOOT_L) * Vector3(0, -0.104, z)).y)
				ours = minf(ours, (own + turn.call(Moves.FOOT_L) * Vector3(0, -Figure.SOLE, z)).y)
		if move not in ["Death01", "LayToIdle", "Hit_Knockback"]:
			hip.y += maxf(theirs, 0.0) - ours
		out.hips[move][frame] = hip


func _bake(out: Moves, skeleton: Skeleton3D, player: AnimationPlayer, move: String) -> void:
	var animation := player.get_animation(move)
	var count := maxi(1, int(round(animation.length * Moves.RATE)))
	var turns: Array[Quaternion] = []
	var hips := PackedVector3Array()
	var root_bone := skeleton.find_bone("root")
	var pelvis := skeleton.find_bone("pelvis")
	var first := Vector3.ZERO
	for frame in count + 1:
		var time := minf(frame / Moves.RATE, animation.length)
		skeleton.reset_bone_poses()
		for track in animation.get_track_count():
			var bone := skeleton.find_bone(animation.track_get_path(track).get_concatenated_subnames())
			if bone < 0:
				continue
			match animation.track_get_type(track):
				Animation.TYPE_POSITION_3D: skeleton.set_bone_pose_position(bone, animation.position_track_interpolate(track, time))
				Animation.TYPE_ROTATION_3D: skeleton.set_bone_pose_rotation(bone, animation.rotation_track_interpolate(track, time))
		var ground := _where(skeleton, root_bone)
		if frame == 0:
			first = ground.origin
		if frame == count:
			out.strides[move] = (ground.origin - first).length()
			break
		var from := (skeleton.get_bone_global_rest(root_bone) * ground.affine_inverse())
		for i in BONES.size():
			var bone := skeleton.find_bone(BONES[i])
			var turn := (from * _where(skeleton, bone)).basis.orthonormalized() * skeleton.get_bone_global_rest(bone).basis.orthonormalized().inverse()
			var way := turn.get_rotation_quaternion()
			way = Quaternion(-way.x, way.y, -way.z, way.w) # they look towards +z, we towards -z
			if i in [Moves.ARM_L, Moves.FOREARM_L]: # theirs stretch out sideways, ours hang down
				way *= Quaternion(Vector3.BACK, -PI / 2)
			elif i in [Moves.ARM_R, Moves.FOREARM_R, Moves.HAND_R]:
				way *= Quaternion(Vector3.BACK, PI / 2)
			turns.append(way.normalized())
		var at := (from * _where(skeleton, pelvis)).origin - skeleton.get_bone_global_rest(pelvis).origin
		hips.append(Vector3(-at.x, at.y, -at.z))
	out.turns[move] = turns
	out.hips[move] = hips
	if move == "Walk_Loop":
		print("tracks ", range(6).map(func(i: int) -> String: return str(animation.track_get_path(i))))
	print("%s: %d frames, %.2f m, hips %.2f to %.2f" % [move, count, out.strides[move], Array(hips).map(func(v: Vector3) -> float: return v.y).min(), Array(hips).map(func(v: Vector3) -> float: return v.y).max()])
