class_name Car
extends CharacterBody3D
## An off-road car that can run again. One stands in every town and village.
## It needs a battery, a wheel and fuel. Then it is fast, keeps you out of
## the cold and takes the strikes meant for you, but everyone hears it.
## The player who sits in it calls `drive` in every physics frame.

const HALF := Vector3(0.95, 0.8, 2.1)
const SEAT := Vector3(-0.38, 0.26, 0.2) # where the driver's feet would stand
const WHEELS: Array[Vector3] = [Vector3(-0.84, 0.4, -1.3), Vector3(0.84, 0.4, -1.3), Vector3(-0.84, 0.4, 1.3), Vector3(0.84, 0.4, 1.3)]
const DOORS: Array[Vector3] = [Vector3(-1.6, 0, 0.1), Vector3(1.6, 0, 0.1), Vector3(-1.6, 0, 1.5), Vector3(1.6, 0, 1.5), Vector3(-1.6, 0, -1.5), Vector3(1.6, 0, -1.5), Vector3(0, 0, 2.9), Vector3(0, 0, -2.9)]

var battery := false
var wheel := false
var fuel := 0.0 # cans
var condition := Config.CAR_FOUND # up to 100
var fitted := {} # ram, big_tank, chains, muffler
var known := false # the survivor has seen it, so it is on the map
var trunk := Trunk.new()
var driver: Player = null
var speed := 0.0 # meters per second, below 0 backwards
var lights_on := false
var world: OpenWorld = null
var _flow := Vector3.ZERO # how it really moves: on snow not quite where it points
var _steer := 0.0
var _noise := 0.0
var _look := 0.0
var _wheels: Array[MeshInstance3D] = []
var _body := Node3D.new()
var _extras := {} # what is fitted -> what one sees of it
var _lamp := SpotLight3D.new()
var _engine := AudioStreamPlayer3D.new()
var _bulbs := Paints.glow(Color(1.0, 0.93, 0.75), 0.0)

static var _model: Mesh
static var _tire: Mesh


func _init() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.1
	collision_layer = 1
	collision_mask = 1 | 8
	add_to_group("cars")
	MeshKit.solid(self, Vector3(0, 0.75, 0), Vector3(1.8, 0.8, 4.1))
	MeshKit.solid(self, Vector3(0, 1.45, 0.45), Vector3(1.6, 0.8, 2.6))
	add_child(_body)
	if _model == null:
		_model = _shape()
		_tire = _tire_shape()
	var hull := MeshInstance3D.new()
	hull.mesh = _model
	_body.add_child(hull)
	for x: float in [-0.62, 0.62]:
		var bulb := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.12
		ball.height = 0.24
		ball.material = _bulbs
		bulb.mesh = ball
		bulb.scale = Vector3(1, 1, 0.4)
		bulb.position = Vector3(x, 0.92, -2.07)
		_body.add_child(bulb)
	for at in WHEELS:
		var one := MeshInstance3D.new()
		one.mesh = _tire
		one.position = at
		add_child(one)
		_wheels.append(one)
	_lamp.position = Vector3(0, 1.0, -2.2)
	_lamp.rotation.x = -0.05
	_lamp.light_color = Color(1.0, 0.92, 0.75)
	_lamp.light_energy = 9.0
	_lamp.spot_range = 48.0
	_lamp.spot_angle = 36.0
	_lamp.spot_attenuation = 0.7
	_lamp.shadow_enabled = true
	_lamp.visible = false
	add_child(_lamp)
	_engine.unit_size = 9.0
	_engine.max_distance = 90.0
	_engine.position = Vector3(0, 0.8, -1.4)
	add_child(_engine)
	for part: String in CarPart.PLACES:
		add_child(CarPart.new(self, part))
	trunk.position = Vector3(0, 0.0, 2.0)
	add_child(trunk)
	_show_parts()


## From where the player puts things into the world
func join(where: OpenWorld) -> void:
	world = where
	world.park(self)


