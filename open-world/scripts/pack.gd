class_name Pack
extends RefCounted
## A pack of wolves decides together. It roams, and when it smells someone in
## the open it howls and circles for a while: that is the time to light a
## fire, get inside or stand ready. Then they come one after the other. They
## never come close to a fire, and give up when half of them are dead.

enum Mode {ROAM, STALK, HUNT, FLEE}

var mode := Mode.ROAM
var wolves: Array[Wolf] = []
var many := 0 # at first
var at := Vector3.ZERO # around where they roam
var radius := 30.0 # of the circle
var turn := randf() * TAU
var _to := Vector3.ZERO
var _left := 0.0 # seconds of what they do
var _rests := 0.0 # until they look for someone again
var _bored := 0.0 # seconds they have waited beside a fire
var _howl := randf_range(20.0, 60.0)
var _next := 0.0 # until the next one attacks
var horde: Horde


func _init(of: Horde, where: Vector3) -> void:
	horde = of
	at = where
	_to = where


func add(wolf: Wolf) -> void:
	wolf.pack = self
	wolf.number = wolves.size()
	wolves.append(wolf)
	many += 1


## False when nobody is left
func update(delta: float) -> bool:
	wolves.assign(wolves.filter(func(w: Variant) -> bool: return is_instance_valid(w) and w.state != Animal.State.DEAD))
	if wolves.is_empty():
		return false
	var player := horde.player
	var gap := nearest()
	_rests -= delta
	_left -= delta
	_howl -= delta
	turn += delta * 0.22
	match mode:
		Mode.ROAM:
			_roam(delta)
			if player.dead or _rests > 0 or not in_the_open():
				return true
			if gap < lerpf(Config.WOLF_SMELLS, Config.WOLF_SMELLS_NIGHT, 1.0 if player.night else 0.0) * lerpf(1.0, Config.STORM_MUFFLE, player.storm):
				_stalk(Config.WOLF_CIRCLES)
				_bored = 0.0
				howl()
				var words := "Wolves howl in the %s. Find fire or a door" % Horde.side_of((wolves[0].global_position - player.global_position) * Vector3(1, 0, 1))
				player.wake(words)
				player.says.emit(words)
			elif _howl <= 0 and gap < 180.0:
				howl()
		Mode.STALK:
			var safe := is_held_off()
			radius = move_toward(radius, Config.WOLF_FIRE + 5.0 if safe else Config.WOLF_RING, delta * 2.0)
			if gave_up(gap):
				return true
			if safe:
				_left = maxf(_left, Config.WOLF_AGAIN) # whoever leaves the fire has a moment
				_bored += delta
				if _bored > Config.WOLF_PATIENCE:
					player.says.emit("The wolves lose patience and leave")
					leave()
			elif _left <= 0:
				mode = Mode.HUNT
				_next = 0.0
		Mode.HUNT:
			radius = move_toward(radius, Config.WOLF_RING * 0.75, delta * 2.0)
			if gave_up(gap):
				return true
			if is_held_off():
				_stalk(Config.WOLF_AGAIN)
				return true
			_next -= delta
			var busy := wolves.filter(func(w: Wolf) -> bool: return w.attacks()).size()
			if _next <= 0 and busy < (2 if many >= Config.WOLVES_IN_PAIRS else 1):
				var free := wolves.filter(func(w: Wolf) -> bool: return w.may_attack())
				if not free.is_empty():
					free.sort_custom(func(a: Wolf, b: Wolf) -> bool: return a.last_attack < b.last_attack)
					free[0].charge()
					_next = Config.WOLF_EVERY
		Mode.FLEE:
			if _left <= 0:
				mode = Mode.ROAM
				at = wolves[0].global_position
				_to = at
	return true


func _roam(delta: float) -> void:
	if at.distance_to(_to) < 1.0 or not horde.grid.is_free(_to):
		_to = OpenWorld.middle_of(wolves[0].home) + Vector3(randf_range(-110, 110), 0, randf_range(-110, 110))
	at = at.move_toward(_to, delta * 1.1)


func _stalk(seconds: float) -> void:
	mode = Mode.STALK
	radius = maxf(radius, 24.0)
	_left = seconds


func howl() -> void:
	_howl = randf_range(50.0, 110.0)
	Sounds.play_at(horde.player, wolves[0].global_position + Vector3.UP, "wolf")


func nearest() -> float:
	var least := INF
	for wolf in wolves:
		least = minf(least, wolf.global_position.distance_to(horde.player.global_position))
	return least


## They stay out of houses, walls, cars and towns.
func in_the_open() -> bool:
	var player := horde.player
	return player.car == null and player.place == Needs.Place.OUTSIDE and horde.grid.home_at(player.global_position).is_empty() \
		and horde.grid.kind_of(OpenWorld.tile_of(player.global_position)) not in ["town", "village"]


## A fire near the survivor, or a torch in the hand
func is_held_off() -> bool:
	return horde.player.has_torch() or not in_the_open() or fire_near(horde.player.global_position, Config.WOLF_FIRE)


func fire_near(where: Vector3, reach: float) -> bool:
	return horde.get_tree().get_nodes_in_group("campfires").any(func(fire: Campfire) -> bool:
		return fire.burns() and fire.global_position.distance_to(where) < reach)


## Out of reach, or in a town
func gave_up(gap: float) -> bool:
	var there := horde.grid.kind_of(OpenWorld.tile_of(horde.player.global_position))
	if horde.player.dead or gap > Config.WOLF_LOSES or there in ["town", "village"]:
		leave()
		return true
	return false


func leave() -> void:
	mode = Mode.FLEE
	_left = 6.0
	_rests = Config.WOLF_RESTS
	radius = 30.0


## By a shot, or a loud motor
func scare(seconds: float) -> void:
	if mode in [Mode.STALK, Mode.HUNT]:
		mode = Mode.FLEE
		_left = seconds
		_rests = 0.0
	radius = 30.0


func lost_one() -> void:
	var left := wolves.filter(func(w: Variant) -> bool: return is_instance_valid(w) and w.state != Animal.State.DEAD).size()
	if left > 0 and left * 2 <= many and mode != Mode.FLEE:
		horde.player.says.emit("The other wolves run")
		leave()


func threatens() -> bool:
	return mode in [Mode.STALK, Mode.HUNT]
