class_name Body
extends Resource
## The shape of a realistic person, made by tools/bake_people.gd from the
## Microsoft Rocketbox avatars (MIT). They stand upright with hanging arms and
## look towards -z. No bone is turned, so a turn from Moves is all it needs.

enum {PELVIS, SPINE, CHEST, NECK, HEAD, ARM_L, ARM_R, FOREARM_L, FOREARM_R, HAND_L, HAND_R, THIGH_L, THIGH_R, SHIN_L, SHIN_R, FOOT_L, FOOT_R, BONES}

@export var mesh: ArrayMesh
@export var joints := PackedVector3Array() # where each bone begins
@export var paints: PackedStringArray # of each surface: body, head, opacity or helmet
@export var eyes := PackedVector3Array() # of animals
@export var file := "" # the textures begin with this

static var _all := {}


static func of(what: String) -> Body:
	if not _all.has(what):
		_all[what] = load("res://assets/people/%s.res" % what)
	return _all[what]


## The mesh with its materials. tint: a color over the clothes and skin
func dressed(tint := Color.WHITE) -> ArrayMesh:
	var out: ArrayMesh = mesh.duplicate()
	for i in paints.size():
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = load("res://assets/people/%s_%s_color.res" % [file, paints[i]])
		paint.albedo_color = tint
		paint.roughness = 0.62 if paints[i] == "head" else 0.86
		paint.metallic_specular = 0.35
		var bumps := "res://assets/people/%s_%s_normal.res" % [file, paints[i]]
		if ResourceLoader.exists(bumps):
			paint.normal_enabled = true
			paint.normal_texture = load(bumps)
		if paints[i] == "opacity": # hair and lashes
			paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			paint.alpha_scissor_threshold = 0.35
			paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		out.surface_set_material(i, paint)
	return out


## A skeleton without a tree of bones: each is placed on its own.
func bones() -> Skeleton3D:
	var out := Skeleton3D.new()
	for i in joints.size():
		out.add_bone(str(i))
		out.set_bone_rest(i, Transform3D(Basis(), joints[i]))
		out.set_bone_pose_position(i, joints[i])
	return out
