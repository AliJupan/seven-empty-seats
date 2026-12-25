class_name Spray
## What flies off where a blow lands: blood, chips of wood, or splinters of
## stone and snow.

const KINDS := { # color, how many, size, speed, how heavy
	"blood": [Color(0.24, 0.012, 0.01), 26, 0.022, 2.6, 9.0],
	"wood": [Color(0.62, 0.46, 0.28), 14, 0.035, 2.8, 9.0],
	"stone": [Color(0.4, 0.4, 0.4), 14, 0.026, 3.4, 10.0],
	"iron": [Color(1.0, 0.62, 0.2), 12, 0.012, 4.6, 9.0],
}

static var _shapes := {}


## way: where most of it flies
static func burst(near: Node3D, at: Vector3, way: Vector3, kind: String) -> void:
	if not near.is_inside_tree():
		return
	var rules: Array = KINDS[kind]
	if not _shapes.has(kind):
		var bit := BoxMesh.new()
		bit.size = Vector3(1.0, 0.45, 0.7) * rules[2] if kind != "blood" else Vector3.ONE * rules[2]
		bit.material = Paints.plain(rules[0], 0.35 if kind == "blood" else 0.9) if kind != "iron" else Paints.glow(rules[0], 3.0)
		_shapes[kind] = bit
	var spray := CPUParticles3D.new()
	spray.mesh = _shapes[kind]
	spray.amount = rules[1]
	spray.lifetime = 0.7
	spray.one_shot = true
	spray.explosiveness = 0.95
	spray.direction = way
	spray.spread = 42.0
	spray.gravity = Vector3.DOWN * rules[4]
	spray.initial_velocity_min = rules[3] * 0.3
	spray.initial_velocity_max = rules[3]
	spray.angular_velocity_max = 500.0
	spray.particle_flag_rotate_y = kind != "blood"
	spray.scale_amount_min = 0.35
	spray.scale_amount_max = 1.2
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.finished.connect(spray.queue_free)
	Sounds._home(near).add_child(spray)
	spray.global_position = at
	spray.emitting = true
