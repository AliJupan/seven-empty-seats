class_name Ambience
extends Node3D
## What the world sounds like when nothing happens: wind, fire, birds, the
## wood of old houses, and your own heart when you are badly hurt.
## Birds fall silent when something hunts you.

var player: Player
var world: OpenWorld
var clock: DayClock
var threat := 0.0 # from the music
var _wind := AudioStreamPlayer.new()
var _howl := AudioStreamPlayer.new()
var _fire := AudioStreamPlayer3D.new()
var _dice := RandomNumberGenerator.new()
var _time := 0.0
var _cutoff := 5000.0
var _look := 0.0
var _bird := 6.0
var _creak := 15.0
var _beat := 0.0


func _ready() -> void:
	for one: AudioStreamPlayer in [_wind, _howl]:
		one.bus = "Wind"
		one.volume_db = -80.0
		add_child(one)
	_fire.volume_db = -7.0
	_fire.unit_size = 3.0
	_fire.max_distance = 18.0
	add_child(_fire)


func _process(delta: float) -> void:
	if player == null:
		return
	_time += delta
	_start(_wind, "wind")
	_start(_howl, "howl")
	var inside := not Mixer.home.is_empty() or Mixer.sheltered
	_blow(inside, delta)
	_look -= delta
	if _look <= 0:
		_look = 0.5
		_find_fire()
	if player.dead:
		return
	_wild_life(inside, delta)
	_old_wood(inside, delta)
	_heart(delta)


func _start(one: AudioStreamPlayer, kind: String) -> void:
	if one.stream == null and Sounds.loop(kind):
		one.stream = Sounds.loop(kind)
		one.play()


func _blow(inside: bool, delta: float) -> void:
	var gust := 0.75 + 0.25 * sin(_time * 0.21) * sin(_time * 0.083 + 1.0)
	var loud := (0.09 + 0.85 * player.storm) * gust * (0.6 if inside else 1.0)
	var howls := (0.015 + 0.4 * player.storm) * gust * gust * (0.8 if inside else 1.0)
	_wind.volume_db = move_toward(_wind.volume_db, linear_to_db(loud) - 3.0, delta * 30.0)
	_howl.volume_db = move_toward(_howl.volume_db, linear_to_db(howls) - 6.0, delta * 30.0)
	_cutoff = lerpf(_cutoff, 450.0 if inside else 5000.0, 1.0 - exp(-4.0 * delta))
	Mixer.wind_heard(_cutoff)


## The nearest one that burns crackles.
func _find_fire() -> void:
	var fires: Array[Node3D] = []
	for one: Node3D in get_tree().get_nodes_in_group("campfires"):
		fires.append(one)
	if not Mixer.home.is_empty() and is_instance_valid(Mixer.home[0]):
		fires.append(Mixer.home[0].stoves[Mixer.home[1]])
	var best: Node3D = null
	for one in fires:
		if one.burns() and (best == null or one.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
			best = one
	if best == null or best.global_position.distance_to(player.global_position) > 18.0:
		_fire.stop()
		return
	_fire.global_position = best.global_position + Vector3.UP * 0.5
	_fire.bus = Mixer.way(_fire.global_position, false)
	if _fire.stream == null:
		_fire.stream = Sounds.loop("crackle")
	if _fire.stream and not _fire.playing:
		_fire.play()


func _around(near: float, far: float, high: float) -> Vector3:
	return player.global_position + Vector3(0, high, -_dice.randf_range(near, far)).rotated(Vector3.UP, _dice.randf() * TAU)


func _wild_life(inside: bool, delta: float) -> void:
	_bird -= delta
	if _bird > 0:
		return
	var day := clock.daylight()
	_bird = _dice.randf_range(7.0, 24.0) if day > 0.5 else _dice.randf_range(25.0, 70.0)
	if player.storm > 0.1 or threat > 0.05 or inside or player.sleeping:
		return
	Sounds.play_at(player, _around(14.0, 28.0, 6.0), "chirp" if day > 0.5 else "owl")


func _old_wood(inside: bool, delta: float) -> void:
	_creak -= delta * (1.0 + player.storm * 2.0)
	if _creak > 0:
		return
	_creak = _dice.randf_range(22.0, 55.0)
	if inside and not player.sleeping and (player.storm > 0.3 or player.night):
		Sounds.play_at(player, _around(1.5, 3.0, 2.4), "creak")


func _heart(delta: float) -> void:
	var weak := 1.0 - player.health / (player.most_health * Config.HEART_BELOW)
	_beat -= delta
	if weak <= 0 or _beat > 0:
		return
	_beat = lerpf(1.05, 0.7, weak)
	Sounds.play_at(player, player.global_position + Vector3.UP * 1.4, "heart")
