class_name WinterSky
extends Node3D
## Sun, moon, sky, haze and falling snow.

var sun := DirectionalLight3D.new()
var moon := DirectionalLight3D.new()
var snow := GPUParticles3D.new()
var _world := Environment.new()
var _sky := ShaderMaterial.new()
var _next := 0.0
var storm := 0.0 # 0 calm, 1 a full blizzard
var _way: ParticleProcessMaterial

const DAY_TOP := Color(0.36, 0.52, 0.74)
const DAY_LOW := Color(0.74, 0.81, 0.89)
const NIGHT_TOP := Color(0.012, 0.02, 0.05)
const NIGHT_LOW := Color(0.045, 0.07, 0.13)
const GLOW := Color(0.95, 0.66, 0.42)


func _ready() -> void:
	for light: DirectionalLight3D in [sun, moon]:
		light.shadow_enabled = true
		light.directional_shadow_max_distance = 110.0
		light.shadow_blur = 1.4
		add_child(light)
	moon.light_color = Color(0.56, 0.68, 1.0)
	moon.rotation = Vector3(-0.95, 2.3, 0)

	var sky := Sky.new()
	_sky.shader = load("res://shaders/sky.gdshader")
	_sky.set_shader_parameter("photo", load("res://assets/world/sky.res"))
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	_world.background_mode = Environment.BG_SKY
	_world.sky = sky
	_world.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_world.tonemap_mode = Environment.TONE_MAPPER_AGX
	_world.tonemap_exposure = 1.1
	_world.adjustment_enabled = true
	_world.adjustment_contrast = 1.08
	_world.adjustment_saturation = 1.12
	_world.ssao_enabled = true
	_world.ssao_intensity = 1.6
	_world.glow_enabled = true
	_world.glow_intensity = 0.5
	_world.fog_enabled = true
	_world.fog_density = 0.0035
	_world.fog_sky_affect = 0.25
	var node := WorldEnvironment.new()
	node.environment = _world
	add_child(node)
	_make_snow()


func show_time(clock: DayClock, delta: float) -> void:
	_next -= delta
	if _next > 0:
		return
	_next = 0.4 # the sky is costly to repaint, and time passes slowly
	var day := clock.daylight()
	var way := clock.sun_way()
	# Low in the south, as in winter
	sun.rotation = Vector3(-(0.05 + 0.55 * sin(clampf(way, 0, 1) * PI)), PI * (0.5 - way) * 0.8 + 0.35, 0)
	var low := 1.0 - clampf(sin(clampf(way, 0, 1) * PI) * 2.2, 0, 1) # near the horizon
	sun.light_color = Color(1.0, 0.95, 0.88).lerp(GLOW, low)
	sun.light_energy = day * lerpf(1.25, 0.8, low)
	sun.visible = day > 0.01
	moon.light_energy = (1.0 - day) * 0.5
	moon.visible = day < 0.99
	var edge := clampf(day * low * 1.6, 0, 1)
	var horizon := NIGHT_LOW.lerp(DAY_LOW, day).lerp(GLOW, edge * 0.55).lerp(NIGHT_LOW.lerp(Color(0.7, 0.75, 0.81), day), storm)
	sun.light_energy *= 1.0 - 0.75 * storm
	moon.light_energy *= 1.0 - 0.6 * storm
	_world.fog_density = 0.0035 + 0.055 * storm * storm
	_world.fog_sky_affect = lerpf(0.25, 1.0, storm)
	snow.amount_ratio = lerpf(0.4, 1.0, storm)
	snow.speed_scale = 1.0 + 1.6 * storm
	_way.direction = Vector3(0.35 + 2.2 * storm, -1, 0.1 + 0.6 * storm)
	_sky.set_shader_parameter("top", NIGHT_TOP.lerp(DAY_TOP, day))
	_sky.set_shader_parameter("haze", horizon)
	_sky.set_shader_parameter("lit", Color(0.05, 0.065, 0.1).lerp(Color(0.86, 0.88, 0.92), day).lerp(Color(0.95, 0.72, 0.58), edge * 0.6))
	_sky.set_shader_parameter("day", day)
	_sky.set_shader_parameter("storm", storm)
	_sky.set_shader_parameter("glow", edge)
	_sky.set_shader_parameter("drift", clock.hour * 0.012)
	_world.ambient_light_energy = lerpf(4.2, 0.9, day)
	_world.fog_light_color = horizon
	_world.fog_light_energy = lerpf(0.8, 0.9, day)


func follow(at: Vector3) -> void:
	snow.global_position = at + Vector3(0, 9, 0)


func _make_snow() -> void:
	var way := ParticleProcessMaterial.new()
	_way = way
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(22, 1, 22)
	way.direction = Vector3(0.35, -1, 0.1)
	way.spread = 12.0
	way.initial_velocity_min = 1.4
	way.initial_velocity_max = 2.4
	way.gravity = Vector3.ZERO
	way.turbulence_enabled = true
	way.turbulence_noise_strength = 0.6
	way.scale_min = 0.6
	way.scale_max = 1.4
	var flake := QuadMesh.new()
	flake.size = Vector2(0.035, 0.035)
	var paint := StandardMaterial3D.new()
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.albedo_color = Color(0.95, 0.97, 1.0, 0.8)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flake.material = paint
	snow.process_material = way
	snow.draw_pass_1 = flake
	snow.amount = 6500
	snow.amount_ratio = 0.4
	snow.lifetime = 6.0
	snow.preprocess = 6.0
	snow.local_coords = false
	snow.collision_base_size = 0.02
	snow.visibility_aabb = AABB(Vector3(-30, -20, -30), Vector3(60, 30, 60))
	add_child(snow)
	# Keeps the snow out of houses
	var roofs := GPUParticlesCollisionHeightField3D.new()
	roofs.size = Vector3(50, 24, 50)
	roofs.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512
	roofs.follow_camera_enabled = true
	roofs.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	way.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	add_child(roofs)
