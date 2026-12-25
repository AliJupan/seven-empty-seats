class_name Paints
## The materials of the town, all made in code.

static var _made := {}
static var _uneven: NoiseTexture2D # these two are the same for all rough paints.
static var _bumps: NoiseTexture2D # Making new ones stops the game for a moment
static var colors := {} # plain paint -> [color, roughness]. MeshKit joins those


static func plain(color: Color, rough := 0.9) -> StandardMaterial3D:
	var key := "%s %s" % [color.to_html(), rough]
	if not _made.has(key):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.roughness = rough
		_made[key] = paint
		colors[paint] = [color, rough]
	return _made[key]


## One paint for all plain colors of the same roughness. The corners of a
## mesh then carry the color.
static func many(rough: float) -> StandardMaterial3D:
	var key := "many %s" % rough
	if not _made.has(key):
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.roughness = rough
		_made[key] = paint
	return _made[key]


## A surface with fine bumps and slightly uneven color
static func rough(color: Color, grain: float, bumps := 0.6, name := "") -> StandardMaterial3D:
	var key := "rough %s %s %s" % [color.to_html(), grain, name]
	if not _made.has(key):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.roughness = 0.95
		paint.uv1_triplanar = true
		paint.uv1_world_triplanar = true
		paint.uv1_scale = Vector3.ONE * grain
		if _uneven == null:
			var light := Gradient.new()
			light.colors = PackedColorArray([Color(0.8, 0.8, 0.82), Color.WHITE])
			_uneven = _noise(false, 1.0, light)
			_bumps = _noise(true, 6.0, null)
		paint.albedo_texture = _uneven
		paint.normal_enabled = true
		paint.normal_texture = _bumps
		paint.normal_scale = bumps
		_made[key] = paint
	return _made[key]


## Woven, for bags and the like
static func cloth(color: Color) -> StandardMaterial3D:
	return rough(color, 1.4, 0.5, "cloth")


static func glow(color: Color, energy: float) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.emission_enabled = true
	paint.emission = color
	paint.emission_energy_multiplier = energy
	return paint


static func glass() -> StandardMaterial3D:
	if not _made.has("glass"):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(0.55, 0.68, 0.78, 0.28)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.roughness = 0.08
		paint.metallic_specular = 0.8
		_made["glass"] = paint
	return _made["glass"]


static func ice() -> StandardMaterial3D:
	return plain(Color(0.36, 0.56, 0.7), 0.15)


static func snow() -> StandardMaterial3D:
	return rough(Color(0.9, 0.94, 1.0), 0.09, 0.5, "snow")


static func _noise(as_normal: bool, strength: float, ramp: Gradient) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	noise.fractal_octaves = 4
	var texture := NoiseTexture2D.new()
	texture.noise = noise
	texture.width = 512
	texture.height = 512
	texture.seamless = true
	texture.as_normal_map = as_normal
	texture.bump_strength = strength
	texture.color_ramp = ramp
	texture.generate_mipmaps = true
	return texture
