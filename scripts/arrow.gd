class_name Arrow
extends Node3D
## An arrow in flight. It flies straight, passes through gaps between boards,
## and mostly stays whole, so that one can pick it up again.

var player: Player
var way := Vector3.FORWARD
var blows := 0.0
var _from := Vector3.ZERO
var _flew := 0.0
var _but: Array[RID] = []

static var _shape: Mesh


func _init(who: Player, to: Vector3, strength: float) -> void:
	player = who
	way = to
	blows = strength
	var model := MeshInstance3D.new()
	model.mesh = shape()
	add_child(model)


## Along -z, like everything that looks ahead
static func shape() -> Mesh:
	if _shape == null:
		var kit := MeshKit.new()
		kit.box(Vector3.ZERO, Vector3(0.018, 0.018, 0.72), Paints.plain(Color(0.62, 0.47, 0.3)))
		kit.box(Vector3(0, 0, -0.38), Vector3(0.03, 0.012, 0.07), Paints.plain(Color(0.33, 0.36, 0.4), 0.35))
		for turn: float in [0.0, PI / 2]:
			kit.box(Vector3(0, 0, 0.29), Vector3(0.075, 0.008, 0.13), Paints.plain(Color(0.86, 0.85, 0.8)), Basis(Vector3.BACK, turn))
		_shape = kit.build()
	return _shape


func _ready() -> void:
	_from = global_position
	look_at(global_position + way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT)


func _physics_process(delta: float) -> void:
	var next := global_position + way * Config.ARROW_SPEED * delta
	for i in 6:
		var ray := PhysicsRayQueryParameters3D.create(global_position, next + way * 0.1, 3)
		ray.exclude = _but
		var met := get_world_3d().direct_space_state.intersect_ray(ray)
		if met.is_empty():
			break
		var opening: Opening = met.collider.frame if met.collider is Door else met.collider as Opening
		if opening and opening.has_slit():
			opening.pierce()
			_but.append(met.rid)
			continue
		_hit(met.collider, met.position)
		return
	global_position = next
	_flew += Config.ARROW_SPEED * delta
	if _flew > Config.WEAPONS.bow.reach:
		_lie(global_position, false)


func _hit(what: Node3D, at: Vector3) -> void:
	if what is Zombie:
		var unaware: bool = what.is_unaware()
		player._strike(what, blows * (Config.ARROW_UNAWARE if unaware else 1.0), _from)
	elif what is Animal:
		what.hurt(_from, blows)
		Sounds.play_at(player, at, "hit")
	else:
		Sounds.play_at(player, at, "chop")
	Noises.make(get_tree(), at, Config.NOISE_ARROW, what)
	_lie(at, randf() < Config.ARROW_BREAKS)


## On the ground below, together with others that lie there
func _lie(at: Vector3, breaks: bool) -> void:
	queue_free()
	if breaks:
		return
	at -= way * 0.3
	var below := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 60.0, 1))
	at.y = below.position.y if below else 0.0
	for pile: Pile in get_tree().get_nodes_in_group("piles"):
		if pile.holds.has("arrow") and pile.global_position.distance_to(at) < 1.0 and not pile.is_queued_for_deletion():
			pile.holds.arrow += 1
			pile._show()
			return
	player.stand(Pile.new({"arrow": 1}), at, rotation.y)
