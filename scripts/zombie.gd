class_name Zombie
extends CharacterBody3D
## Nearly blind, and hunts by sound. It goes to the last thing it heard,
## and strikes at whoever it finds there.
##
## IDLE    wandering                LOOK     feeling around where a sound was
## HUNT    going to a sound         WINDUP   about to strike: the warning
## REST    after a strike           STAGGER  hit, for a moment
## DOWN    shoved over              DEAD     for good
## CLIMB   coming through a broken window, or over a wall
## LURK    lying in the snow until someone steps close

enum State { IDLE, LOOK, HUNT, WINDUP, REST, STAGGER, DOWN, DEAD, CLIMB, LURK }

const DEAF: Array[State] = [State.WINDUP, State.REST, State.STAGGER, State.DOWN, State.DEAD, State.CLIMB]

var state := State.IDLE
var kind := randi() % Figure.DEAD.size() # which clothes it wears
var sort := "plain"
var traits: Dictionary = Config.SORTS.plain
var lives: float = Config.ZOMBIE_LIVES
var slow := false # it isn't after anyone: it walks with a group, or along footprints
var goals: Array[Vector3] = [] # where it goes after this
var holds := {} # items it drops
var _tread := 0.0 # meters until its next step is heard
var _trail := -1 # the footprint it has come to
var _trail_end := -1 # it never goes back along them
var _sniff := randf()
var _scream := -1.0 # until it screams, below zero when it won't
var _hoarse := 0.0 # until it can again
var target := Vector3.ZERO
var player: Player
var grid: OpenWorld
var figure: Figure
var pace := randf_range(1.0 - Config.ZOMBIE_SPREAD, 1.0 + Config.ZOMBIE_SPREAD)
var _heard_late := false # something reached it while it couldn't react
var _timer := 0.0
var _path := PackedVector3Array()
var _need_path := false
var _partial := false # the way so far only leads to the next area
var _turn := 0.0 # where it faces
var _walking := false
var _change := randf_range(0.0, 4.0)
var _lit := 0.0
var _bash := 0.0
var _stuck := 0.0
var _patience := 0.0 # left for beating on something
var _goal := Vector3.INF # what the path leads to
var _on_stairs := false # it is on its way over them
var _climb_from := Vector3.ZERO
var _climb_to := Vector3.ZERO
var _climb_time := 1.0
var _climb_high := 0.95
var _mound: MeshInstance3D # the snow on one that lurks
var _moan := randf_range(1.0, 12.0)
var _slide := Vector3.ZERO # from a shove
var _dead_for := 0.0
var _shape := CollisionShape3D.new()


var of_horde := false # of the big one, which knows where you are


func _init() -> void:
	add_to_group("zombies")
	collision_layer = 2
	collision_mask = 1 | 2 | 4
	# Only the ground carries it. On each other's heads they would push each
	# other into the sky.
	platform_floor_layers = 1
	platform_wall_layers = 0
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING


## Before it goes into the world
func be(what: String) -> void:
	sort = what
	traits = Config.SORTS[what]
	lives = traits.lives
	pace *= traits.speed
	if sort == "lurker":
		state = State.LURK


func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.7
	_shape.shape = capsule
	_shape.position.y = 0.85
	add_child(_shape)
	figure = Figure.new(Figure.SORTS.get(sort, Figure.DEAD[kind]))
	figure.scale = Vector3.ONE * float(traits.size)
	add_child(figure)
	_turn = randf() * TAU
	floor_snap_length = 0.3
	if state == State.LURK:
		_lie_in_snow()


## Whoever was busy goes on with what it last heard.
func to_dict() -> Dictionary:
	return {
		"at": SaveGame.numbers(_climb_from if state == State.CLIMB else global_position), "turn": _turn, "lives": lives, "kind": kind, "sort": sort, "lurks": state == State.LURK, "holds": holds.duplicate(),
		"slow": slow, "horde": of_horde, "goals": goals.map(SaveGame.numbers),
		"after": SaveGame.numbers(target) if hunts() or _heard_late else null,
	}


func from_dict(data: Dictionary) -> void:
	_turn = float(data.turn)
	figure.rotation.y = _turn
	lives = float(data.lives)
	of_horde = data.get("horde", false)
	for id: String in data.get("holds", {}):
		holds[id] = int(data.holds[id])
	if state == State.LURK and not data.get("lurks", false):
		_leave_snow()
		state = State.IDLE
	if data.after != null:
		_go(SaveGame.vector(data.after))
		slow = data.get("slow", false)
		for goal: Array in data.get("goals", []):
			goals.append(SaveGame.vector(goal))