static func _shape() -> Mesh:
	var kit := MeshKit.new()
	var paint := Paints.lacquer(Color(0.42, 0.13, 0.06))
	var trim := Paints.lacquer(Color(0.28, 0.09, 0.05))
	var dark := Paints.plain(Color(0.08, 0.09, 0.1), 0.5)
	var steel := Paints.plain(Color(0.45, 0.47, 0.5), 0.4)
	kit.box(Vector3(0, 0.55, 0), Vector3(1.5, 0.2, 3.9), dark) # frame
	kit.box(Vector3(0, 0.6, 0.35), Vector3(1.66, 0.12, 2.6), dark) # floor
	for side: float in [-1.0, 1.0]:
		kit.round_box(Vector3(side * 0.82, 0.86, 0.1), Vector3(0.08, 0.5, 1.5), 0.04, paint) # doors
		kit.round_box(Vector3(side * 0.84, 0.95, 1.4), Vector3(0.14, 0.34, 1.35), 0.04, paint)
		kit.box(Vector3(side * 0.87, 0.94, 0.4), Vector3(0.04, 0.04, 0.2), dark)
		for z: float in [-1.3, 1.3]:
			kit.round_box(Vector3(side * 0.84, 0.9, z), Vector3(0.3, 0.07, 1.1), 0.04, trim)
			for end: float in [-1.0, 1.0]:
				kit.round_box(Vector3(side * 0.84, 0.77, z + end * 0.6), Vector3(0.3, 0.3, 0.07), 0.04, trim, Basis(Vector3.RIGHT, end * -0.35))
		kit.round_box(Vector3(side * 0.77, 1.45, -0.62), Vector3(0.07, 0.8, 0.07), 0.04, paint, Basis(Vector3.RIGHT, 0.16)) # posts
		kit.round_box(Vector3(side * 0.77, 1.45, 0.72), Vector3(0.07, 0.76, 0.08), 0.04, paint)
		kit.round_box(Vector3(side * 0.77, 1.45, 1.75), Vector3(0.08, 0.78, 0.6), 0.03, paint) # closed beside the trunk
		kit.round_box(Vector3(side * 0.62, 1.45, 2.03), Vector3(0.36, 0.78, 0.08), 0.03, paint)
		kit.round_box(Vector3(side * 0.7, 0.98, 2.1), Vector3(0.14, 0.26, 0.06), 0.02, Paints.plain(Color(0.4, 0.03, 0.03), 0.2)) # tail lights
		kit.box(Vector3(side * 0.98, 1.2, -0.55), Vector3(0.18, 0.14, 0.05), dark) # mirrors
	kit.round_box(Vector3(0, 0.9, -1.35), Vector3(1.42, 0.5, 1.45), 0.04, paint) # hood
	kit.round_box(Vector3(0, 1.16, -1.35), Vector3(1.2, 0.05, 1.3), 0.04, trim)
	kit.box(Vector3(0, 0.88, -2.08), Vector3(0.8, 0.36, 0.06), dark) # grille
	for i in 5:
		kit.round_box(Vector3((i - 2) * 0.15, 0.88, -2.12), Vector3(0.03, 0.34, 0.03), 0.04, steel)
	kit.round_box(Vector3(0, 0.62, -2.16), Vector3(1.75, 0.16, 0.14), 0.04, steel) # bumpers
	kit.round_box(Vector3(0, 0.62, 2.13), Vector3(1.7, 0.16, 0.12), 0.04, steel)
	kit.round_box(Vector3(0, 0.92, 2.04), Vector3(1.62, 0.6, 0.1), 0.04, paint)
	kit.round_box(Vector3(0, 1.25, 2.03), Vector3(1.0, 0.16, 0.08), 0.03, paint) # around the small rear window
	kit.round_box(Vector3(0, 1.76, 2.03), Vector3(1.0, 0.16, 0.08), 0.03, paint)
	kit.box(Vector3(0, 0.8, 2.1), Vector3(0.46, 0.11, 0.02), Paints.plain(Color(0.7, 0.7, 0.66)))
	kit.box(Vector3(0, 1.12, 2.1), Vector3(0.24, 0.035, 0.03), dark) # handle
	kit.round_box(Vector3(0, 1.86, 0.68), Vector3(1.64, 0.07, 2.75), 0.04, paint) # roof
	kit.box(Vector3(0, 1.93, 0.7), Vector3(1.44, 0.09, 2.4), Paints.snow())
	kit.box(Vector3(0, 1.0, -0.56), Vector3(1.5, 0.26, 0.2), dark) # dashboard
	var ring := TorusMesh.new()
	ring.inner_radius = 0.15
	ring.outer_radius = 0.19
	ring.rings = 14
	ring.ring_segments = 6
	kit.add(ring, Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3(SEAT.x, 1.14, -0.34)), dark)
	var leather := Paints.cloth(Color(0.25, 0.2, 0.17))
	for x: float in [-0.38, 0.38]:
		kit.round_box(Vector3(x, 0.78, 0.28), Vector3(0.52, 0.16, 0.52), 0.04, leather)
		kit.round_box(Vector3(x, 1.12, 0.58), Vector3(0.5, 0.66, 0.13), 0.04, leather, Basis(Vector3.RIGHT, 0.15))
	kit.round_box(Vector3(0, 0.8, 1.12), Vector3(1.36, 0.2, 0.5), 0.05, leather) # the seat in the back
	kit.round_box(Vector3(0, 1.13, 1.42), Vector3(1.36, 0.66, 0.14), 0.05, leather, Basis(Vector3.RIGHT, 0.12))
	kit.box(Vector3(0, 1.0, 1.75), Vector3(1.46, 0.5, 0.5), dark) # what lies in the trunk is under a cover
	kit.box(Vector3(0, 1.815, 0.68), Vector3(1.5, 0.02, 2.6), leather)
	var glass := Paints.dark_glass()
	kit.box(Vector3(0, 1.48, -0.6), Vector3(1.46, 0.66, 0.02), glass, Basis(Vector3.RIGHT, 0.16))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * 0.78, 1.47, 0.06), Vector3(0.02, 0.68, 1.24), glass)
		kit.box(Vector3(side * 0.78, 1.47, 1.1), Vector3(0.02, 0.68, 0.72), glass)
	kit.box(Vector3(0, 1.5, 2.03), Vector3(0.92, 0.4, 0.02), glass)
	return kit.build()


