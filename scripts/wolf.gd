class_name Wolf
extends Animal
## One of a pack. It circles, runs in, crouches with a snarl, and leaps. The
## crouch is the moment to strike, shove or step aside.

enum Act {CIRCLE, CHARGE, CROUCH, LEAP, LANDED, BACK}

var pack: Pack
var number := 0
var act := Act.CIRCLE
var last_attack := 0.0 # in milliseconds
var _speed := 0.0
var _leap := Vector3.ZERO
var _legs: Array[MeshInstance3D] = []
var _bent := 0.0

static var _leg: Mesh


func _init() -> void:
	super("wolf")
	add_to_group("wolves")
	var box := (get_child(0) as CollisionShape3D).shape as BoxShape3D
	box.size = Vector3(0.5, 1.0, 1.3)
	get_child(0).position.y = 0.5
	if _leg == null:
		var kit := MeshKit.new()
		var fur := Paints.plain(Color(0.3, 0.31, 0.33))
		Figure._tube(kit, Vector3(0, 0.05, 0), Vector3(0, -0.28, 0.02), 0.07, 0.042, fur)
		Figure._tube(kit, Vector3(0, -0.26, 0.02), Vector3(0, -0.5, 0.02), 0.042, 0.032, fur)
		Figure._ball(kit, Vector3(0, -0.51, -0.02), Vector3(0.08, 0.06, 0.13), Paints.plain(Color(0.16, 0.16, 0.17)))
		_leg = kit.build()
	for z: float in [-0.36, 0.36]:
		for x: float in [-0.12, 0.12]:
			var leg := MeshInstance3D.new()
			leg.mesh = _leg
			leg.position = Vector3(x, 0.54, z)
			_model.add_child(leg)
			_legs.append(leg)


static func shape_of(kit: MeshKit) -> void:
	var fur := Paints.plain(Color(0.33, 0.34, 0.36))
	var back := Paints.plain(Color(0.2, 0.2, 0.22))
	var pale := Paints.plain(Color(0.6, 0.59, 0.56))
	var black := Paints.plain(Color(0.05, 0.05, 0.05), 0.4)
	Figure._ball(kit, Vector3(0, 0.66, -0.26), Vector3(0.38, 0.5, 0.66), fur) # chest
	Figure._ball(kit, Vector3(0, 0.64, 0.22), Vector3(0.31, 0.38, 0.72), fur)
	Figure._ball(kit, Vector3(0, 0.79, 0.0), Vector3(0.24, 0.24, 1.0), back)
	Figure._ball(kit, Vector3(0, 0.82, -0.46), Vector3(0.33, 0.4, 0.42), back) # mane
	Figure._ball(kit, Vector3(0, 0.66, -0.52), Vector3(0.26, 0.34, 0.22), pale)
	Figure._ball(kit, Vector3(0, 0.93, -0.7), Vector3(0.25, 0.23, 0.29), fur) # head
	kit.box(Vector3(0, 0.88, -0.88), Vector3(0.105, 0.095, 0.24), fur, Basis(Vector3.RIGHT, -0.12))
	kit.box(Vector3(0, 0.835, -0.86), Vector3(0.085, 0.04, 0.2), pale)
	Figure._ball(kit, Vector3(0, 0.905, -1.0), Vector3(0.055, 0.045, 0.05), black)
	var eye := _eyes()
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * 0.075, 1.07, -0.65), Vector3(0.075, 0.15, 0.04), back, Basis(Vector3.BACK, -side * 0.15))
		Figure._ball(kit, Vector3(side * 0.07, 0.955, -0.82), Vector3(0.035, 0.03, 0.03), eye)
		Figure._ball(kit, Vector3(side * 0.12, 0.6, 0.38), Vector3(0.16, 0.32, 0.3), fur) # thighs
	Figure._ball(kit, Vector3(0, 0.56, 0.7), Vector3(0.13, 0.14, 0.5), back) # tail
	Figure._ball(kit, Vector3(0, 0.5, 0.88), Vector3(0.09, 0.1, 0.2), pale)


static var _eye: StandardMaterial3D


