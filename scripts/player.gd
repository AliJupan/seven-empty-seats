class_name Player
extends CharacterBody3D
## The survivor: walking, the camera behind them, doors and fighting.

signal was_hurt
signal died
signal says(text: String)
signal opens(chest: Chest)
signal listens # to the radio
signal picks_place # the backpack must get out of the way
signal wants_to_build # with the hammer in the hand
signal practised(id: String, new_level: bool) # a skill

var stamina := Stamina.new()
var figure := Figure.new()
var camera := Camera3D.new()
var crouching := false
var running := false
var look := Vector2(0, -0.12) # turn, tilt
var skills := Skills.new()
var most_health := Config.HEALTH
var health := Config.HEALTH
var needs := Needs.new()
var injuries := Injuries.new()
var weapon := "crowbar" # what is in the hand. The crowbar is always there
var bag := Bag.new()
var wear := {} # weapon -> blows since it was new or mended
const PACKS: Array[String] = ["pack", "rucksack"] # one of them can be worn. The bigger one first

static var packed := false # tests begin with a rucksack

var gear := {} # what is worn for good
var without_pack := 0 # places searched in vain for a rucksack
var place := Needs.Place.OUTSIDE # set by the world
var night := false
var storm := 0.0 # 0 calm, 1 a full blizzard
var tracks: Tracks = null
var hour := 8.0
var now := 0.0 # seconds since the first midnight
var _bedside := Vector3.ZERO
var bag_open := false
var sleeping := false
var car: Car = null # while one sits in it
var placing: Placing = null # while a place for something is being chosen
var work := 0.0 # seconds spent on what E is held for
var died_of := ""
var _working_on: Node3D = null
var _must_release := false
var _nailing := false
var _swings := false # the button is held for one blow after another
var torch_up := false # one burns in the left hand
var _tool := "" # in the hand for a while, instead of the weapon
var _shoved := 0.0 # seconds until the next shove
var _kick := 0.0 # the camera feels a blow
var _taking_down := false
var _near := {} # group -> what is close by
var dead := false
var killed := 0
var noise := 0.0 # how far the last steps could be heard
var _since_hurt := 100.0
var _wait := 0.0 # until the next blow or shove
var _lands := 0.0 # until a blow that has begun hits
var _step := 0.0
var _fell := 0.0 # speed of falling
var _arm := SpringArm3D.new()
var torch_left := Config.TORCH_LASTS # seconds, of the one that burns
var _torch := SpotLight3D.new()
var _flame := OmniLight3D.new() # of a torch in the hand
var _shape := CollisionShape3D.new()


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 8
	platform_floor_layers = 1
	platform_wall_layers = 0
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.75
	_shape.shape = capsule
	_shape.position.y = 0.875
	add_child(_shape)
	add_child(figure)
	if packed:
		gear.rucksack = true
	grow_bag()
	bag.changed.connect(func() -> void:
		if weapon != "crowbar" and bag.count(weapon) == 0:
			hold("crowbar")
		if bag.count("torch") == 0:
			torch_up = false
		figure.carry_pack(pack() != ""))
	floor_snap_length = 0.3

	_arm.top_level = true
	_arm.spring_length = Config.CAMERA_DISTANCE
	_arm.margin = 0.1
	_arm.collision_mask = 1
	var ball := SphereShape3D.new()
	ball.radius = 0.18
	_arm.shape = ball
	_arm.add_excluded_object(get_rid())
	add_child(_arm)
	camera.fov = 68
	camera.far = 1200
	camera.near = 0.08
	_arm.add_child(camera)
	camera.make_current()

	_torch.position = Vector3(0.28, 1.25, -0.25)
	_torch.light_color = Color(1.0, 0.86, 0.62)
	_torch.light_energy = 6.0
	_torch.spot_range = 26.0
	_torch.spot_angle = 27.0
	_torch.spot_attenuation = 0.8
	_torch.shadow_enabled = true
	_torch.visible = false
	add_child(_torch)
	_flame.light_color = Color(1.0, 0.62, 0.28)
	_flame.light_energy = 2.6
	_flame.omni_range = 11.0
	_flame.shadow_enabled = true
	_flame.position = Vector3(0.3, 1.5, -0.7)
	_flame.visible = false
	add_child(_flame)
	_place_camera(1.0)


func _unhandled_input(event: InputEvent) -> void:
	if dead or bag_open or sleeping:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look.x -= event.relative.x * Config.MOUSE_SPEED * Settings.mouse
		look.y = clampf(look.y - event.relative.y * Config.MOUSE_SPEED * Settings.mouse, -1.25, 0.9)
	elif car and event.is_action_pressed("use"):
		get_out()
	elif car and event.is_action_pressed("light"):
		car.shine(not car.lights_on)
	elif car and not (event.is_action_pressed("eat") or event.is_action_pressed("bandage")):
		return
	elif placing:
		_place_with(event)
	elif event.is_action_pressed("use"):
		var thing := thing_in_reach()
		if thing and thing.time() == 0:
			thing.use(self)
			_must_release = true
	elif event.is_action_pressed("eat"):
		var meal := bag.meal(100.0 - needs.food)
		if needs.food > 92.0:
			says.emit("You aren't hungry")
		elif meal == "":
			says.emit("You have nothing to eat")
		else:
			consume(meal)
	elif event.is_action_pressed("bandage"):
		if bag.count("bandage") == 0:
			says.emit("You have no bandage")
		consume("bandage")
	elif event.is_action_pressed("light"):
		_torch.visible = not _torch.visible
	elif event.is_action_pressed("hit"):
		_swings = weapon not in ["bow", "pistol"]
		hit()
	elif event.is_action_pressed("weapon"):
		_next_weapon()
	elif event.is_action_pressed("torch"):
		raise_torch(not torch_up)
	elif event.is_action_pressed("shove"):
		shove()
	elif event.is_action_pressed("turn"):
		if can_build():
			wants_to_build.emit()
		elif weapon != "hammer":
			says.emit("To build, take a hammer in your hand" if bag.count("hammer") > 0 else "To build you need a hammer. Make one from a log and a stone")