static func _tire_shape() -> Mesh:
	var kit := MeshKit.new()
	var rubber := Paints.plain(Color(0.07, 0.07, 0.08))
	var round_one := CylinderMesh.new()
	round_one.top_radius = 0.4
	round_one.bottom_radius = 0.4
	round_one.height = 0.26
	round_one.radial_segments = 32
	round_one.rings = 1
	kit.add(round_one, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO), rubber)
	for i in 9: # so that one sees it turn
		var turn := Basis(Vector3.RIGHT, i * TAU / 9)
		kit.box(turn * Vector3(0, 0.4, 0), Vector3(0.27, 0.05, 0.1), rubber, turn)
	round_one = round_one.duplicate()
	round_one.top_radius = 0.2
	round_one.bottom_radius = 0.2
	round_one.height = 0.28
	kit.add(round_one, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO), Paints.plain(Color(0.6, 0.6, 0.6), 0.4))
	for i in 3:
		kit.box(Vector3.ZERO, Vector3(0.29, 0.34, 0.06), Paints.plain(Color(0.35, 0.35, 0.36), 0.5), Basis(Vector3.RIGHT, i * TAU / 6))
	return kit.build()


## With a wheel missing it leans to that side.
func _show_parts() -> void:
	_wheels[0].visible = wheel
	_body.rotation = Vector3.ZERO if wheel else Vector3(-0.045, 0, 0.07)


## Where on the car each thing goes
const FITS := {"hood": "ram", "tank": "big_tank", "wheel": "chains", "exhaust": "muffler"}