static func _eyes() -> StandardMaterial3D:
	if _eye == null:
		_eye = Paints.glow(Color(1.0, 0.75, 0.2), 1.6)
	return _eye


## Only what is as loud as a shot or a motor
func hear(_at: Vector3, loudness: float) -> void:
	if state != State.DEAD and pack and loudness > Config.WOLF_FEARS_NOISE and global_position.distance_to(_at) < loudness:
		pack.scare(Config.WOLF_SCARED)


func hurt(from: Vector3, blows := 1.0) -> void:
	if state == State.DEAD:
		return
	super(from, blows)
	if state == State.DEAD:
		remove_from_group("wolves")
		var there := grid.state(home)
		there.wolves_gone = int(there.get("wolves_gone", 0)) + 1
		there.wolves_at = grid.clock.total()
		if pack:
			pack.lost_one()
	else:
		Sounds.play_at(self, global_position + Vector3.UP * 0.7, "yelp")
		_back_off()


func _flee(_from: Vector3) -> void:
	pass # the pack decides


func shove(from: Vector3) -> void:
	if state == State.DEAD:
		return
	Sounds.play_at(self, global_position + Vector3.UP * 0.7, "yelp")
	var away := ((global_position - from) * Vector3(1, 0, 1)).normalized() * 1.4
	if _is_open(global_position + away):
		global_position += away
	_back_off()


func attacks() -> bool:
	return act in [Act.CHARGE, Act.CROUCH, Act.LEAP, Act.LANDED]


func may_attack() -> bool:
	return act == Act.CIRCLE


func charge() -> void:
	act = Act.CHARGE
	last_attack = Time.get_ticks_msec()
	_timer = 6.0


func _back_off() -> void:
	act = Act.BACK
	_timer = Config.WOLF_BACK


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	var player := pack.horde.player
	var to := (player.global_position - global_position) * Vector3(1, 0, 1)
	var gap := to.length()
	_timer -= delta
	if attacks() and act != Act.LEAP and pack.mode != Pack.Mode.HUNT:
		_back_off()
	var goal := global_position
	var fast := 0.0
	match act:
		Act.CHARGE:
			goal = player.global_position
			fast = Config.ANIMALS.wolf.speed
			if gap < Config.WOLF_LEAPS_FROM and absf(player.global_position.y - global_position.y) < 1.0 and player.sees(global_position):
				act = Act.CROUCH
				_timer = Config.WOLF_CROUCH
				Sounds.play_at(self, global_position + Vector3.UP * 0.7, "snarl")
			elif _timer <= 0:
				_back_off()
		Act.CROUCH:
			if _timer > Config.WOLF_AIMS:
				_turn = lerp_angle(_turn, atan2(-to.x, -to.z), 1.0 - exp(-10.0 * delta))
			if _timer <= 0:
				act = Act.LEAP
				_timer = Config.WOLF_LEAP
				_leap = Basis(Vector3.UP, _turn) * Vector3(0, 0, -Config.WOLF_LEAP_FAR / Config.WOLF_LEAP)
		Act.LEAP:
			var step := _leap * delta
			if _is_open(global_position + step):
				global_position += step
			_model.position.y = sin(clampf(_timer / Config.WOLF_LEAP, 0, 1) * PI) * 0.45
			if gap < Config.WOLF_BITES:
				player.hurt(Config.WOLF_DAMAGE, global_position, "The wolves got you")
				_back_off()
			elif _timer <= 0:
				act = Act.LANDED
				_timer = Config.WOLF_LANDS
		Act.LANDED:
			if _timer <= 0:
				_back_off()
		Act.BACK:
			goal = global_position - to.normalized() * 5.0
			fast = 6.5 if gap < pack.radius else 0.0
			if _timer <= 0:
				act = Act.CIRCLE
		_:
			match pack.mode:
				Pack.Mode.ROAM:
					goal = pack.at + Vector3(3.0, 0, 0).rotated(Vector3.UP, number * 2.4) * (1.0 + number * 0.3)
					fast = clampf(goal.distance_to(global_position) - 1.0, 0.0, 5.0)
				Pack.Mode.FLEE:
					goal = global_position - to.normalized() * 8.0
					fast = 8.0 if gap < 60.0 else 0.0
				_:
					goal = player.global_position + Vector3(pack.radius, 0, 0).rotated(Vector3.UP, pack.turn + number * TAU / maxi(pack.wolves.size(), 1))
					fast = clampf(goal.distance_to(global_position) * 1.4, 0.0, 7.5)
	if act != Act.LEAP:
		_model.position.y = move_toward(_model.position.y, 0.0, delta * 2.0)
		_run(goal, fast, delta)
	_move_legs(delta)
	if act == Act.CIRCLE and pack.threatens() and fast < 1.0:
		_turn = lerp_angle(_turn, atan2(-to.x, -to.z), 1.0 - exp(-4.0 * delta))
	rotation.y = lerp_angle(rotation.y, _turn, 1.0 - exp(-10.0 * delta))