func _physics_process(delta: float) -> void:
	if dead:
		figure.pose(true, 0.0, delta)
		_place_camera(1.0 - exp(-4.0 * delta))
		return
	_wait -= delta
	_since_hurt += delta
	_live(delta)
	if dead:
		return
	_burn_torch(delta)
	if sleeping:
		figure.pose(true, 0.0, delta)
		_place_camera(1.0 - exp(-4.0 * delta))
		return
	if car:
		_ride(delta)
		return
	figure.pose(false, 0.0, delta)
	_work(delta)
	_take_tool()
	_shoved = maxf(0.0, _shoved - delta)
	_swings = _swings and Input.is_action_pressed("hit") and not bag_open and placing == null
	if _swings:
		hit()
	_heal(delta)
	if _lands > 0:
		_lands -= delta
		if _lands <= 0:
			_land_blow()
	var wish := Input.get_vector("left", "right", "forward", "back")
	if work > 0 or bag_open:
		wish = Vector2.ZERO
	crouching = Input.is_action_pressed("sneak")
	running = stamina.update(Input.is_action_pressed("run") and not crouching and wish != Vector2.ZERO, delta)
	var speed := Config.SNEAK_SPEED if crouching else Config.RUN_SPEED * skills.value("runner", "speed") * injuries.legs() if running else Config.WALK_SPEED
	var way := Basis(Vector3.UP, look.x) * Vector3(wish.x, 0, wish.y) * speed
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(way, Config.ACCELERATION * delta)
	velocity = Vector3(flat.x, velocity.y - Config.GRAVITY * delta, flat.z)
	if is_on_floor() and Input.is_action_just_pressed("jump") and not crouching:
		velocity.y = Config.JUMP_SPEED
	_fell = velocity.y
	var flew := not is_on_floor()
	move_and_slide()
	if flew and is_on_floor() and _fell < -3.0:
		_sound_step(Config.NOISE_LAND)
		if _fell < -Config.LEG_FALL:
			_notice(injuries.sprain(0.0, 1.0))

	var real := Vector3(velocity.x, 0, velocity.z).length()
	_make_steps(real, delta)
	if _torch.visible or _wait > 0 or placing or work > 0:
		_turn_to(look.x, delta) # light and blows go where you look
	elif real > 0.3:
		_turn_to(atan2(-velocity.x, -velocity.z), delta)
	figure.busy(_work_move(), fposmod(work, HAMMERS) / HAMMERS if placing or _nailing or _taking_down else work_share())
	figure.animate(real, crouching, is_on_floor(), delta)
	_place_camera(1.0 - exp(-14.0 * delta))


## In the hand and burning: wolves keep away from it.
func has_torch() -> bool:
	return (weapon == "torch" or torch_up) and _tool == "" and car == null and not sleeping and not dead


func _burn_torch(delta: float) -> void:
	_flame.visible = has_torch()
	if not has_torch():
		return
	_flame.light_energy = 2.6 * (1.0 + 0.16 * sin(Time.get_ticks_msec() * 0.013) * sin(Time.get_ticks_msec() * 0.0047))
	_flame.position = Basis(Vector3.UP, figure.rotation.y) * Vector3(-0.3 if torch_up else 0.3, 1.5, -0.7)
	torch_left -= delta * lerpf(1.0, Config.TORCH_STORM, storm)
	if torch_left > 0:
		return
	torch_left = Config.TORCH_LASTS
	bag.take("torch")
	says.emit("Your torch has burnt out" + (". You light the next one" if bag.count("torch") > 0 else ""))


func _heal(delta: float) -> void:
	if _since_hurt > Config.HEAL_AFTER and needs.heals() and injuries.fever <= 0:
		health = minf(most_health, health + Config.HEAL * skills.value("survivor", "healing") * delta)


# In a car

func get_in(what: Car) -> void:
	stop_placing()
	car = what
	work = 0.0
	_lands = 0.0
	_must_release = true
	_torch.visible = false
	velocity = Vector3.ZERO
	_shape.disabled = true
	collision_layer = 0
	figure.hold("")
	look = Vector2(car.rotation.y, -0.16)
	_arm.spring_length = Config.CAR_CAMERA
	_arm.add_excluded_object(car.get_rid())
	car.take_seat(self)
	if night:
		car.shine(true)
	_sit(0.0)


func get_out(in_any_case := false) -> void:
	if car == null:
		return
	if absf(car.speed) > 3.0 and not in_any_case:
		says.emit("Stop first")
		return
	var at := car.beside()
	if at == Vector3.INF:
		if not in_any_case:
			says.emit("The doors are blocked. Drive on a little")
			return
		at = car.global_transform * Car.DOORS[0]
	var left_car := car
	car = null
	left_car.leave_seat()
	_arm.remove_excluded_object(left_car.get_rid())
	_arm.spring_length = Config.CAMERA_DISTANCE
	_shape.disabled = false
	collision_layer = 4
	figure.busy("")
	figure.hold(weapon)
	global_position = at
	velocity = Vector3.ZERO
	_must_release = true
	Sounds.play_at(self, at + Vector3.UP, "door")


func _ride(delta: float) -> void:
	_heal(delta)
	stamina.rest()
	crouching = false
	running = false
	var wish := Input.get_vector("left", "right", "forward", "back") if not bag_open else Vector2.ZERO
	look.x += car.drive(wish, delta) # the view turns with it
	noise = car.loudness()
	_sit(delta)


func _sit(delta: float) -> void:
	global_position = car.global_transform * Car.SEAT
	figure.rotation.y = car.rotation.y
	figure.busy("Driving_Loop", 0.0)
	figure.pose(false, 0.0, delta)
	figure.animate(0.0, false, true, delta)
	_place_camera(1.0)


## How far zombies have to reach. The car around you is large.
func gap_from(at: Vector3) -> float:
	return car.gap_to(at) + 0.5 if car else global_position.distance_to(at)


## Into bed, if it is late and nobody is after you
func lie_down(at: Vector3, turn: float) -> void:
	if hour < Config.SLEEP_FROM and hour >= Config.SLEEP_UNTIL:
		says.emit("You aren't tired before evening")
	elif someone_comes():
		says.emit("Not now. Something is after you")
	elif needs.food <= Config.SLEEP_FOOD:
		says.emit("You are too hungry to sleep")
	elif needs.warmth <= Config.SLEEP_COLD + 5.0:
		says.emit("It is too cold to sleep")
	else:
		sleeping = true
		figure.asleep = true
		figure.hold("")
		_bedside = global_position
		figure.rotation.y = turn + PI # the head on the pillow
		global_position = at + Basis(Vector3.UP, turn) * Vector3(0, 0, Figure.LIES + 0.2)
		velocity = Vector3.ZERO
		_torch.visible = false


func _notice(news: String) -> void:
	if news != "":
		says.emit(news)


## Wounds that go on by themselves
func _suffer(delta: float) -> void:
	_notice(injuries.update(needs, place, delta))
	var least := most_health * Config.FEVER_LEAVES
	if injuries.fever > 0 and health > least:
		health = maxf(least, health - Config.FEVER_COSTS * delta)


func wake(why: String) -> void:
	if not sleeping:
		return
	sleeping = false
	figure.asleep = false
	figure.hold(weapon)
	_must_release = true
	global_position = _bedside
	says.emit(why)