func hunts() -> bool:
	return state in [State.HUNT, State.WINDUP, State.REST, State.CLIMB]


## It isn't after anyone and hasn't heard anything.
func is_unaware() -> bool:
	return state in [State.IDLE, State.LURK] or (state == State.HUNT and slow)


## Whether someone at that place is behind it
func is_behind(at: Vector3) -> bool:
	return state == State.LURK or absf(angle_difference(_turn, atan2(global_position.x - at.x, global_position.z - at.z))) > Config.SILENT_ANGLE


func hear(at: Vector3, loudness: float) -> void:
	if state in [State.DEAD, State.LURK] or global_position.distance_to(at) > loudness:
		return
	if state in DEAF:
		target = at
		_heard_late = true
		return
	if state != State.HUNT or slow:
		Sounds.play_at(self, global_position + Vector3.UP * 1.6, "alert", _deep())
		if sort == "screamer" and _hoarse <= 0 and _scream < 0:
			_scream = Config.SCREAM_AFTER
		_go(at)
	else:
		_patience = Config.ZOMBIE_PATIENCE
		if target.distance_to(at) < 0.4:
			return
		target = at
		_need_path = true


## A blow. The last one kills.
func hurt(from: Vector3, blows := 1.0) -> void:
	if state == State.DEAD:
		return
	_leave_snow()
	_fall_back()
	lives -= blows
	target = from
	_heard_late = true
	if lives < 0.01:
		_die()
		return
	_slide = (global_position - from).normalized() * 2.0
	# A brute doesn't let a blow stop its strike.
	if state != State.DOWN and not (sort == "brute" and state == State.WINDUP):
		_enter(State.STAGGER, Config.ZOMBIE_STAGGER)


func shove(from: Vector3) -> void:
	if state in [State.DEAD, State.DOWN]:
		return
	_leave_snow()
	_fall_back()
	_scream = -1.0
	target = from
	_heard_late = true
	if sort == "brute": # too heavy to fall
		if state == State.WINDUP:
			return
		_slide = (global_position - from).normalized() * 2.0
		_enter(State.STAGGER, Config.ZOMBIE_STAGGER)
		return
	_slide = (global_position - from).normalized() * 4.5
	_enter(State.DOWN, Config.ZOMBIE_DOWN * traits.get("down", 1.0))


## Struck in a window, it drops back to where it came from.
func _fall_back() -> void:
	if state == State.CLIMB:
		global_position = _climb_from


static var _snow: Mesh


## A head and hands stick out, and it wheezes. Whoever looks and listens
## can go around it.
func _lie_in_snow() -> void:
	if _snow == null:
		var kit := MeshKit.new()
		Figure._ball(kit, Vector3(0, 0.05, 0.4), Vector3(1.0, 0.62, 1.7), Paints.snow())
		Figure._ball(kit, Vector3(0.25, 0.02, 0.95), Vector3(0.9, 0.36, 0.9), Paints.snow())
		_snow = kit.build()
	_moan = randf_range(0.2, 1.5)
	_mound = MeshInstance3D.new()
	_mound.mesh = _snow
	add_child(_mound)
	_mound.rotation.y = _turn
	figure.rotation.y = _turn
	figure.pose(true, 0.0, 10.0)


func _leave_snow() -> void:
	if _mound:
		_mound.queue_free()
		_mound = null


func _lurk(gap: float, delta: float) -> void:
	figure.pose(true, 0.0, delta)
	_mound.rotation.y = _turn
	figure.rotation.y = _turn
	_moan -= delta
	if gap < Config.LURK_WHEEZE and _moan <= 0:
		_moan = randf_range(1.8, 3.2)
		Sounds.play_at(self, global_position + Vector3.UP * 0.3, "wheeze")
	if gap < (Config.LURK_SNEAK if player.crouching else Config.LURK_WAKES) and not player.dead and _can_reach():
		Sounds.play_at(self, global_position + Vector3.UP, "alert")
		_leave_snow()
		target = player.global_position
		_heard_late = true
		_enter(State.DOWN, Config.LURK_RISES)


func _die() -> void:
	state = State.DEAD
	remove_from_group("zombies")
	collision_layer = 0
	collision_mask = 1
	Sounds.play_at(self, global_position + Vector3.UP, "fall")
	if not holds.is_empty():
		player.stand(Pile.new(holds), Vector3(global_position.x, 0, global_position.z), _turn)
		player.says.emit("Your old self is at rest. What they had lies here")


