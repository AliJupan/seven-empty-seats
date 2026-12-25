class_name Landmarks
## The rare places in the wild that are worth a journey: a crashed
## helicopter, an army camp and a field hospital.

const NAMES := {"helicopter": "a crashed helicopter", "army": "an army camp", "hospital": "a field hospital"}
const SIGNS := {"helicopter": "Helicopter", "army": "Army camp", "hospital": "Field hospital"}
const COLORS := {"helicopter": Color(1.0, 0.5, 0.3), "army": Color(0.65, 0.8, 0.35), "hospital": Color(1.0, 0.4, 0.45)}


static func name_of(what: String) -> String:
	return NAMES.get(what, BigPlaces.NAMES.get(what, ""))


static func sign_of(what: String) -> String:
	return SIGNS.get(what, BigPlaces.SIGNS.get(what, ""))


static func color_of(what: String) -> Color:
	return COLORS.get(what, BigPlaces.COLORS.get(what, Color.WHITE))


static func build(place: TownBuilder, what: Dictionary) -> Node3D:
	var body := StaticBody3D.new()
	body.transform = Transform3D(Basis(Vector3.UP, what.turn), Vector3(what.at.x, 0, what.at.y))
	place.add_child(body)
	var kit := MeshKit.new()
	match what.kind:
		"helicopter": _helicopter(place, body, kit, what)
		"army": _army(place, body, kit, what)
		"hospital": _hospital(place, body, kit, what)
		_: BigPlaces.build(place, body, kit, what)
	kit.place_in(body)
	return body


static func _spot(place: TownBuilder, body: Node3D, kind: String, at: Vector3, what: Dictionary, which := 0) -> void:
	var spot := SearchSpot.new(kind, int(what.seed) + which)
	spot.position = at
	body.add_child(spot)
	place.spots.append(spot)


static func _helicopter(place: TownBuilder, body: Node3D, kit: MeshKit, what: Dictionary) -> void:
	var tilt := Basis(Vector3.BACK, 0.22) * Basis(Vector3.RIGHT, -0.08)
	var up := Vector3(0, 0.95, 0)
	Wreck.build(body, kit, up, tilt)
	MeshKit.solid(body, up, Vector3(2.0, 1.9, 4.0))
	MeshKit.solid(body, Vector3(1.0, 1.0, 4.2), Vector3(0.7, 2.0, 4.4), Basis(Vector3.UP, 0.25))
	_spot(place, body, "crash", Vector3(1.4, 0.8, 0.1), what)
	_smoke(body, up + Vector3(0, 0.9, 1.2))


## Seen from far away, so that one can find the place
static func _smoke(body: Node3D, at: Vector3, thick := Color(0.07, 0.07, 0.08, 0.95), thin := Color(0.3, 0.31, 0.34, 0.0)) -> StandardMaterial3D:
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(1, 1, 1, 0)])
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = soft
	paint.vertex_color_use_as_albedo = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.disable_fog = true # or it would be gone after a hundred meters
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var puff := QuadMesh.new()
	puff.size = Vector2(3.2, 3.2)
	puff.material = paint
	var smoke := CPUParticles3D.new()
	smoke.mesh = puff
	smoke.amount = 46
	smoke.lifetime = 15.0
	smoke.preprocess = 15.5 # all puffs have begun, or the late ones are a black spot
	smoke.direction = Vector3(0.25, 1, 0.1)
	smoke.spread = 5.0
	smoke.gravity = Vector3(0.12, 0.05, 0.04)
	smoke.initial_velocity_min = 2.8
	smoke.initial_velocity_max = 3.6
	var grow := Curve.new()
	grow.max_value = 4.0
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 3.6))
	smoke.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.colors = PackedColorArray([thick, thin])
	smoke.color_ramp = fade
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.custom_aabb = AABB(Vector3(-25, -2, -25), Vector3(70, 75, 60))
	smoke.position = at
	body.add_child(smoke)
	return paint


const ARMY := Color(0.27, 0.3, 0.19)
const WHITE := Color(0.72, 0.72, 0.69)


static func _red() -> Material:
	return Paints.plain(Color(0.6, 0.07, 0.07))


static func _tent_part(cloth: Color, cross: Material) -> Array:
	return ["tent %s" % cloth.to_html(), Camp.tent.bind(Paints.cloth(cloth), Paints.cloth(cloth.darkened(0.35)), cross)]