func someone_comes() -> bool:
	return get_tree().get_nodes_in_group("zombies").any(func(zombie: Zombie) -> bool:
		return zombie.hunts() and zombie.global_position.distance_to(global_position) < Config.SLEEP_WAKES) \
		or place == Needs.Place.OUTSIDE and get_tree().get_nodes_in_group("wolves").any(func(wolf: Wolf) -> bool:
			return wolf.pack.threatens() and wolf.global_position.distance_to(global_position) < Config.SLEEP_WAKES)


## What sleeping does in that many seconds. The world calls this.
func sleep_on(delta: float) -> void:
	stamina.rest()
	var lost := needs.update(place, night, false, delta, Config.SLEEP_HUNGER)
	_suffer(delta)
	if needs.heals() and injuries.fever <= 0:
		health = minf(most_health, health + Config.HEAL * skills.value("survivor", "healing") * delta)
	if lost > 0 or needs.warmth <= Config.SLEEP_COLD:
		wake("You wake up from the cold")
	elif needs.food <= Config.SLEEP_FOOD:
		wake("You wake up hungry")
	elif someone_comes():
		wake("You wake up. Something is coming!")
	elif hour >= Config.SLEEP_UNTIL and hour < Config.SLEEP_FROM:
		wake("You slept until morning")


func hit() -> void:
	if dead or work > 0 or _wait > 0:
		return
	if weapon == "pistol":
		_shoot()
		return
	if weapon == "bow" and bag.count("arrow") == 0:
		says.emit("You have no arrows left")
		return
	var gathers := weapon != "bow" and to_gather() != null and _in_front(_arms().reach, _arms().angle).is_empty()
	if not stamina.spend(_arms().breath * skills.value("fighter", "breath") * (Config.GATHER_BREATH if gathers else 1.0)):
		return
	if weapon == "bow":
		_wait = _arms().wait * injuries.fingers()
		_lands = Config.BOW_DRAW
		figure.aim()
		Sounds.play_at(self, global_position + Vector3.UP * 1.4, "creak")
		return
	_wait = maxf(_arms().wait, Config.GATHER_WAIT if gathers else 0.0) * injuries.fingers()
	_lands = _arms().lands
	if gathers and two_handed():
		figure.chop(_lands)
	else:
		figure.strike(_lands, weapon)
	Sounds.play_at(self, global_position + Vector3.UP * 1.4, "swing")


## Boards are nailed with the hammer, whatever else one holds.
func _take_tool() -> void:
	var tool := "hammer" if work > 0 and _nailing else ""
	if tool != _tool:
		_tool = tool
		figure.hold(tool if tool != "" else weapon)
	figure.hold_left("torch" if torch_up and has_torch() else "")


## A torch in the left hand, beside a weapon for one hand
func raise_torch(on: bool) -> void:
	if dead or on == torch_up:
		return
	if on and bag.count("torch") == 0:
		says.emit("You have no torch")
		return
	if on and two_handed():
		says.emit("Your %s takes both hands" % Items.ALL[weapon].name.to_lower())
		return
	if on and weapon == "torch":
		hold("crowbar")
	torch_up = on
	says.emit("A torch in your left hand" if on else "You put the torch away")


func two_handed() -> bool:
	return _arms().hands == 2


## A blow has met something.
func _feel_hit(at: Vector3, kind: String, strong := 1.0) -> void:
	figure.jolt()
	_kick = 0.02 * strong
	Spray.burst(self, at, ((global_position - at) * Vector3(1, 0, 1)).normalized() + Vector3.UP * 0.7, kind)


func _arms() -> Dictionary:
	return Config.WEAPONS[weapon]


func hold(what: String) -> void:
	weapon = what
	_lands = 0.0
	if torch_up and (two_handed() or what == "torch"):
		torch_up = false
	figure.hold("" if car else what)


func _next_weapon() -> void:
	var mine: Array = Config.WEAPONS.keys().filter(func(id: String) -> bool: return id == "crowbar" or bag.count(id) > 0)
	hold(mine[(mine.find(weapon) + 1) % mine.size()])
	says.emit(("In both hands: " if two_handed() else "In your hand: ") + _name_of(weapon) if mine.size() > 1 else "You only have the crowbar")


func _name_of(id: String) -> String:
	return Items.ALL[id].name if Items.ALL.has(id) else id.capitalize()


## One round to where the camera looks. Everyone around hears it.
func _shoot() -> void:
	_wait = _arms().wait
	if not bag.take("rounds"):
		Sounds.play_at(self, global_position + Vector3.UP * 1.3, "click")
		says.emit("You have no rounds left")
		return
	figure.aim()
	_turn_to(look.x, 1.0)
	var hand := global_position + Vector3.UP * 1.35
	var goal := _aimed_at()
	var passed: Array[Opening] = []
	var hit_it := _look_through(hand, goal + (goal - hand).normalized() * 0.3, 3, passed)
	for opening in passed:
		opening.pierce()
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.8, 0.5)
	flash.light_energy = 6.0
	flash.omni_range = 9.0
	get_parent().add_child(flash)
	flash.global_position = hand + (goal - hand).normalized() * 0.8
	get_tree().create_timer(0.06).timeout.connect(flash.queue_free)
	Sounds.play_at(self, hand, "shot")
	if hit_it and hit_it.collider is Zombie:
		_strike(hit_it.collider, _arms().blows)
	elif hit_it and hit_it.collider is Animal:
		hit_it.collider.hurt(global_position, _arms().blows)
	Noises.make(get_tree(), global_position, Config.NOISE_SHOT)


## What the middle of the screen points at, starting beside the survivor
func _aimed_at() -> Vector3:
	var ahead := -camera.global_basis.z
	var from := camera.global_position + ahead * (Config.CAMERA_DISTANCE * 0.95)
	var to := camera.global_position + ahead * float(_arms().reach)
	var seen := _look_through(from, to, 3)
	return seen.position if seen else to


func _loose() -> void:
	if not bag.take("arrow"):
		return
	figure.aim()
	_turn_to(look.x, 1.0)
	var hand := global_position + Vector3.UP * (1.0 if crouching else 1.35)
	var arrow := Arrow.new(self, (_aimed_at() - hand).normalized(), _arms().blows * skills.value("fighter", "blows"))
	arrow.process_mode = Node.PROCESS_MODE_PAUSABLE
	arrow.position = hand
	get_parent().add_child(arrow)
	Sounds.play_at(self, hand, "bow")
	Noises.make(get_tree(), global_position, Config.NOISE_BOW * hands())


## The one that a blow from behind would put down in silence, or null
func silent_target() -> Zombie:
	if not crouching or weapon in ["bow", "pistol"] or has_torch():
		return null
	var found := _in_front(_arms().reach, _arms().angle)
	return found[0] if not found.is_empty() and found[0].is_unaware() and found[0].is_behind(global_position) and sees(found[0].global_position) else null


