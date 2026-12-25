class_name Paints
## The materials of the town. The photos of surfaces in assets/world have no
## color of their own: they are as bright as PHOTO_LIGHT on average.

const PHOTO_LIGHT := 0.4
const PHOTOS := { # how many meters one photo covers, and how rough it is
	"planks": [1.7, 0.85], "boards": [1.6, 0.85], "floor": [1.5, 0.6], "plaster": [3.0, 0.95], "concrete": [2.5, 0.9],
	"stones": [1.6, 0.9], "brick": [1.2, 0.9], "tiles": [2.0, 0.8], "iron": [1.5, 0.5], "bark": [0.8, 0.95], "cliff": [4.5, 0.95],
}

static var _made := {}
static var recipes := {} # paint -> [function here, what it was given], so that a baked mesh can ask for its paints again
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
		recipes[paint] = ["plain", [color, rough]]
		colors[paint] = [color, rough]
	return _made[key]


static func again(recipe: Array) -> Material:
	return (load("res://scripts/paints.gd") as GDScript).callv(recipe[0], recipe[1])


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
		recipes[paint] = ["many", [rough]]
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
		recipes[paint] = ["rough", [color, grain, bumps, name]]
	return _made[key]


## A real surface in any color
static func photo(name: String, color: Color, close := 1.0, bumps := 1.0) -> StandardMaterial3D:
	var key := "photo %s %s %s" % [name, color.to_html(), close]
	if not _made.has(key):
		var paint := StandardMaterial3D.new()
		var light := color.srgb_to_linear()
		paint.albedo_color = Color(light.r / PHOTO_LIGHT, light.g / PHOTO_LIGHT, light.b / PHOTO_LIGHT).linear_to_srgb()
		paint.albedo_texture = _file(name + "_color")
		paint.normal_enabled = true
		paint.normal_texture = _file(("plaster" if name == "concrete" else name) + "_normal")
		paint.normal_scale = bumps
		paint.roughness = PHOTOS[name][1]
		paint.uv1_triplanar = true # as the thing itself is turned, so that doors can swing
		paint.uv1_triplanar_sharpness = 8.0
		paint.uv1_scale = Vector3.ONE * close / PHOTOS[name][0]
		paint.uv1_offset = Vector3.ONE * 0.13
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_made[key] = paint
		recipes[paint] = ["photo", [name, color, close, bumps]]
	return _made[key]


## Wood with fine grain along one way, for handles and boards. It uses a
## photo that is stretched, so that no gap between planks runs across a handle.
static func grain(color: Color, along := Vector3.BACK, close := 5.0) -> StandardMaterial3D:
	return _worn("grain", color, (Vector3.ONE - along) * close + along * close * 0.07, 0.75, 0.0)


## Bare metal with stains
static func metal(color: Color, rough_ := 0.4, close := 3.0) -> StandardMaterial3D:
	return _worn("metal", color, Vector3.ONE * close, rough_, 0.55)


static func _worn(kind: String, color: Color, close: Vector3, rough_: float, metallic: float) -> StandardMaterial3D:
	var key := "%s %s %s %s" % [kind, color.to_html(), close, rough_]
	if not _made.has(key):
		var paint := StandardMaterial3D.new()
		var light := color.srgb_to_linear()
		paint.albedo_color = Color(light.r / PHOTO_LIGHT, light.g / PHOTO_LIGHT, light.b / PHOTO_LIGHT).linear_to_srgb()
		paint.albedo_texture = _file("concrete_color")
		paint.metallic = metallic
		paint.roughness = rough_
		paint.uv1_triplanar = true
		paint.uv1_triplanar_sharpness = 8.0
		paint.uv1_scale = close
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_made[key] = paint
		recipes[paint] = ["_worn", [kind, color, close, rough_, metallic]]
	return _made[key]


static func _file(name: String) -> Texture2D:
	return load("res://assets/world/%s.res" % name)


static func _shaded(name: String, photos: Dictionary) -> ShaderMaterial:
	if not _made.has(name):
		var paint := ShaderMaterial.new()
		paint.shader = load("res://shaders/%s.gdshader" % name)
		for one: String in photos:
			paint.set_shader_parameter(one, _file(photos[one]))
		_made[name] = paint
	return _made[name]


## The open land
static func ground() -> ShaderMaterial:
	return _shaded("ground", {"snow_bumps": "snow_normal", "clouds": "clouds_color"})


static func road() -> ShaderMaterial:
	var paint := _shaded("road", {"snow_bumps": "snow_normal", "clouds": "clouds_color", "asphalt": "asphalt_color", "asphalt_bumps": "asphalt_normal", "slush": "slush_color"})
	paint.set_shader_parameter("half_width", Config.ROAD / 2)
	return paint