func fit(what: String) -> void:
	fitted[what] = true
	if _extras.has(what):
		return
	var steel := Paints.plain(Color(0.42, 0.43, 0.46), 0.4)
	var dark := Paints.plain(Color(0.1, 0.1, 0.11), 0.5)
	if what == "chains":
		var kit := MeshKit.new()
		for i in 10:
			var turn := Basis(Vector3.RIGHT, i * TAU / 10 + 0.2)
			for x: float in [-1.0, 1.0]:
				kit.box(turn * Vector3(x * 0.07, 0.425, 0), Vector3(0.2, 0.03, 0.035), steel, turn * Basis(Vector3.UP, x * 0.6))
			for x: float in [-0.14, 0.14]:
				kit.box(turn * Vector3(x, 0.36, 0), Vector3(0.02, 0.03, 0.24), steel, turn)
		var mesh := kit.build()
		_extras[what] = _wheels
		for one in _wheels:
			var chain := MeshInstance3D.new()
			chain.mesh = mesh
			one.add_child(chain)
		return
	var kit := MeshKit.new()
	match what:
		"ram": # two plates that meet in front, on struts
			for side: float in [-1.0, 1.0]:
				var turn := Basis(Vector3.UP, side * -0.5) * Basis(Vector3.RIGHT, -0.25)
				kit.box(Vector3(side * 0.5, 0.62, -2.55), Vector3(1.2, 0.62, 0.07), steel, turn)
				kit.box(Vector3(side * 0.5, 0.94, -2.48), Vector3(1.22, 0.07, 0.1), dark, turn)
				kit.box(Vector3(side * 0.5, 0.6, -2.3), Vector3(0.09, 0.09, 0.5), dark)
				for i in 3:
					kit.box(Vector3(side * (0.18 + i * 0.32), 0.42, -2.78 + i * 0.17), Vector3(0.05, 0.05, 0.4), dark)
		"big_tank":
			for x: float in [-0.36, 0.36]:
				kit.box(Vector3(x, 1.05, 2.24), Vector3(0.5, 0.62, 0.24), Paints.plain(Color(0.33, 0.38, 0.22), 0.6))
				kit.box(Vector3(x, 1.05, 2.37), Vector3(0.42, 0.06, 0.02), dark)
				kit.box(Vector3(x + 0.14, 1.4, 2.24), Vector3(0.08, 0.08, 0.08), dark)
		"muffler":
			for part: Array in [[0.1, 1.2, 1.5, steel], [0.045, 0.3, 2.2, dark]]:
				var pipe := CylinderMesh.new()
				pipe.top_radius = part[0]
				pipe.bottom_radius = part[0]
				pipe.height = part[1]
				pipe.radial_segments = 10
				pipe.rings = 1
				kit.add(pipe, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-0.98, 0.62, part[2])), part[3])
	var hull := MeshInstance3D.new()
	hull.mesh = kit.build()
	_body.add_child(hull)
	_extras[what] = hull


func tank() -> float:
	return Config.BIG_TANK if fitted.has("big_tank") else Config.TANK


func runs() -> bool:
	return battery and wheel and fuel > 0.0 and condition > 0.0


## "a battery, a wheel and fuel", or "" when it can go
func needs() -> String:
	var missing: Array[String] = []
	if not battery:
		missing.append("a battery")
	if not wheel:
		missing.append("a wheel")
	if fuel <= 0.0:
		missing.append("fuel")
	if condition <= 0.0:
		missing.append("mending")
	if missing.size() > 1:
		var last: String = missing.pop_back()
		return ", ".join(missing) + " and " + last
	return "".join(missing)


# Driving

func take_seat(who: Player) -> void:
	driver = who
	speed = 0.0
	_flow = Vector3.ZERO
	if world:
		world.unpark(self)
	Sounds.play_at(self, global_position + Vector3.UP, "ignition")


func leave_seat() -> void:
	driver = null
	speed = 0.0
	_flow = Vector3.ZERO
	velocity = Vector3.ZERO
	_engine.stop()
	shine(false)
	if world:
		world.park(self)