func _strike(zombie: Zombie, blows: float, from := Vector3.INF) -> void:
	if zombie.state == Zombie.State.DEAD:
		return
	zombie.hurt(global_position if from == Vector3.INF else from, blows)
	practise("fighter", "blow")
	if zombie.state == Zombie.State.DEAD:
		killed += 1
		practise("fighter", "kill")
	Sounds.play_at(self, zombie.global_position + Vector3.UP, "hit")


## The skills chosen before the game. Everything else asks for them as it goes.
func learn(with: Skills) -> void:
	most_health = Config.HEALTH
	health = most_health
	stamina.left = Config.STAMINA
	grow(with)
	stamina.left = stamina.most


## More skills in the middle of the game. Wounds and tiredness stay.
func grow(with: Skills) -> void:
	skills = with
	var before := most_health
	most_health = Config.HEALTH + skills.value("fighter", "health")
	health += most_health - before
	stamina.most = Config.STAMINA * skills.value("runner", "breath")
	stamina.back = Config.STAMINA_BACK * skills.value("runner", "recovery")
	needs.hunger_rate = skills.value("survivor", "hunger")
	needs.cold_rate = skills.value("survivor", "cold") * (Config.COAT if gear.has("coat") else 1.0)
	grow_bag()


## Doing something makes one better at it.
func practise(id: String, what: String) -> void:
	if dead:
		return
	var better := skills.practise(id, Config.PRACTICE[what])
	if better:
		grow(skills)
		says.emit("%s is now %d" % [Skills.NAMES[id], skills.levels[id]])
		Sounds.play_at(self, global_position + Vector3.UP, "rustle")
	practised.emit(id, better)


func can_build() -> bool:
	return weapon == "hammer" and not dead and not sleeping and car == null


func grow_bag() -> void:
	bag.most = Skills.whole(skills.value("builder", "room")) + (Config.POCKETS if pack() == "" else Config.BAG_SIZE + (Config.PACK_ROOM if pack() == "pack" else 0))


## The backpack that is worn, or ""
func pack() -> String:
	for id in PACKS:
		if gear.has(id):
			return id
	return ""


func no_room() -> String:
	return "Your pockets are full. A rucksack would help" if pack() == "" else "Your backpack is full"


## Whoever has none looks for one, where people keep them. It never takes long.
func finds_rucksack(where: String) -> bool:
	if where not in Config.RUCKSACK_IN or pack() != "":
		return false
	without_pack += 1
	if without_pack < Config.RUCKSACK_SURE and randf() > Config.RUCKSACK_CHANCE:
		return false
	without_pack = 0
	return true


## Straight onto the back when that is empty
func put_on_pack(id: String) -> bool:
	if pack() != "" or dead:
		return false
	gear[id] = true
	grow_bag()
	dress()
	return true


## The clothes one sees
func dress() -> void:
	figure.dress(Wear.pieces(needs.layers, gear), gear.has("pack"), needs.lacks)
	figure.carry_pack(pack() != "")


## What is worn as this piece: the item, or "" for nothing. A piece is one of
## Wear.BASICS, one of Wear.LAYERS or a kind of gear.
func worn(piece: String) -> String:
	if piece in Wear.LAYERS:
		return "clothes" if piece in needs.layers else ""
	if piece in Wear.BASICS:
		return "" if piece in needs.lacks else piece
	if piece == "pack": # any of them
		return pack()
	return piece if gear.has(piece) else ""


## One piece back into the backpack, down to the underwear. "clothes" is the
## last warm layer that was put on.
func take_off(piece: String) -> void:
	if piece == "clothes" and needs.clothes > 0:
		piece = needs.layers[-1]
	var id := worn(piece)
	if dead or id == "":
		return
	if id in PACKS:
		_take_off_pack(id)
		return
	if id == "clothes":
		needs.layers.erase(piece)
	elif piece in Wear.BASICS:
		needs.lacks.append(piece)
	else:
		gear.erase(id)
		grow(skills)
	if bag.size() > bag.most or not bag.add(id):
		lay_down({id: 1})
	dress()
	Sounds.play_at(self, global_position + Vector3.UP, "rustle")
	says.emit("You take off: " + (Wear.LAYER_NAMES[piece] if id == "clothes" else Items.ALL[id].name))


## What the pockets can't hold stays beside it on the ground.
func _take_off_pack(id: String) -> void:
	gear.erase(id)
	grow_bag()
	dress()
	Sounds.play_at(self, global_position + Vector3.UP, "rustle")
	if bag.size() < bag.most:
		bag.add(id)
		says.emit("You take off: " + Items.ALL[id].name)
		return
	var ids := bag.counts.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return Items.ALL.keys().find(a) > Items.ALL.keys().find(b)) # food and bandages stay
	ids.erase(weapon)
	var rest := {id: 1}
	for one: String in ids:
		while bag.size() > bag.most and bag.take(one):
			rest[one] = rest.get(one, 0) + 1
	lay_down(rest)
	says.emit("You put down the %s and what your pockets can't hold" % Items.ALL[id].name.to_lower())


## How loud the work of these hands is
func hands() -> float:
	return skills.value("quiet", "hands")


## Share of the time that work takes
func pace() -> float:
	return skills.value("builder", "work") * injuries.fingers()


func more_from(recipe: String) -> int:
	return Skills.whole(skills.value("builder", "planks")) if recipe == "planks" else 0


## The nearest one in front of you takes the blow. A wide swing goes on to others.
func _land_blow() -> void:
	if weapon == "bow":
		_loose()
		return
	var victim := silent_target()
	if victim:
		_strike(victim, maxf(Config.SILENT_BLOWS, _arms().blows) * skills.value("fighter", "blows"))
		practise("quiet", "silent")
		_wear_out()
		Noises.make(get_tree(), global_position, Config.NOISE_SILENT * hands())
		return
	var found := _in_front(_arms().reach, _arms().angle)
	if found.is_empty():
		if not _hunt():
			_gather()
		return
	var blows: float = _arms().blows * skills.value("fighter", "blows")
	if not sees(found[0].global_position):
		_reaches(found[0].global_position, true)
		blows *= Config.SLIT_BLOWS
	var first := found[0].global_position
	var others := found.slice(1, int(_arms().get("most", 1))).filter(func(zombie: Zombie) -> bool: return sees(first) and sees(zombie.global_position))
	_strike(found[0], blows)
	for zombie: Zombie in others:
		_strike(zombie, blows * Config.SWEEP_SHARE)
	if _arms().has("knocks"):
		for zombie: Zombie in [found[0]] + others:
			zombie.shove(global_position)
	_feel_hit(first + Vector3.UP * 1.35, "blood", 1.3 if not two_handed() else 2.0)
	_wear_out()
	Noises.make(get_tree(), global_position, Config.NOISE_HIT)