static func mountain() -> ShaderMaterial:
	return _shaded("mountain", {"snow_bumps": "snow_normal", "clouds": "clouds_color"})


static func hillside() -> ShaderMaterial:
	return _shaded("hillside", {"rock": "cliff_color", "rock_bumps": "cliff_normal", "snow_bumps": "snow_normal", "clouds": "clouds_color"})


## Woven wire of a fence
static func wire() -> StandardMaterial3D:
	if not _made.has("wire"):
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = _file("wire_color")
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.uv1_triplanar = true
		paint.uv1_triplanar_sharpness = 20.0
		paint.uv1_scale = Vector3.ONE / 0.32
		paint.roughness = 0.5
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_made["wire"] = paint
	return _made["wire"]


static func needles() -> ShaderMaterial:
	return _shaded("fir", {"branch": "branch_color"})


## A picture as it is, such as a rug or a painting. part: which of two side by side, or -1
static func picture(name: String, tint := Color.WHITE, part := -1) -> StandardMaterial3D:
	var key := "picture %s %s %d" % [name, tint.to_html(), part]
	if not _made.has(key):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = tint
		paint.albedo_texture = _file(name + "_color")
		paint.roughness = 0.9
		paint.metallic_specular = 0.25
		if part >= 0:
			paint.uv1_scale = Vector3(0.5, 1, 1)
			paint.uv1_offset = Vector3(0.5 * part, 0, 0)
		_made[key] = paint
	return _made[key]


## Something burnt or spilled on the ground
static func stain(name: String) -> StandardMaterial3D:
	if not _made.has("stain " + name):
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = _file(name + "_color")
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.roughness = 1.0
		paint.metallic_specular = 0.1
		_made["stain " + name] = paint
	return _made["stain " + name]


## Woven, for bags and the like
static func cloth(color: Color) -> StandardMaterial3D:
	return rough(color, 1.4, 0.5, "cloth")


## Car paint, dirty from years outside
static func lacquer(color: Color) -> StandardMaterial3D:
	var key := "lacquer " + color.to_html()
	if not _made.has(key):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.metallic = 0.35
		paint.roughness = 0.75
		paint.clearcoat_enabled = true
		paint.clearcoat = 0.5
		paint.clearcoat_roughness = 0.25
		paint.roughness_texture = _file("clouds_color")
		paint.uv1_triplanar = true
		paint.uv1_scale = Vector3.ONE * 0.35
		_made[key] = paint
	return _made[key]


static func glow(color: Color, energy: float) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.emission_enabled = true
	paint.emission = color
	paint.emission_energy_multiplier = energy
	return paint


## A tongue of fire. The same for all of one color
static func flame(color: Color, energy: float) -> StandardMaterial3D:
	var key := "flame %s %s" % [color.to_html(), energy]
	if not _made.has(key):
		var paint := glow(color, energy)
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		paint.albedo_color = Color(0, 0, 0, 0.55)
		_made[key] = paint
		recipes[paint] = ["flame", [color, energy]]
	return _made[key]


## What one sees of something that turns too fast to see
static func haze() -> StandardMaterial3D:
	if not _made.has("haze"):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(0.1, 0.1, 0.11, 0.16)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.roughness = 1.0
		_made["haze"] = paint
	return _made["haze"]


## Bright cloth in the sky. The haze would turn it gray, and one should see it
static func canopy(color: Color) -> StandardMaterial3D:
	var name := "canopy %s" % color
	if not _made.has(name):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.roughness = 0.9
		paint.disable_fog = true
		_made[name] = paint
	return _made[name]


static func glass() -> StandardMaterial3D:
	if not _made.has("glass"):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(0.55, 0.68, 0.78, 0.28)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.roughness = 0.08
		paint.metallic_specular = 0.8
		_made["glass"] = paint
	return _made["glass"]


## Of cars: one sees who sits in there, but not through to the other side.
static func dark_glass() -> StandardMaterial3D:
	if not _made.has("dark glass"):
		var paint: StandardMaterial3D = glass().duplicate()
		paint.albedo_color = Color(0.09, 0.12, 0.14, 0.62)
		_made["dark glass"] = paint
	return _made["dark glass"]


static func ice() -> StandardMaterial3D:
	return plain(Color(0.36, 0.56, 0.7), 0.15)


static func snow() -> StandardMaterial3D:
	if not _made.has("snow"):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(0.9, 0.93, 0.97)
		paint.normal_enabled = true
		paint.normal_texture = _file("snow_normal")
		paint.normal_scale = 0.8
		paint.roughness = 0.82
		paint.metallic_specular = 0.3
		paint.uv1_triplanar = true
		paint.uv1_world_triplanar = true
		paint.uv1_scale = Vector3.ONE / 2.6
		_made["snow"] = paint
	return _made["snow"]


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