func _enter(next: State, time: float) -> void:
	figure.busy("")
	if next == State.STAGGER:
		figure.flinch()
	state = next
	_timer = time


func _go(at: Vector3) -> void:
	figure.busy("")
	state = State.HUNT
	_patience = Config.ZOMBIE_PATIENCE
	target = at
	_need_path = true
	_stuck = 0.0
	slow = false
	_trail = -1
	goals.clear()


## Goes somewhere without being after anyone, and then to the other places
func march(to: Vector3, then: Array[Vector3] = []) -> void:
	_go(to)
	slow = true
	goals = then


func _physics_process(delta: float) -> void:
	var gap := player.gap_from(global_position)
	if state == State.DEAD:
		_dead_for += delta
		_slide_on(delta)
		figure.pose(true, 0.0, delta)
		# Bodies are cleared away once nobody is near.
		if _dead_for > 60.0 and gap > 40.0:
			queue_free()
		return
	if state == State.LURK:
		_lurk(gap, delta)
		return
	if state == State.IDLE and gap > Config.ZOMBIE_SLEEP:
		return
	_timer -= delta
	_cry(delta)
	_notice(gap, delta)
	_look_for_prints(delta)
	var speed := 0.0
	if state == State.CLIMB:
		_climb(delta)
		return
	match state:
		State.IDLE:
			speed = _wander(delta)
			if gap < Config.ZOMBIE_TOUCH and _can_reach():
				_begin_strike()
		State.LOOK:
			speed = _wander(delta * 2.0) * 1.5
			if gap < Config.ZOMBIE_REACH + 0.4 and _can_reach():
				_begin_strike()
			elif _timer <= 0:
				state = State.IDLE
		State.HUNT:
			if gap < Config.ZOMBIE_REACH and _can_reach():
				_begin_strike()
			else:
				speed = _hunt(delta)
		State.WINDUP:
			_face(player.global_position, delta * 1.5)
			if _timer <= 0:
				if gap < Config.ZOMBIE_STRIKE and _can_reach():
					if player.hurt(Config.ZOMBIE_DAMAGE * traits.damage, global_position) and sort == "brute" and not player.dead:
						player._notice(player.injuries.sprain(randf(), Config.LEG_BRUTE))
				_enter(State.REST, Config.ZOMBIE_REST)
		_:
			if _timer <= 0:
				_recover()
	_move(speed, delta)
	figure.pose(state == State.DOWN and _timer > Figure.RISES * 0.8, _arms(), delta) # up again in time
	figure.rotation.y = lerp_angle(figure.rotation.y, _turn, 1.0 - exp(-9.0 * delta))
	figure.animate(Vector2(get_real_velocity().x, get_real_velocity().z).length() if speed > 0 else 0.0, false, true, delta)
	_groan(delta)
	_step_heard(Vector2(get_real_velocity().x, get_real_velocity().z).length(), gap, delta)


func _begin_climb(to: Vector3, seconds: float, high := 0.95) -> void:
	_climb_high = high
	_climb_from = global_position
	_climb_to = to
	_climb_time = seconds
	_enter(State.CLIMB, seconds)


func _climb(_delta: float) -> void:
	var share := 1.0 - clampf(_timer / _climb_time, 0.0, 1.0)
	global_position = _climb_from.lerp(_climb_to, smoothstep(0.25, 0.9, share)) + Vector3.UP * sin(share * PI) * _climb_high # over the sill
	velocity = Vector3.ZERO
	figure.pose(false, 1.0, _delta)
	figure.busy("ClimbUp_1m", share)
	figure.animate(0.0, false, true, _delta)
	if _timer <= 0:
		_heard_late = false
		_go(target)


## A screamer calls everyone around, unless it is stopped in time.
func _cry(delta: float) -> void:
	_hoarse -= delta
	if _scream < 0:
		return
	_scream -= delta
	if _scream < 0:
		_hoarse = Config.SCREAM_AGAIN
		Sounds.play_at(self, global_position + Vector3.UP * 1.6, "scream")
		for zombie: Zombie in get_tree().get_nodes_in_group("zombies"):
			if zombie != self and zombie.global_position.distance_to(global_position) < Config.SCREAM_REACH:
				zombie.hear(target, INF)


func _arms() -> float:
	return {State.HUNT: 0.75, State.WINDUP: 1.0, State.REST: 0.8, State.LOOK: 0.35}.get(state, 0.0)