## With no zombie in reach, a blow is for an animal. A spear is made for that.
func _hunt() -> bool:
	for animal: Animal in get_tree().get_nodes_in_group("animals"):
		var to := animal.global_position - global_position
		if to.length() < float(_arms().reach) + 0.3 and absf(angle_difference(look.x, atan2(-to.x, -to.z))) < float(_arms().angle):
			animal.hurt(global_position, _arms().blows * (2 if weapon == "spear" else 1) * skills.value("fighter", "blows"))
			Sounds.play_at(self, animal.global_position, "hit")
			practise("fighter", "blow")
			_wear_out()
			return true
	return false


## The tree, rock or thing in front of you that blows can take apart: a
## Breakable, a tree of the plan as a Dictionary, or null
func to_gather() -> Variant:
	var best: Variant = null
	var least := Config.GATHER_REACH
	for thing: Breakable in _close("breakables"):
		var gap := thing.gap_to(global_position)
		if gap < least and absf(thing.global_position.y - global_position.y) < 1.5 and (gap < 0.1 or _faces(thing.global_position, 1.0 + thing.half.length() * 0.2)):
			least = gap
			best = thing
	var here := _area()
	if here:
		for tree in here.trees_near(global_position, least):
			var gap: float = tree.at.distance_to(Vector2(global_position.x, global_position.z))
			if gap < least and _faces(Vector3(tree.at.x, 0, tree.at.y), 0.9):
				least = gap
				best = tree
	return best


func _faces(at: Vector3, angle: float) -> bool:
	var to := at - global_position
	return absf(angle_difference(look.x, atan2(-to.x, -to.z))) < angle


func _area() -> TownBuilder:
	var there: TownBuilder = tracks.world.places.get(OpenWorld.tile_of(global_position)) if tracks else null
	return there if there and there.done else null


## What a blow with the weapon in hand does to it. 0: nothing
func gather_blow(kind: String) -> float:
	return Config.GATHER[kind].tools.get(weapon, 0.0) / skills.value("builder", "work")


func _gather() -> void:
	var what: Variant = to_gather()
	if what == null:
		return
	var kind: String = what.kind if what is Breakable else "tree"
	var blow := gather_blow(kind)
	if blow == 0:
		says.emit("That needs something heavier, like the crowbar or an axe")
		_swings = false
		return
	var at: Vector3 = what.global_position if what is Breakable else Vector3(what.at.x, 0, what.at.y)
	Sounds.play_at(self, at + Vector3.UP, "stone" if kind in ["rock", "vein"] else "bash" if kind == "car" else "chop")
	Noises.make(get_tree(), global_position, Config.NOISE_CHOP * hands())
	var toward := ((at - global_position) * Vector3(1, 0, 1)).limit_length(0.95)
	_feel_hit(global_position + toward + Vector3.UP * (1.15 if what is Dictionary else 0.8), "stone" if kind in ["rock", "vein"] else "iron" if kind == "car" else "wood")
	_wear_out()
	practise("builder", "gather")
	if what is Dictionary:
		if _area().chop(what, blow, global_position):
			_timber(what, at)
		return
	what.left -= blow
	if what.left < 0.01:
		var gives: Dictionary = what.gives()
		what.place.take_apart(what)
		gain(gives, global_position)


func _wear_out() -> void:
	if not Config.LASTS.has(weapon):
		return
	var id := weapon
	var before := condition(id)
	wear[id] = int(wear.get(id, 0)) + 1
	var warns: float = 1.0 - Config.WEAR_WARNS
	if condition(id) <= 0.0:
		wear.erase(id)
		says.emit("Your %s breaks" % id)
		Sounds.play_at(self, global_position + Vector3.UP, "bash")
		bag.take(id) # the hand then falls back on the crowbar, or another one
	elif before > warns and condition(id) <= warns:
		says.emit("Your %s won't last much longer. Mend it with %s" % [id, {"stone": "a stone", "nails": "a nail", "cloth": "cloth", "wood": "firewood"}[Config.MENDS[id]]])


## 1 like new, 0 broken
func condition(id: String) -> float:
	return 1.0 - float(wear.get(id, 0)) / Config.LASTS[id] if Config.LASTS.has(id) else 1.0


func can_mend(id: String) -> bool:
	return Config.LASTS.has(id) and wear.get(id, 0) > 0 and bag.count(Config.MENDS[id]) > 0


func mend(id: String) -> void:
	if dead or not can_mend(id):
		return
	wear.erase(id)
	bag.take(Config.MENDS[id])
	Sounds.play_at(self, global_position + Vector3.UP, "stone" if Config.MENDS[id] == "stone" else "nail")
	Noises.make(get_tree(), global_position, Config.NOISE_CRAFT * hands())
	says.emit("Like new: " + Items.ALL[id].name)
	practise("builder", "mend")


## The wood lies there once the tree is down.
func _timber(tree: Dictionary, at: Vector3) -> void:
	var pile := Pile.new({"wood": TownBuilder.wood_of(tree)})
	var away := ((at - global_position) * Vector3(1, 0, 1)).normalized()
	var beside := at + away * 0.9
	stand(pile, beside if tracks.world.home_at(beside).is_empty() else at, atan2(away.x, away.z))
	pile.visible = false
	pile.create_tween().tween_callback(func() -> void: pile.visible = true).set_delay(Config.TREE_FALLS + 0.4)
	Sounds.play_at(self, at, "timber")
	Noises.make(get_tree(), at, Config.NOISE_TIMBER)


## Puts something down in front of the feet, where it stays until someone
## takes it again.
func put_down(id: String, many := 1) -> void:
	var what := {}
	for i in many:
		if bag.take(id):
			what[id] = what.get(id, 0) + 1
	if not what.is_empty():
		lay_down(what)


## Onto the ground in front of you
func lay_down(what: Dictionary) -> void:
	var at := global_position + Basis(Vector3.UP, look.x) * Vector3.FORWARD * Config.DROP_AHEAD
	if car:
		at = car.beside()
		if at == Vector3.INF:
			at = car.global_transform * Car.DOORS[0]
	elif not sees(at):
		at = global_position
	var below := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 4.0, 1))
	if below:
		at.y = below.position.y
	Sounds.play_at(self, at, "rustle")
	for pile: Pile in get_tree().get_nodes_in_group("piles"):
		if pile.visible and not pile.is_queued_for_deletion() and pile.global_position.distance_to(at) < Config.DROP_JOINS:
			pile.put(what)
			return
	stand(Pile.new(what), at, look.x)


## Into the backpack, and what doesn't fit on the ground
func gain(what: Dictionary, at: Vector3) -> void:
	var taken := {}
	var rest := {}
	for id: String in what:
		for i: int in what[id]:
			var into := taken if bag.add(id) else rest
			into[id] = into.get(id, 0) + 1
	if not taken.is_empty():
		says.emit("Found: " + Pile.text(taken))
		Sounds.play_at(self, global_position + Vector3.UP, "rustle")
	if not rest.is_empty():
		says.emit(no_room() + ". The rest lies here")
		stand(Pile.new(rest), at, look.x)