func _is_open(at: Vector3) -> bool:
	return grid.is_free(at) and grid.home_at(at).is_empty()


## Towards a point, around whatever stands in the way, and never to a fire
func _run(goal: Vector3, fast: float, delta: float) -> void:
	_speed = move_toward(_speed, fast, delta * 16.0)
	if _speed < 0.2:
		return
	var way := (goal - global_position) * Vector3(1, 0, 1)
	if way.length() < 0.3:
		return
	way = way.normalized()
	for other in pack.wolves: # not on top of each other
		if other != self and is_instance_valid(other):
			var apart := (global_position - other.global_position) * Vector3(1, 0, 1)
			if apart.length() < 1.3 and apart.length() > 0.01:
				way += apart.normalized() * (1.3 - apart.length())
	way = way.normalized()
	for aside: float in [0.0, 0.4, -0.4, 0.9, -0.9, 1.5, -1.5, 2.2, -2.2]:
		var try := way.rotated(Vector3.UP, aside if number % 2 else -aside)
		if _is_open(global_position + try * 0.9) and not _burns(global_position + try * 0.9) and not _shoves(global_position + try * 0.2):
			global_position += try * minf(_speed * delta, 0.5)
			_turn = lerp_angle(_turn, atan2(-try.x, -try.z), 1.0 - exp(-9.0 * delta))
			return


## It would push the survivor along.
func _shoves(at: Vector3) -> bool:
	var there := pack.horde.player.global_position
	var gap := Vector2(there.x - at.x, there.z - at.z).length()
	return gap < Config.WOLF_APART and gap < Vector2(there.x - global_position.x, there.z - global_position.z).length()


func _burns(at: Vector3) -> bool:
	for fire: Campfire in get_tree().get_nodes_in_group("campfires"):
		var gap := fire.global_position.distance_to(at)
		if gap < Config.WOLF_FIRE and fire.burns() and gap < fire.global_position.distance_to(global_position):
			return true
	return false


func _move_legs(delta: float) -> void:
	_hop += _speed * delta * 3.4
	var wide := clampf(_speed * 0.14, 0.0, 0.8)
	var gallop := _speed > 4.5
	_bent = move_toward(_bent, 1.0 if act == Act.CROUCH else 0.0, delta * 6.0)
	for i in 4:
		var shift: float = (0.0 if i < 2 else 2.4) + (i % 2) * 0.5 if gallop else (0.0 if i in [0, 3] else PI)
		_legs[i].rotation.x = 0.9 * (-1.0 if i < 2 else 1.0) * -1.0 if act == Act.LEAP else sin(_hop + shift) * wide
		_legs[i].scale.y = 1.0 - _bent * 0.35
	_model.position.y = maxf(_model.position.y, 0.0)
	if act != Act.LEAP:
		_model.position.y = absf(sin(_hop * 0.5)) * 0.06 * wide
	_model.position.y -= _bent * 0.17
	_model.rotation.x = -_bent * 0.1 if act != Act.LEAP else 0.12


func prompt(_player: Player) -> String:
	return "Hold E: take the meat and the hide"


func _count_as_hunted(_player: Player) -> void:
	pass # that was when it died