func _begin_strike() -> void:
	if player.dead:
		return
	Sounds.play_at(self, global_position + Vector3.UP * 1.6, "lunge", _deep())
	target = player.global_position
	_enter(State.WINDUP, Config.ZOMBIE_WINDUP)
	figure.strike(Config.ZOMBIE_WINDUP)


## After a strike or a fall it goes on with what it last heard.
func _recover() -> void:
	if _heard_late or state == State.REST:
		_heard_late = false
		_go(target)
	else:
		_enter(State.LOOK, Config.ZOMBIE_SEARCH)


## The only thing it sees is a flashlight in its face.
func _notice(gap: float, delta: float) -> void:
	if state not in [State.IDLE, State.LOOK]:
		return
	var to_player := player.global_position - global_position
	var facing := absf(angle_difference(_turn, atan2(-to_player.x, -to_player.z))) < 1.4
	if gap < Config.LIGHT_REACH * lerpf(1.0, Config.STORM_HIDES, player.storm) and facing and player.lights(global_position) and _can_reach():
		_lit += delta
		if _lit > Config.LIGHT_TIME:
			_lit = 0.0
			hear(player.global_position, 1000.0)
	else:
		_lit = maxf(0.0, _lit - delta)


## A calm one that comes across footprints follows them.
func _look_for_prints(delta: float) -> void:
	_sniff -= delta
	if _sniff > 0 or player.tracks == null:
		return
	_sniff = Config.PRINTS_LOOK
	if state in [State.IDLE, State.LOOK] and _lit == 0.0:
		_follow(player.tracks.near(global_position))


## False when the footprints end here
func _follow(number: int) -> bool:
	var next := player.tracks.after(number) if number > _trail_end else Vector3.INF
	if next == Vector3.INF:
		return false
	march(next)
	_trail = number + 4
	_trail_end = number
	return true