func shove() -> void:
	# A free hand can shove as soon as a blow has landed.
	if dead or (_wait > 0 and (two_handed() or _lands > 0 or _shoved > 0)) or not stamina.spend(Config.SHOVE_STAMINA * skills.value("fighter", "breath")):
		return
	_wait = Config.SHOVE_EVERY
	_shoved = Config.SHOVE_EVERY
	figure.push()
	Sounds.play_at(self, global_position + Vector3.UP, "shove")
	for zombie in _in_front(Config.SHOVE_REACH, Config.SHOVE_ANGLE, false).slice(0, Config.SHOVE_MOST):
		zombie.shove(global_position)
	for wolf: Wolf in get_tree().get_nodes_in_group("wolves"):
		var to := wolf.global_position - global_position
		if to.length() < Config.SHOVE_REACH + 0.3 and _faces(wolf.global_position, Config.SHOVE_ANGLE):
			wolf.shove(global_position)


## Zombies in front of the camera, nearest first, and none behind a wall
func _in_front(reach: float, angle: float, through := true) -> Array[Zombie]:
	var found: Array[Zombie] = []
	for zombie: Zombie in get_tree().get_nodes_in_group("zombies"):
		var to := zombie.global_position - global_position
		if absf(to.y) > 1.7 or Vector2(to.x, to.z).length() > reach:
			continue
		if absf(angle_difference(look.x, atan2(-to.x, -to.z))) < angle and (sees(zombie.global_position) or (through and _reaches(zombie.global_position))):
			found.append(zombie)
	found.sort_custom(func(a: Zombie, b: Zombie) -> bool:
		return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	return found


func sees(at: Vector3, but := RID()) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.1, at + Vector3.UP * 1.1, 1)
	if but.is_valid():
		ray.exclude = [but]
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Through boards and slits, with a weapon that fits
func _reaches(at: Vector3, pierces := false) -> bool:
	if weapon not in Config.SLIT_WEAPONS:
		return false
	for high: float in [1.1, 1.5]: # over what stands in front of a window
		var passed: Array[Opening] = []
		if not _look_through(global_position + Vector3.UP * high, at + Vector3.UP * high, 1, passed).is_empty():
			continue
		for opening in passed if pierces else ([] as Array[Opening]):
			opening.pierce()
		return true
	return false


## What a ray meets behind gaps that the weapon in hand fits through
func _look_through(from: Vector3, to: Vector3, mask: int, passed: Array[Opening] = []) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(from, to, mask)
	var but: Array[RID] = []
	for i in 6:
		ray.exclude = but
		var met := get_world_3d().direct_space_state.intersect_ray(ray)
		if met.is_empty() or weapon not in Config.SLIT_WEAPONS:
			return met
		var opening: Opening = met.collider.frame if met.collider is Door else met.collider as Opening
		if opening == null or not opening.has_slit():
			return met
		but.append(met.rid)
		if opening not in passed:
			passed.append(opening)
	return {}


func hurt(damage: float, from: Vector3, by := "The town got you") -> bool:
	if dead or _since_hurt < Config.SAFE_AFTER_HURT:
		return false
	wake("You wake up!")
	stop_placing()
	if car and car.condition > 0.0:
		car.suffer(damage * Config.CAR_STRUCK)
		Sounds.play_at(self, global_position + Vector3.UP, "bash")
		return false
	_since_hurt = 0.0
	work = 0.0
	_must_release = true # a wound breaks off what you were doing
	var push := (global_position - from).normalized() * 3.5
	velocity += Vector3(push.x, 0, push.z)
	Sounds.play_at(self, global_position + Vector3.UP * 1.5, "hurt")
	was_hurt.emit()
	_lose(damage * (Config.ARMOR if gear.has("armor") else 1.0), by)
	if not dead:
		_notice(injuries.bite(randf()))
	return true


func _lose(amount: float, to: String) -> void:
	health -= amount
	if health <= 0 and not dead:
		died_of = to
		health = 0.0
		get_out(true)
		dead = true
		_torch.visible = false
		stop_placing()
		died.emit()


## Whether the flashlight shines on something there
func lights(at: Vector3) -> bool:
	var to := at - global_position
	return _torch.visible and absf(angle_difference(look.x, atan2(-to.x, -to.z))) < deg_to_rad(_torch.spot_angle)


func _make_steps(speed: float, delta: float) -> void:
	noise = Noises.of_steps(speed, crouching, running) * skills.value("quiet", "running" if running else "walking") if is_on_floor() else 0.0
	_step -= delta
	if noise == 0 or _step > 0:
		return
	_step = Config.STEP_EVERY * (0.75 if running else 1.3 if crouching else 1.0)
	if running:
		practise("runner", "run")
	elif crouching:
		var near := get_tree().get_nodes_in_group("zombies").any(func(z: Zombie) -> bool: return z.is_unaware() and z.global_position.distance_to(global_position) < Config.PRACTICE_NEAR)
		practise("quiet", "sneak_near" if near else "sneak")
	_sound_step(noise)


func _sound_step(loudness: float) -> void:
	Noises.make(get_tree(), global_position, loudness)
	if loudness > Config.NOISE_SNEAK:
		Sounds.play_at(self, global_position, ground())


## What the feet are on: snow, road or floor
func ground() -> String:
	if not Mixer.home.is_empty():
		return "floor"
	var here := _area()
	if here and here.plan.roads.any(func(road: Rect2) -> bool: return road.has_point(Vector2(global_position.x, global_position.z))):
		return "road"
	return "snow"


## Hunger and cold
func _live(delta: float) -> void:
	if not sleeping:
		_suffer(delta)
	var food := needs.food
	var warmth := needs.warmth
	var lost := needs.update(place, night, running, delta)
	if food >= Config.WARN_FOOD and needs.food < Config.WARN_FOOD:
		says.emit("You are getting hungry")
	if warmth >= Config.WARN_WARMTH and needs.warmth < Config.WARN_WARMTH:
		says.emit("You are getting very cold. Find a stove")
	if lost > 0:
		_lose(lost, "You froze" if needs.warmth == 0 else "You starved")


## Things that take time are done by holding E, and boards by holding B.
func _work(delta: float) -> void:
	if placing:
		_build(delta)
		return
	if Input.is_action_pressed("board"):
		if not Input.is_action_pressed("use") and Input.is_action_just_pressed("board"):
			_must_release = false
		_nail(delta)
		return
	if Input.is_action_pressed("take_down") and not _nailing:
		if Input.is_action_just_pressed("take_down"):
			_must_release = false
		_take_down(delta)
		return
	if _nailing or _taking_down:
		_nailing = false
		_taking_down = false
		work = 0.0
	if not Input.is_action_pressed("use"):
		_must_release = false
	var thing := thing_in_reach() if work == 0 else _working_on
	if _must_release or bag_open or not Input.is_action_pressed("use") or not is_instance_valid(thing) \
			or thing.time() == 0 or not thing.can_use(self) or (thing is FishHole and thing.why_not(self) != ""):
		work = 0.0
		return
	_working_on = thing
	work += delta
	if work >= thing.time() * pace():
		work = 0.0
		_must_release = true
		thing.use(self)


