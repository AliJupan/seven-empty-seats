class_name Player
extends CharacterBody3D
## The survivor: walking, the camera behind them, doors and fighting.

signal was_hurt
signal died

var stamina := Stamina.new()
var figure := Figure.new()
var camera := Camera3D.new()
var crouching := false
var running := false
var look := Vector2(0, -0.12) # turn, tilt
var health := Config.HEALTH
var dead := false
var killed := 0
var noise := 0.0 # how far the last steps could be heard
var _since_hurt := 100.0
var _wait := 0.0 # until the next blow or shove
var _lands := 0.0 # until a blow that has begun hits
var _step := 0.0
var _fell := 0.0 # speed of falling
var _arm := SpringArm3D.new()
var _torch := SpotLight3D.new()
var _shape := CollisionShape3D.new()


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.75
	_shape.shape = capsule
	_shape.position.y = 0.875
	add_child(_shape)
	add_child(figure)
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
	_place_camera(1.0)


func _unhandled_input(event: InputEvent) -> void:
	if dead:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look.x -= event.relative.x * Config.MOUSE_SPEED
		look.y = clampf(look.y - event.relative.y * Config.MOUSE_SPEED, -1.25, 0.9)
	elif event.is_action_pressed("use"):
		var door := door_in_reach()
		if door:
			door.use(global_position)
	elif event.is_action_pressed("light"):
		_torch.visible = not _torch.visible
	elif event.is_action_pressed("hit"):
		hit()
	elif event.is_action_pressed("shove"):
		shove()


func _physics_process(delta: float) -> void:
	if dead:
		figure.pose(true, 0.0, delta)
		_place_camera(1.0 - exp(-4.0 * delta))
		return
	_wait -= delta
	_since_hurt += delta
	if _since_hurt > Config.HEAL_AFTER:
		health = minf(Config.HEALTH, health + Config.HEAL * delta)
	if _lands > 0:
		_lands -= delta
		if _lands <= 0:
			_land_blow()
	var wish := Input.get_vector("left", "right", "forward", "back")
	crouching = Input.is_action_pressed("sneak")
	running = stamina.update(Input.is_action_pressed("run") and not crouching and wish != Vector2.ZERO, delta)
	var speed := Config.SNEAK_SPEED if crouching else Config.RUN_SPEED if running else Config.WALK_SPEED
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

	var real := Vector3(velocity.x, 0, velocity.z).length()
	_make_steps(real, delta)
	if _torch.visible or _wait > 0:
		_turn_to(look.x, delta) # light and blows go where you look
	elif real > 0.3:
		_turn_to(atan2(-velocity.x, -velocity.z), delta)
	figure.animate(real, crouching, is_on_floor(), delta)
	_place_camera(1.0 - exp(-14.0 * delta))


func hit() -> void:
	if dead or _wait > 0 or not stamina.spend(Config.HIT_STAMINA):
		return
	_wait = Config.HIT_EVERY
	_lands = Config.HIT_TIME
	figure.strike()
	Sounds.play_at(self, global_position + Vector3.UP * 1.4, "swing")


## The nearest one in front of you takes the blow.
func _land_blow() -> void:
	var found := _in_front(Config.HIT_REACH, Config.HIT_ANGLE)
	if found.is_empty():
		return
	found[0].hurt(global_position)
	if found[0].state == Zombie.State.DEAD:
		killed += 1
	Sounds.play_at(self, found[0].global_position + Vector3.UP, "hit")
	Noises.make(get_tree(), global_position, Config.NOISE_HIT)


func shove() -> void:
	if dead or _wait > 0 or not stamina.spend(Config.SHOVE_STAMINA):
		return
	_wait = Config.SHOVE_EVERY
	figure.push()
	Sounds.play_at(self, global_position + Vector3.UP, "shove")
	for zombie in _in_front(Config.SHOVE_REACH, Config.SHOVE_ANGLE).slice(0, Config.SHOVE_MOST):
		zombie.shove(global_position)


## Zombies in front of the camera, nearest first, and none behind a wall
func _in_front(reach: float, angle: float) -> Array[Zombie]:
	var found: Array[Zombie] = []
	for zombie: Zombie in get_tree().get_nodes_in_group("zombies"):
		var to := zombie.global_position - global_position
		if absf(to.y) > 1.7 or Vector2(to.x, to.z).length() > reach:
			continue
		if absf(angle_difference(look.x, atan2(-to.x, -to.z))) < angle and _sees(zombie.global_position):
			found.append(zombie)
	found.sort_custom(func(a: Zombie, b: Zombie) -> bool:
		return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	return found


func _sees(at: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.1, at + Vector3.UP * 1.1, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func hurt(damage: float, from: Vector3) -> void:
	if dead or _since_hurt < Config.SAFE_AFTER_HURT:
		return
	health -= damage
	_since_hurt = 0.0
	var push := (global_position - from).normalized() * 3.5
	velocity += Vector3(push.x, 0, push.z)
	Sounds.play_at(self, global_position + Vector3.UP * 1.5, "hurt")
	was_hurt.emit()
	if health <= 0:
		health = 0.0
		dead = true
		_torch.visible = false
		died.emit()


## Whether the flashlight shines on something there
func lights(at: Vector3) -> bool:
	var to := at - global_position
	return _torch.visible and absf(angle_difference(look.x, atan2(-to.x, -to.z))) < deg_to_rad(_torch.spot_angle)


func _make_steps(speed: float, delta: float) -> void:
	noise = Noises.of_steps(speed, crouching, running) if is_on_floor() else 0.0
	_step -= delta
	if noise == 0 or _step > 0:
		return
	_step = Config.STEP_EVERY * (0.75 if running else 1.3 if crouching else 1.0)
	_sound_step(noise)


func _sound_step(loudness: float) -> void:
	Noises.make(get_tree(), global_position, loudness)
	if loudness > Config.NOISE_SNEAK:
		Sounds.play_at(self, global_position, "step")


func door_in_reach() -> Door:
	var best: Door = null
	var nearest := Config.REACH
	for door: Door in get_tree().get_nodes_in_group("doors"):
		var gap := door.middle().distance_to(global_position + Vector3(0, 1, 0))
		if gap < nearest:
			nearest = gap
			best = door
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
	_arm.global_position = _arm.global_position.lerp(goal, share)
	_arm.global_rotation = Vector3(look.y, look.x, 0)
