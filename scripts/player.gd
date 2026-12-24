class_name Player
extends CharacterBody3D
## The survivor: walking, the camera behind them, and opening doors.

var stamina := Stamina.new()
var figure := Figure.new()
var camera := Camera3D.new()
var crouching := false
var running := false
var look := Vector2(0, -0.12) # turn, tilt
var _arm := SpringArm3D.new()
var _torch := SpotLight3D.new()
var _shape := CollisionShape3D.new()


func _ready() -> void:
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
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look.x -= event.relative.x * Config.MOUSE_SPEED
		look.y = clampf(look.y - event.relative.y * Config.MOUSE_SPEED, -1.25, 0.9)
	elif event.is_action_pressed("use"):
		var door := door_in_reach()
		if door:
			door.use(global_position)
	elif event.is_action_pressed("light"):
		_torch.visible = not _torch.visible


func _physics_process(delta: float) -> void:
	var wish := Input.get_vector("left", "right", "forward", "back")
	crouching = Input.is_action_pressed("sneak")
	running = stamina.update(Input.is_action_pressed("run") and not crouching and wish != Vector2.ZERO, delta)
	var speed := Config.SNEAK_SPEED if crouching else Config.RUN_SPEED if running else Config.WALK_SPEED
	var way := Basis(Vector3.UP, look.x) * Vector3(wish.x, 0, wish.y) * speed
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(way, Config.ACCELERATION * delta)
	velocity = Vector3(flat.x, velocity.y - Config.GRAVITY * delta, flat.z)
	if is_on_floor() and Input.is_action_just_pressed("jump") and not crouching:
		velocity.y = Config.JUMP_SPEED
	move_and_slide()

	var real := Vector3(velocity.x, 0, velocity.z).length()
	if _torch.visible:
		_turn_to(look.x, delta) # the light points where you look
	elif real > 0.3:
		_turn_to(atan2(-velocity.x, -velocity.z), delta)
	figure.animate(real, crouching, is_on_floor(), delta)
	_place_camera(1.0 - exp(-14.0 * delta))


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