const HAMMERS := 0.5 # seconds for a blow

## How the body moves at the work it does
func _work_move() -> String:
	if work <= 0:
		return ""
	if placing or _nailing:
		return "Hammer"
	if _taking_down:
		return "Chop" if two_handed() else "Bash_A"
	if _working_on is Planter:
		return "Farm_Harvest" if _working_on.plants > 0 else "Farm_PlantSeed"
	if _working_on is Opening:
		return "ClimbUp_1m" if not _working_on.is_closed_up() and _working_on.is_window else "TreeChopping_Loop"
	if _working_on is Campfire or _working_on is Snare or _working_on is FishHole or _working_on is Animal or _working_on is Stove or _working_on is Pile:
		return "Fixing_Kneeling"
	return "Chest_Open"


func _nail(delta: float) -> void:
	var opening := opening_in_reach()
	if bag_open or _must_release or opening == null or (_nailing and opening != _working_on):
		work = 0.0
		return
	if work == 0:
		var why := opening.why_no_board(bag)
		if why != "":
			says.emit(why)
			_must_release = true
			return
	_nailing = true
	_working_on = opening
	work += delta
	if work >= Config.BOARD_TIME * pace():
		work = 0.0
		opening.add_board(self)
		practise("builder", "board")


## Takes something you built apart again. Half of it can be used once more.
func _take_down(delta: float) -> void:
	var thing := built_in_reach()
	if bag_open or _must_release or thing == null or (_taking_down and thing != _working_on):
		work = 0.0
		return
	_taking_down = true
	_working_on = thing
	work += delta
	if work < Config.TAKE_DOWN_TIME * pace():
		return
	work = 0.0
	_must_release = true
	var id: String = thing.to_dict().thing
	var back := {}
	for need: String in Recipes.ALL[id].needs:
		back[need] = floori(Recipes.ALL[id].needs[need] * Config.TAKE_DOWN_GIVES)
	Sounds.play_at(self, thing.middle(), "door")
	Noises.make(get_tree(), global_position, Config.NOISE_CRAFT * hands())
	if thing is Opening and thing.plate > Config.PLATE_STRENGTH / 2:
		back.plate = 1
	if thing is Lamp and thing.left > Config.LAMP_LASTS / 2:
		back.battery = 1
	tracks.world.homestead.tear_down(thing)
	gain(back, global_position)


## Something you built, rather what you look at
func built_in_reach() -> Node3D:
	return _best_of("built")


func under_roof(at: Vector3) -> bool:
	return tracks != null and (tracks.world.in_mine(at) or tracks.world.homestead.roofed(at) or not tracks.world.home_at(at).is_empty())


## Things of a group nearby. There are thousands in the world, so it looks
## through all of them only after a few steps, or when their number changes.
func _close(group: String) -> Array:
	var many := get_tree().get_node_count_in_group(group)
	var known: Dictionary = _near.get(group, {})
	if known.is_empty() or known.many != many or known.at.distance_to(global_position) > 2.0:
		known = {"many": many, "at": global_position, "things": get_tree().get_nodes_in_group(group).filter(func(thing: Node3D) -> bool:
			return thing.global_position.distance_to(global_position) < Config.REACH + 5.0)}
		_near[group] = known
	return known.things.filter(func(thing: Variant) -> bool: return is_instance_valid(thing) and thing.is_in_group(group))


## The door or window one could board up
func opening_in_reach() -> Opening:
	var best: Opening = null
	var least := Config.REACH
	for opening: Opening in _close("openings"):
		var gap := opening.middle().distance_to(global_position + Vector3.UP)
		if gap < least:
			least = gap
			best = opening
	return best


## Makes something out of what is in the backpack.
func craft(id: String) -> void:
	if dead:
		return
	if not has_fire_for(id):
		says.emit("You need a burning stove or campfire")
		return
	if not Recipes.make(id, bag, more_from(id)):
		says.emit("There is no room for it" if Recipes.can_make(id, bag) else "You need: " + Recipes.text(id))
		return
	says.emit("Made: " + Items.ALL[id].name)
	if Items.ALL[id].has("food"):
		practise("survivor", "cook")
	else:
		practise("builder", "make")
	if Recipes.ALL[id].needs.has("cloth") or Recipes.needs_fire(id):
		return
	Sounds.play_at(self, global_position + Vector3.UP, "nail")
	Noises.make(get_tree(), global_position, Config.NOISE_CRAFT * hands())


func has_fire_for(id: String) -> bool:
	return not Recipes.needs_fire(id) or place == Needs.Place.BY_FIRE


## First comes the place, then the work. Either from materials, or something
## that is ready in the backpack.
func start_placing(id: String, builds: bool) -> void:
	if dead or sleeping:
		return
	if car:
		says.emit("Not in the car")
		return
	stop_placing()
	if builds and weapon != "hammer":
		says.emit("To build, take a hammer in your hand")
		return
	if builds and not Recipes.can_make(id, bag):
		says.emit("You need: " + Recipes.text(id))
		return
	work = 0.0
	_must_release = true
	placing = Placing.new(self, id, builds)
	get_parent().add_child(placing)
	placing.follow()
	picks_place.emit()


func stop_placing() -> void:
	if placing == null:
		return
	placing.queue_free()
	placing = null
	work = 0.0
	_must_release = true


func _place_with(event: InputEvent) -> void:
	if event.is_action_pressed("hit"):
		placing.fix()
	elif event.is_action_pressed("shove"):
		stop_placing()
	elif event.is_action_pressed("light"):
		_torch.visible = not _torch.visible
	elif placing.fixed:
		return
	elif event.is_action_pressed("turn"):
		placing.turn_by(PI / 4)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		placing.turn_by(PI / 12 * (1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1))


func _build(delta: float) -> void:
	placing.follow()
	if not placing.fixed:
		return
	work += delta
	placing.hammer(delta)
	if work < placing.seconds():
		return
	var id := placing.id
	if placing.finish():
		says.emit(("Built: " if placing.builds else "Put down: ") + Items.ALL[id].name)
		if placing.builds:
			practise("builder", "build")
	var turned := placing.turn
	stop_placing()
	if Homestead.snaps(id) and Recipes.can_make(id, bag): # the next piece of the house
		start_placing(id, true)
		placing.turn = turned