func shine(on: bool) -> void:
	lights_on = on
	_lamp.visible = on
	_bulbs.emission_energy_multiplier = 3.0 if on else 0.0


## How far away zombies hear it at the moment
func loudness() -> float:
	return lerpf(Config.CAR_NOISE_IDLE, Config.CAR_NOISE, minf(1.0, absf(speed) / Config.CAR_SPEED)) * (Config.MUFFLER if fitted.has("muffler") else 1.0) if runs() else 0.0


## wish: x to the right, y backwards, as from the keys. How far it turned
func drive(wish: Vector2, delta: float) -> float:
	var going := runs()
	var on_road := driver.ground() == "road"
	var most := Config.CAR_SPEED if on_road else Config.CHAINS_SPEED if fitted.has("chains") else Config.CAR_SPEED_SNOW
	var gas := -wish.y if going else 0.0
	if gas > 0:
		speed = move_toward(speed, most * gas, (Config.CAR_BRAKES if speed < 0 or speed > most else Config.CAR_GAINS) * delta)
	elif gas < 0:
		speed = move_toward(speed, -Config.CAR_BACK, (Config.CAR_BRAKES if speed > 0 else Config.CAR_GAINS) * delta)
	else:
		speed = move_toward(speed, 0.0, (Config.CAR_BRAKES if not going and wish.y != 0 else Config.CAR_ROLLS) * delta)
	# The faster, the wider the turns
	_steer = move_toward(_steer, wish.x, delta * (4.0 if wish.x != 0 else 6.0))
	var angle := _steer * lerpf(0.62, 0.16, minf(1.0, absf(speed) / Config.CAR_SPEED))
	var before := rotation.y
	rotation.y -= speed * tan(angle) / 2.6 * delta
	var ahead := -global_basis.z
	_flow = _flow.lerp(ahead * speed, 1.0 - exp(-(Config.CAR_GRIP if on_road else Config.CHAINS_GRIP if fitted.has("chains") else Config.CAR_GRIP_SNOW) * delta))
	velocity = Vector3(_flow.x, 0, _flow.z)
	var wanted := velocity.length()
	move_and_slide()
	global_position.y = 0.0
	velocity = get_real_velocity() * Vector3(1, 0, 1) # head-on, the engine only stops it and leaves the speed
	var lost := wanted - velocity.length()
	if get_slide_collision_count() > 0 and lost > 0.3:
		speed = signf(speed) * minf(absf(speed), absf(velocity.dot(ahead)))
		_flow = velocity
		if lost > Config.CAR_CRASH:
			suffer(((lost - Config.CAR_CRASH) * Config.CAR_CRASH_COSTS + 2.0) * (Config.RAM_CRASH if fitted.has("ram") else 1.0))
			if lost > Config.LEG_CRASH_FROM:
				driver._notice(driver.injuries.sprain(randf(), Config.LEG_CRASH))
			Sounds.play_at(self, global_position + Vector3.UP, "bash")
			Noises.make(get_tree(), global_position, Config.CAR_NOISE)
	_run_over()
	if going:
		fuel = maxf(0.0, fuel - (absf(speed) + 0.6) * delta / Config.CAN_LASTS)
		if fuel <= 0.0:
			driver.says.emit("The tank is empty")
	_noise -= delta
	if _noise <= 0:
		_noise = 0.6
		Noises.make(get_tree(), global_position, loudness())
	_sound(going)
	_turn_wheels(angle, delta)
	return rotation.y - before


func _sound(going: bool) -> void:
	if _engine.stream == null:
		_engine.stream = Sounds.loop("engine")
	if not going or _engine.stream == null:
		_engine.stop()
		return
	if not _engine.playing:
		_engine.play()
	var share := absf(speed) / Config.CAR_SPEED
	_engine.pitch_scale = lerpf(_engine.pitch_scale, 0.75 + share * 1.0, 0.12)
	_engine.volume_db = -9.0 + share * 6.0 - (6.0 if fitted.has("muffler") else 0.0)


