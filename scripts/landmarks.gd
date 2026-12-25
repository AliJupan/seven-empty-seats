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
	var paint := Paints.plain(Color(0.3, 0.36, 0.26), 0.5)
	var dark := Paints.plain(Color(0.07, 0.08, 0.09), 0.3)
	var burnt := Paints.rough(Color(0.12, 0.11, 0.11), 0.6)
	var tilt := Basis(Vector3.BACK, 0.22) * Basis(Vector3.RIGHT, -0.08)
	var up := Vector3(0, 0.95, 0)
	Figure._ball(kit, Vector3(0.4, -0.03, 0.6), Vector3(8.0, 0.12, 10.0), burnt) # scorched ground
	var hull := SphereMesh.new()
	hull.radial_segments = 14
	hull.rings = 8
	kit.add(hull, Transform3D(tilt * Basis.from_scale(Vector3(2.1, 2.0, 4.6)), up), paint)
	kit.box(up + tilt * Vector3(0, 0.1, -0.3), Vector3(2.0, 1.2, 2.2), paint, tilt)
	kit.add(hull, Transform3D(tilt * Basis.from_scale(Vector3(1.75, 1.35, 1.9)), up + tilt * Vector3(0, 0.22, -1.5)), dark) # its windows
	kit.box(up + tilt * Vector3(1.02, 0.1, 0.1), Vector3(0.08, 1.1, 1.3), dark, tilt) # the open door
	var tail := tilt * Basis(Vector3.UP, 0.25)
	kit.box(up + tail * Vector3(0, 0.35, 3.9), Vector3(0.42, 0.5, 4.4), paint, tail)
	kit.box(up + tail * Vector3(0, 0.95, 5.9), Vector3(0.12, 1.5, 0.7), paint, tail)
	kit.box(up + tail * Vector3(0.15, 1.2, 5.9), Vector3(0.05, 1.9, 0.14), dark, tail * Basis(Vector3.RIGHT, 0.6))
	kit.box(up + tilt * Vector3(0, 1.2, 0), Vector3(0.24, 0.7, 0.24), dark, tilt)
	for i in 3:
		var blade := tilt * Basis(Vector3.UP, i * TAU / 3 + 0.4) * Basis(Vector3.RIGHT, 0.12 + i * 0.05)
		kit.box(up + tilt * Vector3(0, 1.5, 0) + blade * Vector3(0, 0, 2.0), Vector3(0.28, 0.05, 4.0), dark, blade)
	Figure._ball(kit, up + tilt * Vector3(-0.2, 0.88, 0.7), Vector3(1.5, 0.35, 1.9), Paints.snow())
	for i in 5: # torn off
		kit.box(Vector3(2.4 + i % 2 * 1.1, 0.1, -3.0 + i * 1.5), Vector3(0.7, 0.05, 0.5), paint, Basis(Vector3.UP, i * 1.3) * Basis(Vector3.RIGHT, 0.3))
	MeshKit.solid(body, up, Vector3(2.0, 1.9, 4.0))
	MeshKit.solid(body, Vector3(1.0, 1.0, 4.2), Vector3(0.7, 2.0, 4.4), Basis(Vector3.UP, 0.25))
	_spot(place, body, "crash", Vector3(1.4, 0.8, 0.1), what)
	_smoke(body, up + Vector3(0, 0.9, 1.2))


## Seen from far away, so that one can find the place
static func _smoke(body: Node3D, at: Vector3, thick := Color(0.07, 0.07, 0.08, 0.95), thin := Color(0.3, 0.31, 0.34, 0.0)) -> void:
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
	smoke.preprocess = 13.0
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


static func _tent(body: Node3D, kit: MeshKit, at: Vector3, turn: float, cloth: Material, cross: Material = null) -> void:
	var place := Basis(Vector3.UP, turn)
	var roof := PrismMesh.new()
	roof.size = Vector3(3.6, 1.2, 5.0)
	kit.box(at + Vector3(0, 0.75, 0), Vector3(3.3, 1.5, 4.8), cloth, place)
	kit.add(roof, Transform3D(place, at + Vector3(0, 2.1, 0)), cloth)
	for side: float in [-1.0, 1.0]:
		var slope := place * Basis(Vector3.BACK, -side * atan2(1.2, 1.8))
		kit.box(at + place * Vector3(side * 0.88, 2.17, 0), Vector3(1.9, 0.1, 4.7), Paints.snow(), slope)
		kit.box(at + place * Vector3(0, 0.95, side * 2.42), Vector3(0.9, 1.8, 0.03), Paints.plain(Color(0.1, 0.1, 0.1)), place)
		if cross:
			for size: Vector3 in [Vector3(0.05, 0.9, 0.3), Vector3(0.05, 0.3, 0.9)]:
				kit.box(at + place * Vector3(side * 1.67, 0.85, 0), size, cross, place)
	MeshKit.solid(body, at + Vector3(0, 1.2, 0), Vector3(3.4, 2.4, 4.9), place)