func stand(thing: Node3D, at: Vector3, turn: float) -> void:
	thing.process_mode = Node.PROCESS_MODE_PAUSABLE
	thing.position = at
	thing.rotation.y = turn
	get_parent().add_child(thing)
	if thing.has_method("join"):
		thing.join(tracks.world)


func to_dict() -> Dictionary:
	var at := car.beside() if car else global_position # one is never saved inside
	if at == Vector3.INF:
		at = car.global_transform * Car.DOORS[0]
	return {
		"at": SaveGame.numbers(at), "look": [look.x, look.y], "health": health, "killed": killed,
		"since_hurt": _since_hurt, "breath": stamina.left, "spent": stamina.spent, "light": _torch.visible, "weapon": weapon,
		"skills": skills.to_dict(), "needs": needs.to_dict(), "bag": bag.to_dict(), "gear": gear.keys(), "without_pack": without_pack, "injuries": injuries.to_dict(), "torch": torch_left, "torch_up": torch_up, "wear": wear.duplicate(),
	}


func from_dict(data: Dictionary) -> void:
	gear.clear()
	for id: String in data.get("gear", []):
		gear[id] = true
	if not data.has("without_pack") and pack() == "": # before 0.44.0 everybody had one
		gear.rucksack = true
	without_pack = int(data.get("without_pack", 0))
	for id: String in data.get("wear", {}):
		wear[id] = int(data.wear[id])
	var known := Skills.new()
	known.from_dict(data.skills)
	learn(known)
	global_position = SaveGame.vector(data.at)
	look = Vector2(data.look[0], data.look[1])
	health = float(data.health)
	killed = int(data.killed)
	_since_hurt = float(data.since_hurt)
	stamina.left = float(data.breath)
	stamina.spent = data.spent
	_torch.visible = data.light
	if data.has("injuries"):
		injuries.from_dict(data.injuries)
	torch_left = float(data.get("torch", Config.TORCH_LASTS))
	needs.from_dict(data.needs)
	bag.from_dict(data.bag)
	hold(data.weapon)
	torch_up = data.get("torch_up", false)
	dress()
	_place_camera(1.0)


## How far the work has come, from 0 to 1
func work_share() -> float:
	if placing:
		return work / placing.seconds()
	if _nailing:
		return work / (Config.BOARD_TIME * pace())
	if _taking_down:
		return work / (Config.TAKE_DOWN_TIME * pace())
	return work / (_working_on.time() * pace()) if work > 0 and is_instance_valid(_working_on) else 0.0


## Eats, bandages or puts on something from the backpack.
func consume(id: String) -> void:
	var item: Dictionary = Items.ALL.get(id, {})
	if dead or bag.count(id) == 0:
		return
	if item.has("food"):
		needs.food = minf(100.0, needs.food + item.food)
		figure.eat()
		Sounds.play_at(self, global_position + Vector3.UP * 1.5, "eat")
		says.emit("You eat: " + item.name)
		practise("survivor", "eat")
	elif item.has("health"):
		var helped := injuries.cure() if id == "medkit" else injuries.clean()
		if health >= most_health and not helped:
			says.emit("You aren't hurt")
			return
		health = minf(most_health, health + item.health * sqrt(skills.value("survivor", "healing")))
		says.emit("You clean the bite. It will heal" if helped else "You bandage your wounds")
		practise("survivor", "heal")
		Sounds.play_at(self, global_position + Vector3.UP, "rustle")
	elif item.has("cures"):
		if not injuries.cure():
			says.emit("You aren't sick")
			return
		says.emit("The medicine helps. The fever goes down")
	elif item.has("splint"):
		if not injuries.put_splint():
			says.emit("Your leg needs no splint")
			return
		says.emit("With the splint you can run again")
		Sounds.play_at(self, global_position + Vector3.UP, "rustle")
	elif item.has("wear"):
		if needs.clothes >= Config.CLOTHES_MOST:
			says.emit("You can't wear any more")
			return
		var next: String = Wear.LAYERS.filter(func(layer: String) -> bool: return layer not in needs.layers)[0]
		needs.layers.append(next)
		dress()
		says.emit("You put on: " + Wear.LAYER_NAMES[next])
	elif item.has("basic"):
		if id not in needs.lacks:
			says.emit("You already wear one")
			return
		needs.lacks.erase(id)
		dress()
		Sounds.play_at(self, global_position + Vector3.UP, "rustle")
		says.emit("You put on: " + item.name)
	elif item.has("gear"):
		if gear.has(id):
			says.emit("You already wear one")
			return
		var old := pack() if id in PACKS else ""
		gear.erase(old)
		gear[id] = true
		bag.take(id)
		grow(skills)
		dress()
		says.emit("You put on: " + item.name)
		if old != "": # the other one comes off for it
			if bag.size() > bag.most or not bag.add(old):
				lay_down({old: 1})
		return
	elif item.has("weapon"):
		hold(id)
		says.emit(("In both hands: " if two_handed() else "In your hand: ") + item.name)
		return
	elif item.has("listen"):
		listens.emit()
		return
	elif item.has("place"):
		start_placing(id, false)
		return
	else:
		return
	bag.take(id)


## What E would use: close by, and rather what you look at
func thing_in_reach() -> Node3D:
	return _best_of("usable")


func _best_of(group: String) -> Node3D:
	var best: Node3D = null
	var least := INF
	var ahead := Basis(Vector3.UP, look.x) * Vector3.FORWARD
	for thing: Node3D in _close(group):
		var to: Vector3 = thing.middle() - global_position - Vector3.UP
		if to.length() > Config.REACH or (group == "usable" and not thing.can_use(self)):
			continue
		var score := to.length() - 1.4 * ahead.dot(Vector3(to.x, 0, to.z).normalized())
		if score < least:
			least = score
			best = thing
	return best


func _turn_to(angle: float, delta: float) -> void:
	var turn := lerp_angle(figure.rotation.y, angle, 1.0 - exp(-12.0 * delta))
	figure.rotation.y = turn
	_torch.rotation = Vector3(look.y * 0.8 + 0.02, turn, 0)
	_torch.position = Basis(Vector3.UP, turn) * Vector3(0.28, 1.25, -0.3)


func _place_camera(share: float) -> void:
	var turn := Basis(Vector3.UP, look.x)
	var height := Config.CAMERA_HEIGHT - (0.45 if crouching else 0.0)
	var goal := global_position + Vector3(0, height, 0) + turn * Vector3(Config.CAMERA_ASIDE, 0, 0)
	if car:
		goal = car.global_position + Vector3.UP * 2.0
	_arm.global_position = _arm.global_position.lerp(goal, share)
	_arm.global_rotation = Vector3(look.y, look.x, 0)
	_kick = maxf(0.0, _kick - get_physics_process_delta_time() * 0.16)
	camera.rotation = Vector3(-_kick, 0, _kick * 0.5)