## Nothing solid between the two
func _can_reach() -> bool:
	if absf(player.global_position.y - global_position.y) > 1.7:
		return false
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.1, player.global_position + Vector3.UP * 1.1, 1)
	if player.car:
		ray.exclude = [player.car.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _wander(delta: float) -> float:
	_change -= delta
	if _change <= 0:
		_walking = not _walking
		_turn += randf_range(-2.0, 2.0)
		_change = randf_range(1.0, 4.0) if _walking else randf_range(1.0, 6.0)
	if _walking and is_on_wall():
		_turn += PI * 0.7
		_change = 1.0
	return Config.ZOMBIE_WANDER * pace if _walking else 0.0


func _hunt(delta: float) -> float:
	var goal := target
	var stairs := grid.stairs_at(global_position)
	var up := stairs != null and stairs.level(global_position) > 0
	var there := grid.stairs_at(target)
	var floor_there := there.level(target) if there else 0
	if not up:
		stairs = there
	elif stairs != there: # it is after someone outside this house
		floor_there = 0
	if stairs and (up or floor_there > 0):
		if not up:
			var gap := _flat_gap(stairs.foot)
			_on_stairs = gap < 0.65 or (_on_stairs and gap < 1.4)
		var next := stairs.next(global_position, target, floor_there, _on_stairs)
		if next != Vector3.INF:
			_on_stairs = true
			return _walk_straight(next, delta)
		goal = stairs.foot
	if _on_stairs or goal != _goal:
		_on_stairs = false
		_goal = goal
		_need_path = true
	if _flat_gap(goal) < 0.6:
		_arrive()
		return 0.0
	if _need_path and grid.may_search():
		_need_path = false
		_partial = OpenWorld.tile_of(global_position) != OpenWorld.tile_of(goal)
		_path = PackedVector3Array([goal]) if grid.straight(global_position, goal) else grid.path(global_position, goal)
	while _path.size() > 1 and _flat_gap(_path[0]) < 0.35:
		_path.remove_at(0)
	if _path.is_empty() or (_path.size() == 1 and _flat_gap(_path[0]) < 0.6):
		if _partial:
			_need_path = true
		elif not _need_path:
			_arrive()
		return 0.0
	_face(_path[0], delta * 2.0)
	if _break_in(delta):
		return 0.0
	return _press_on(delta)


## On the stairs and upstairs, where there is no grid
func _walk_straight(to: Vector3, delta: float) -> float:
	if to == target and _flat_gap(to) < 0.6:
		_arrive()
		return 0.0
	_face(to, delta * 2.0)
	return _press_on(delta)


## Whoever can't get any further gives up after a while.
func _press_on(delta: float) -> float:
	var real := get_real_velocity()
	_stuck = _stuck + delta if Vector2(real.x, real.z).length() < 0.5 and _bash <= 0 else 0.0
	if _stuck > 2.5:
		_arrive()
	return Config.ZOMBIE_HUNT * pace * (Config.ZOMBIE_MARCH if slow else 1.0)


func _arrive() -> void:
	if not goals.is_empty():
		var next: Vector3 = goals.pop_front()
		march(next, goals.duplicate())
		return
	if _trail >= 0 and _follow(maxi(_trail_end + 1, player.tracks.near(global_position))):
		return
	_enter(State.LOOK, Config.ZOMBIE_SEARCH)
	_change = 0.0


## Beats on what is in the way, or climbs through a broken window.
## True while it does that instead of walking.
func _break_in(delta: float) -> bool:
	_bash -= delta
	if global_position.y > 1.7: # no doors up here
		return false
	var opening := _in_the_way()
	if opening == null:
		return false
	if not opening.holds():
		if not opening.is_window:
			return false
		_begin_climb(opening.far_side(global_position), Config.ZOMBIE_CLIMB)
		return true
	if sort == "climber" and opening is Wall and not grid.homestead.roofed(opening.far_side(global_position)):
		Sounds.play_at(self, global_position + Vector3.UP, "bash")
		_begin_climb(opening.far_side(global_position), Config.CLIMB_WALL, Homestead.HIGH + 0.2)
		return true
	_patience -= delta
	if _patience <= 0:
		_arrive()
	elif _bash <= 0:
		_bash = Config.DOOR_BASH_EVERY
		figure.strike(0.2)
		for i: int in traits.bash:
			if opening.holds():
				opening.bash()
		Noises.of_bashing(self)
	return true


func _in_the_way() -> Opening:
	for i in get_slide_collision_count():
		var thing := get_slide_collision(i).get_collider()
		var opening: Opening = thing.frame if thing is Door else thing as Opening
		if opening and opening.holds() and not opening.is_window and _leads_through(opening):
			return opening
	for i in mini(2, _path.size()):
		var opening := grid.opening_at(_path[i])
		if opening and _flat_gap(opening.global_position) < (0.75 if opening.is_window else 0.6) and (opening.is_window or opening.holds()) and _leads_through(opening):
			return opening
	return null


## Along a wall that was built one can also just walk by.
func _leads_through(opening: Opening) -> bool:
	if not opening is Wall:
		return true
	var back := opening.global_transform.affine_inverse()
	var side := signf((back * global_position).z)
	for i in mini(5, _path.size()):
		var next := back * _path[i]
		if signf(next.z) != side and absf(next.x) < 1.3:
			return true
	return false


func _flat_gap(at: Vector3) -> float:
	return Vector2(at.x - global_position.x, at.z - global_position.z).length()


func _face(at: Vector3, delta: float) -> void:
	var goal := atan2(global_position.x - at.x, global_position.z - at.z)
	_turn = lerp_angle(_turn, goal, 1.0 - exp(-7.0 * delta))


func _move(speed: float, delta: float) -> void:
	if speed == 0 and _slide.length() < 0.1 and is_on_floor():
		velocity = Vector3.ZERO
		return
	var way := Basis(Vector3.UP, _turn) * Vector3(0, 0, -speed)
	velocity = Vector3(way.x + _slide.x, minf(velocity.y, 0.0) - Config.GRAVITY * delta, way.z + _slide.z)
	move_and_slide()
	_slide *= exp(-6.0 * delta)


func _slide_on(delta: float) -> void:
	if _dead_for < 1.0:
		_move(0.0, delta)


func _groan(delta: float) -> void:
	_moan -= delta * (3.0 if hunts() else 1.0)
	if _moan <= 0:
		_moan = randf_range(6.0, 14.0)
		Sounds.play_at(self, global_position + Vector3.UP * 1.6, "growl" if hunts() else "moan", _deep())


## Large ones have a deep voice.
func _deep() -> float:
	return pow(float(traits.size), -1.5)


## Close by one hears its feet, also from behind.
func _step_heard(speed: float, gap: float, delta: float) -> void:
	_tread -= speed * delta
	if _tread > 0 or speed < 0.3:
		return
	_tread = 0.75 if speed < 1.7 else 1.5
	if gap < Config.TREAD_HEARD:
		Sounds.play_at(self, global_position, "shuffle", _deep())