static func _crate(body: Node3D, kit: MeshKit, at: Vector3, size: Vector3, paint: Material, turn: float) -> void:
	var place := Basis(Vector3.UP, turn)
	kit.box(at + Vector3(0, size.y / 2, 0), size, paint, place)
	kit.box(at + Vector3(0, size.y, 0), size * Vector3(1.04, 0.0, 1.04) + Vector3(0, 0.06, 0), Paints.plain(Color(0.2, 0.2, 0.2), 0.5), place)
	MeshKit.solid(body, at + Vector3(0, size.y / 2, 0), size, place)


static func _army(place: TownBuilder, body: Node3D, kit: MeshKit, what: Dictionary) -> void:
	var cloth := Paints.rough(Color(0.3, 0.36, 0.24), 0.9)
	var green := Paints.rough(Color(0.26, 0.32, 0.2), 0.7)
	var sand := Paints.rough(Color(0.55, 0.5, 0.4), 0.9)
	_tent(body, kit, Vector3(-3.6, 0, -2.6), 0.0, cloth)
	_tent(body, kit, Vector3(3.6, 0, -2.6), 0.0, cloth)
	# Sandbags in front, with a way in on both sides
	for i in 7:
		for row in 3:
			Figure._ball(kit, Vector3(-2.4 + i * 0.8 + row % 2 * 0.3, 0.16 + row * 0.27, 5.0), Vector3(0.95, 0.36, 0.55), sand)
	MeshKit.solid(body, Vector3(0.1, 0.45, 5.0), Vector3(5.6, 0.9, 0.5))
	_crate(body, kit, Vector3(0, 0, -1.6), Vector3(1.3, 0.7, 0.8), green, 0.1)
	_crate(body, kit, Vector3(-2.6, 0, 1.6), Vector3(1.1, 0.6, 0.7), green, 0.5)
	_crate(body, kit, Vector3(2.7, 0, 1.7), Vector3(1.1, 0.6, 0.7), green, -0.4)
	_spot(place, body, "armory", Vector3(0, 0.8, -1.5), what)
	_spot(place, body, "ammunition", Vector3(-2.6, 0.7, 1.7), what, 1)
	_spot(place, body, "ammunition", Vector3(2.7, 0.7, 1.8), what, 2)
	kit.box(Vector3(5.4, 2.2, 3.6), Vector3(0.09, 4.4, 0.09), Paints.plain(Color(0.5, 0.5, 0.52), 0.4))
	kit.box(Vector3(4.75, 3.9, 3.6), Vector3(1.25, 0.8, 0.03), Paints.plain(Color(0.45, 0.55, 0.25)))


static func _hospital(place: TownBuilder, body: Node3D, kit: MeshKit, what: Dictionary) -> void:
	var cloth := Paints.rough(Color(0.8, 0.82, 0.84), 0.9)
	var red := Paints.plain(Color(0.75, 0.12, 0.12))
	_tent(body, kit, Vector3(-3.7, 0, -1.6), 0.0, cloth, red)
	_tent(body, kit, Vector3(3.7, 0, -1.6), 0.0, cloth, red)
	var steel := Paints.plain(Color(0.6, 0.63, 0.66), 0.35)
	for x: float in [-1.0, 1.0]: # stretchers
		kit.box(Vector3(x * 0.8, 0.5, 2.6), Vector3(0.7, 0.08, 1.9), cloth)
		for z: float in [1.8, 3.4]:
			kit.box(Vector3(x * 0.8, 0.25, z), Vector3(0.7, 0.5, 0.05), steel)
		MeshKit.solid(body, Vector3(x * 0.8, 0.27, 2.6), Vector3(0.7, 0.54, 1.9))
	for i in 3:
		var at: Vector3 = [Vector3(0, 0, -2.2), Vector3(-3.4, 0, 2.6), Vector3(3.4, 0, 2.6)][i]
		_crate(body, kit, at, Vector3(1.0, 0.65, 0.7), cloth, i * 0.5)
		kit.box(at + Vector3(0, 0.69, 0), Vector3(0.36, 0.03, 0.12), red, Basis(Vector3.UP, i * 0.5))
		kit.box(at + Vector3(0, 0.69, 0), Vector3(0.12, 0.03, 0.36), red, Basis(Vector3.UP, i * 0.5))
		_spot(place, body, "infirmary", at + Vector3(0, 0.75, 0), what, i)
