class_name Music
extends Node
## Quiet music, made up while you play from a few single notes, so it never
## repeats. It comes and goes. When something hunts you it gives way to
## drums. It only knows what the arcs on the screen show as well.

enum Mood {SILENT, CALM, NIGHT}

## Half tones away from A
const CHORDS := {
	Mood.CALM: [[0, 3, 7], [-4, 0, 3], [3, 7, 10], [-2, 2, 5]],
	Mood.NIGHT: [[0, 3, 7], [-7, -4, 0], [0, 3, 7], [-4, 0, 3], [1, 5, 8]],
}
const SCALE := [0, 3, 5, 7, 10, 12, 15]
const BEAT := 1.05 # seconds
const BEATS := 8 # for each chord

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
var _beat := 0.0
var _count := 0
var _chord := 0
var _note := 3 # where the melody is in SCALE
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
	_beat -= delta
	if _beat <= 0:
		_beat += BEAT
		_play_beat()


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
		_count = 0
		_beat = 0.0
	else:
		_mood = Mood.SILENT
		_left = _dice.randf_range(Config.MUSIC_RESTS * 0.6, Config.MUSIC_RESTS * 1.4)


func _play_beat() -> void:
	var chords: Array = CHORDS[_mood]
	if _count % BEATS == 0:
		_chord = _count / BEATS % chords.size()
		for tone: int in chords[_chord]:
			_sing("pad", tone, -21.0)
		_sing("pad", chords[_chord][0] - 12, -20.0)
	elif _dice.randf() < (0.42 if _mood == Mood.CALM else 0.24):
		# The melody goes in small steps, and rests on a tone of the chord.
		_note = clampi(_note + _dice.randi_range(-2, 2), 0, SCALE.size() - 1)
		var tone: int = SCALE[_note]
		if _count % BEATS in [4, 6]:
			tone = chords[_chord % chords.size()][_dice.randi() % 3] + (12 if _dice.randf() < 0.4 else 0)
		_sing("bell", tone, _dice.randf_range(-20.0, -15.0))
	_count += 1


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
	_count = 0
	_beat = 2.4
	var tones := [3, 7, 10, 15, 19]
	for i in tones.size():
		get_tree().create_timer(0.02 + i * 0.32).timeout.connect(_sing.bind("bell", tones[i], -13.0))


func mourn() -> void:
	_mood = Mood.SILENT
	_left = 30.0
	for tone: int in [-12, -5, 0, 3]:
		_sing("pad", tone, -12.0)
	_sing("drum", -5, -8.0)


func _sing(kind: String, tone: int, loud: float) -> void:
	var voice := _voices[_turn]
	_turn = (_turn + 1) % _voices.size()
	voice.stream = Sounds.stream(kind)
	voice.pitch_scale = pow(2.0, tone / 12.0)
	voice.volume_db = loud
	voice.play()