## What takes long to work out: [name, how it is made]. An area does this in
## steps before it builds the place itself.
static func parts_of(kind: String) -> Array:
	match kind:
		"helicopter": return [["helicopter", Wreck.hull], ["helicopter engine", Wreck.engine], ["helicopter tail", Wreck.tail]]
		"army": return [_tent_part(ARMY, null), ["sandbags", Camp.sandbags]]
		"hospital": return [_tent_part(WHITE, _red())]
		"station": return [["train engine", Train.engine], ["train passenger", Train.passenger], ["train freight", Train.freight], ["station rails", Station.rails], ["station platform", Station.platform], ["station roof", Station.roof]]
		"mine": return [["mine walls", Mine.walls], ["mine ceiling", Mine.ceiling], ["mine hill", Mine.hill], ["mine timber", Mine.timber], ["mine rails", Mine.rails]]
		"tower": return [["tower lower", RadioTower.lower], ["tower upper", RadioTower.upper], ["tower hut", RadioTower.hut], ["tower fence", RadioTower.fence]]
	return []


static func _tent(body: Node3D, kit: MeshKit, at: Vector3, cloth: Color, cross: Material = null) -> void:
	var part := _tent_part(cloth, cross)
	Shapes.put(body, part[0], Transform3D(Basis(), at), part[1])
	MeshKit.solid(body, at + Vector3(0, 1.2, 0), Vector3(3.4, 2.4, 4.9))


static func _crate(body: Node3D, kit: MeshKit, at: Vector3, size: Vector3, paint: Material, turn: float) -> void:
	var place := Basis(Vector3.UP, turn)
	kit.piece("crate %s %d" % [size, paint.get_instance_id()], Transform3D(place, at), Camp.crate.bind(size, paint))
	MeshKit.solid(body, at + Vector3(0, size.y / 2, 0), size, place)


static func _army(place: TownBuilder, body: Node3D, kit: MeshKit, what: Dictionary) -> void:
	var green := Paints.photo("planks", Color(0.2, 0.24, 0.14))
	_tent(body, kit, Vector3(-3.6, 0, -2.6), ARMY)
	_tent(body, kit, Vector3(3.6, 0, -2.6), ARMY)
	# Sandbags in front, with a way in on both sides
	Shapes.put(body, "sandbags", Transform3D(Basis(), Vector3(0.1, 0, 5.0)), Camp.sandbags)
	MeshKit.solid(body, Vector3(0.1, 0.45, 5.0), Vector3(5.6, 0.9, 0.5))
	_crate(body, kit, Vector3(0, 0, -1.6), Vector3(1.3, 0.7, 0.8), green, 0.1)
	_crate(body, kit, Vector3(-2.6, 0, 1.6), Vector3(1.1, 0.6, 0.7), green, 0.5)
	_crate(body, kit, Vector3(2.7, 0, 1.7), Vector3(1.1, 0.6, 0.7), green, -0.4)
	_spot(place, body, "armory", Vector3(0, 0.8, -1.5), what)
	_spot(place, body, "ammunition", Vector3(-2.6, 0.7, 1.7), what, 1)
	_spot(place, body, "ammunition", Vector3(2.7, 0.7, 1.8), what, 2)
	Camp.flag_at(body, Vector3(5.4, 0, 3.6), Color(0.33, 0.4, 0.17))
	for at: Vector3 in [Vector3(-5.7, 0, 1.1), Vector3(-5.2, 0, 1.7)]:
		Models.put(body, "barrel", Transform3D(Basis(Vector3.UP, at.x), at))
		MeshKit.solid(body, at + Vector3(0, 0.45, 0), Vector3(0.55, 0.9, 0.55))


static func _hospital(place: TownBuilder, body: Node3D, kit: MeshKit, what: Dictionary) -> void:
	var white := Paints.photo("boards", Color(0.68, 0.7, 0.7))
	var red := _red()
	_tent(body, kit, Vector3(-3.7, 0, -1.6), WHITE, red)
	_tent(body, kit, Vector3(3.7, 0, -1.6), WHITE, red)
	for x: float in [-0.8, 0.8]:
		Camp.cot(kit, Vector3(x, 0, 2.6), Paints.cloth(Color(0.3, 0.38, 0.45)))
		MeshKit.solid(body, Vector3(x, 0.27, 2.6), Vector3(0.7, 0.54, 1.9))
	Camp.flag_at(body, Vector3(6.3, 0, 2.2), Color(0.8, 0.8, 0.78))
	for i in 3:
		var at: Vector3 = [Vector3(0, 0, -2.2), Vector3(-3.4, 0, 2.6), Vector3(3.4, 0, 2.6)][i]
		_crate(body, kit, at, Vector3(1.0, 0.65, 0.7), white, i * 0.5)
		kit.box(at + Vector3(0, 0.65, 0), Vector3(0.36, 0.03, 0.12), red, Basis(Vector3.UP, i * 0.5))
		kit.box(at + Vector3(0, 0.65, 0), Vector3(0.12, 0.03, 0.36), red, Basis(Vector3.UP, i * 0.5))
		_spot(place, body, "infirmary", at + Vector3(0, 0.75, 0), what, i)