func _turn_wheels(angle: float, delta: float) -> void:
	for i in 4:
		var turned := _wheels[i].get_meta("turned", 0.0) as float
		turned = fposmod(turned - speed * delta / 0.4, TAU)
		_wheels[i].set_meta("turned", turned)
		_wheels[i].basis = Basis(Vector3.UP, -angle if i < 2 else 0.0) * Basis(Vector3.RIGHT, turned)
	_body.rotation = _body.rotation.lerp(Vector3(0, 0, clampf(_steer * speed * 0.004, -0.06, 0.06)), 1.0 - exp(-6.0 * delta))


## Whoever is in the way of a fast car
func _run_over() -> void:
	if absf(speed) < Config.CAR_KILLS:
		return
	var from := global_position - _flow.normalized() * 2.0
	for zombie: Zombie in get_tree().get_nodes_in_group("zombies"):
		if gap_to(zombie.global_position) > 0.25 or zombie.state in [Zombie.State.DEAD, Zombie.State.DOWN, Zombie.State.STAGGER]:
			continue
		zombie.hurt(from, absf(speed) * Config.CAR_BLOWS * (Config.RAM_BLOWS if fitted.has("ram") else 1.0))
		if zombie.state == Zombie.State.DEAD:
			driver.killed += 1
		else:
			zombie.shove(from)
		_bump(float(zombie.traits.size), zombie.global_position)
	for animal: Animal in get_tree().get_nodes_in_group("animals"):
		if gap_to(animal.global_position) < 0.2:
			animal.hurt(from, 9)
			_bump(0.6, animal.global_position)


func _bump(size: float, at: Vector3) -> void:
	Sounds.play_at(self, at + Vector3.UP, "hit")
	var ram := fitted.has("ram") and speed > 0.0 # it is only in front
	suffer(Config.CAR_BUMP * pow(size, 4) * (Config.RAM_BUMP if ram else 1.0))
	speed *= clampf(1.0 - 0.14 * pow(size, 4) * (Config.RAM_SLOWS if ram else 1.0), 0.4, 1.0)


func suffer(amount: float) -> void:
	var before := condition
	condition = maxf(0.0, condition - amount)
	if driver == null:
		return
	if before > 0.0 and condition <= 0.0:
		driver.says.emit("The car breaks down. It no longer protects you!")
	elif before >= 30.0 and condition < 30.0:
		driver.says.emit("The car won't take much more")


## Meters from its side. 0 inside
func gap_to(at: Vector3) -> float:
	var here := global_transform.affine_inverse() * at
	return Vector2(maxf(0.0, absf(here.x) - HALF.x), maxf(0.0, absf(here.z) - HALF.z)).length()


## Where one can stand beside it, or INF when everything is blocked
func beside() -> Vector3:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = 1 | 8
	query.exclude = [get_rid()]
	for door in DOORS:
		var at := global_transform * door
		query.transform = Transform3D(Basis(), at + Vector3.UP * 1.0)
		if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			return at + Vector3.UP * 0.05
	return Vector3.INF


func _process(delta: float) -> void:
	_look -= delta
	if known or _look > 0 or world == null:
		return
	_look = 0.5
	var player := world.horde.player
	if player.global_position.distance_to(global_position) < Config.CAR_SEEN and player.sees(global_position, get_rid()):
		known = true
		player.says.emit("That car might run again. It is on your map now")


func to_dict() -> Dictionary:
	return {"car": true, "at": SaveGame.numbers(global_position), "turn": rotation.y, "battery": battery, "wheel": wheel, "fuel": fuel,
		"condition": condition, "known": known, "fitted": fitted.keys(), "trunk": trunk.bag.to_dict()}


func from_dict(data: Dictionary) -> void:
	battery = data.battery
	wheel = data.wheel
	fuel = float(data.fuel)
	condition = float(data.condition)
	known = data.known
	trunk.bag.from_dict(data.trunk)
	for what: String in data.get("fitted", []):
		fit(what)
	_show_parts()
