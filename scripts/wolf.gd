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
var _bent := 0.0


func _init() -> void:
	super("wolf")
	add_to_group("wolves")
	var box := (get_child(0) as CollisionShape3D).shape as BoxShape3D
	box.size = Vector3(0.5, 1.0, 1.3)
	get_child(0).position.y = 0.5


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
	var swings := range(4).map(func(i: int) -> float:
		var shift: float = (0.0 if i < 2 else 2.4) + (i % 2) * 0.5 if gallop else (0.0 if i in [0, 3] else PI)
		return (0.95 if i < 2 else -0.95) if act == Act.LEAP else sin(_hop + shift) * wide)
	_beast.pose(swings, _bent, 0.0, -0.9 * clampf(_speed * 0.2 + _bent, 0.0, 1.0))
	_model.position.y = maxf(_model.position.y, 0.0)
	if act != Act.LEAP:
		_model.position.y = absf(sin(_hop * 0.5)) * 0.06 * wide
	_model.position.y -= _bent * 0.17
	_model.rotation.x = -_bent * 0.1 if act != Act.LEAP else 0.12


func prompt(_player: Player) -> String:
	return "Hold E: take the meat and the hide"


func _count_as_hunted(_player: Player) -> void:
	pass # that was when it died
