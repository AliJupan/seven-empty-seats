class_name Music
extends Node
## Hardly music: dark tones that rise and sink, put together while you play, so
## they never repeat. At night something groans in them. They come and go. When
## something hunts you they give way to drums. It only knows what the arcs on
## the screen show as well.

enum Mood {SILENT, CALM, NIGHT}

const LOW := [-7, -5, -4, -2, 0] # half tones. Nothing here is ever high
const DARK := {Mood.CALM: -24.0, Mood.NIGHT: -18.0} # how loud
const APART := {Mood.CALM: Vector2(7.0, 13.0), Mood.NIGHT: Vector2(4.0, 8.0)} # seconds

var player: Player
var clock: DayClock
var threat := 0.0 # 0 safe, 1 in the middle of them
var quiet := false # while the game stands still
var _voices: Array[AudioStreamPlayer] = []
var _turn := 0
var _drone := AudioStreamPlayer.new()
var _dice := RandomNumberGenerator.new()
var _mood := Mood.SILENT
var _left := 6.0 # seconds until the piece ends, or the silence
var _next := 0.0
var _count := 0
var _drum := 0.0
var _look := 0.0
var _goal := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 18:
		var voice := AudioStreamPlayer.new()
		voice.bus = "Music"
		add_child(voice)
		_voices.append(voice)
	_drone.bus = "Music"
	_drone.volume_db = -80.0
	add_child(_drone)


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0:
		_look = 0.25
		_goal = _danger()
	threat = move_toward(threat, _goal, delta * (0.7 if _goal > threat else 0.16))
	_hunted(delta)
	_left -= delta
	if _left <= 0:
		_change()
	if _mood == Mood.SILENT or quiet or threat > 0.15:
		return
	_next -= delta
	if _next <= 0:
		_next = _dice.randf_range(APART[_mood].x, APART[_mood].y)
		_darken()


func _danger() -> float:
	if player == null or player.dead or not player.is_inside_tree():
		return 0.0
	var most := 0.0
	var all := 0
	for zombie: Zombie in player.get_tree().get_nodes_in_group("zombies"):
		var gap := zombie.global_position.distance_to(player.global_position)
		if zombie.hunts() and not zombie.slow and gap < Config.MUSIC_KNOWS:
			most = maxf(most, 1.0 - gap / Config.MUSIC_KNOWS)
			all += 1
	for wolf: Wolf in player.get_tree().get_nodes_in_group("wolves"):
		if wolf.pack.threatens():
			most = maxf(most, 1.0 - wolf.global_position.distance_to(player.global_position) / 40.0)
			all += 1
	return clampf(0.2 + most * 0.5 + all * 0.06, 0.0, 1.0) if all > 0 else 0.0


## A piece ends, or a new one begins after a while of silence.
func _change() -> void:
	if _mood == Mood.SILENT:
		_mood = Mood.NIGHT if clock and clock.is_night() else Mood.CALM
		_left = _dice.randf_range(75.0, 130.0)
		_next = 0.0
	else:
		_mood = Mood.SILENT
		_left = _dice.randf_range(Config.MUSIC_RESTS * 0.6, Config.MUSIC_RESTS * 1.4)


func _darken() -> void:
	_sing("dark", LOW[_dice.randi() % LOW.size()], DARK[_mood])
	var more := _dice.randf()
	if _mood == Mood.CALM:
		if more < 0.3:
			_sing("pad", -24 + LOW[_dice.randi() % LOW.size()], -25.0)
	elif more < 0.3:
		_sing("groan", _dice.randi_range(-5, 0), -21.0)
	elif more < 0.45:
		_sing("toll", _dice.randi_range(-5, 0), -21.0)


func _hunted(delta: float) -> void:
	var loud := 0.0 if quiet else threat
	if _drone.stream == null:
		_drone.stream = Sounds.loop("drone")
	if loud > 0.02 and _drone.stream and not _drone.playing:
		_drone.play()
	_drone.volume_db = move_toward(_drone.volume_db, linear_to_db(maxf(loud, 0.0001)) - 13.0, delta * 50.0)
	if _drone.volume_db < -70.0:
		_drone.stop()
	_drum -= delta
	if loud < 0.2 or _drum > 0:
		return
	_drum = lerpf(0.95, 0.46, loud)
	_count += 1
	_sing("drum", 0 if _count % 4 else -3, lerpf(-19.0, -9.0, loud) - (0.0 if _count % 2 else 4.0))


## The sun comes up, and you are still there.
func greet_morning() -> void:
	_mood = Mood.CALM
	_left = 60.0
	_next = 6.0
	for tone: int in [-12, -5, 0]:
		_sing("pad", tone, -17.0)
	get_tree().create_timer(1.5).timeout.connect(_sing.bind("bell", -12, -19.0))


func mourn() -> void:
	_mood = Mood.SILENT
	_left = 30.0
	_sing("dark", -7, -8.0)
	_sing("groan", -3, -14.0)
	_sing("toll", -4, -9.0)


func _sing(kind: String, tone: int, loud: float) -> void:
	var voice := _voices[_turn]
	_turn = (_turn + 1) % _voices.size()
	voice.stream = Sounds.stream(kind)
	voice.pitch_scale = pow(2.0, tone / 12.0)
	voice.volume_db = loud
	voice.play()
