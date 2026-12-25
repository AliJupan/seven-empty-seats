class_name Sounds
## What you hear. Most of it are recordings, mixed by tools/bake_sounds.gd. The
## rest is made from numbers: the wind, birds, wolves far away, the radio.

const RATE := 22050
const LOUD := {"moan": -4.0, "alert": 2.0, "lunge": 3.0, "bash": 4.0, "door": -6.0, "step": -16.0, "swing": -9.0, "hit": -1.0, "hurt": -2.0, "fall": -4.0, "shove": -5.0, "nail": 1.0, "scream": 7.0, "crowd": 8.0, "shot": 11.0, "click": -12.0, "glass": 3.0, "chop": 0.0, "timber": 6.0, "stone": -1.0, "wheeze": 1.0,
	"growl": -2.0, "shuffle": -9.0, "snow": -14.0, "road": -15.0, "floor": -13.0, "creak": -15.0, "chirp": -13.0, "owl": -8.0, "heart": -7.0, "eat": -11.0, "rustle": -13.0, "ignition": 1.0, "wolf": 7.0, "snarl": 4.0, "yelp": -1.0, "radio": -9.0, "alarm": 4.0, "clang": 2.0, "bow": -7.0,
	"pad": 0.0, "bell": 0.0, "drum": 0.0, "dark": 0.0, "groan": 0.0, "toll": 0.0}
const FAR := {"crowd": 180.0, "scream": 80.0, "shot": 180.0, "timber": 110.0, "chirp": 80.0, "owl": 110.0, "wolf": 200.0, "shuffle": 20.0, "alarm": 90.0} # others are heard from up to 55 meters
const ECHOES: Array[String] = ["shot", "scream", "timber", "crowd", "owl", "wolf"]
const VARIANTS := 4
const NOTES: Array[String] = ["pad", "bell"] # of the music, both an A. One each

static var _made := {}
static var _loops := {}
static var _dice := RandomNumberGenerator.new()
static var _task := -1
static var _box: SoundBox
static var _last := {} # so that the same one isn't heard twice in a row


## Heard from where it happens. The node may vanish: the sound goes on.
static func play_at(near: Node3D, at: Vector3, kind: String, pitch := 1.0) -> void:
	if not near.is_inside_tree():
		return
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = stream(kind)
	speaker.volume_db = LOUD[kind]
	speaker.max_distance = FAR.get(kind, 55.0)
	speaker.unit_size = speaker.max_distance / 11.0
	speaker.bus = Mixer.way(at, kind in ECHOES)
	speaker.pitch_scale = randf_range(0.9, 1.12) * pitch
	speaker.finished.connect(speaker.queue_free)
	_home(near).add_child(speaker)
	speaker.global_position = at
	speaker.play()


## The recordings, and every sound that must be made first. That happens in
## another thread, so that the game doesn't stop when one is first heard.
static func prepare() -> void:
	_open()
	if _task >= 0:
		return
	_task = WorkerThreadPool.add_task(func() -> void:
		_keep_loop.call_deferred("wind", wind())
		var dice := RandomNumberGenerator.new()
		for kind: String in LOUD:
			if not _box.kinds.has(kind):
				_keep.call_deferred(kind, _make(kind, dice)))


static func _open() -> void:
	if _box:
		return
	_box = load("res://assets/sounds.res")
	_made.merge(_box.kinds)
	_loops.merge(_box.loops)


static func _make(kind: String, dice: RandomNumberGenerator) -> Array[AudioStreamWAV]:
	var all: Array[AudioStreamWAV] = []
	for i in 1 if kind in NOTES else VARIANTS:
		dice.seed = hash(kind) + i
		all.append(_wav(_shape(kind, dice)))
	return all


static func _keep(kind: String, all: Array[AudioStreamWAV]) -> void:
	_made[kind] = all


static func _keep_loop(kind: String, wav: AudioStreamWAV) -> void:
	_loops[kind] = wav


## A sound that goes on forever, or null while it is still being made
static func loop(kind: String) -> AudioStreamWAV:
	return _loops.get(kind)


static func _home(near: Node3D) -> Node:
	var parent: Node = near
	while parent.get_parent() is Node3D:
		parent = parent.get_parent()
	return parent


static func stream(kind: String) -> AudioStreamWAV:
	return all_of(kind)[_other(kind)]


## Every version of a sound
static func all_of(kind: String) -> Array:
	_open()
	if not _made.has(kind):
		_made[kind] = _make(kind, _dice)
	return _made[kind]


static func _other(kind: String) -> int:
	var many: int = all_of(kind).size()
	var pick := randi() % many
	if many > 1 and pick == _last.get(kind, -1):
		pick = (pick + 1) % many
	_last[kind] = pick
	return pick


## What a recording or a made sound looks like, for measuring
static func samples(wav: AudioStreamWAV) -> PackedFloat32Array:
	var play := wav.instantiate_playback()
	play.start(0.0)
	var out := PackedFloat32Array()
	for one in play.mix_audio(1.0, int(wav.get_length() * AudioServer.get_mix_rate())):
		out.append(one.x)
	return out


static func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1, 1) * 32000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav


static func _shape(kind: String, dice: RandomNumberGenerator) -> PackedFloat32Array:
	match kind:
		"swing": return _whoosh(dice, 0.24)
		"chirp": return _chirps(dice)
		"owl": return _hoots(dice)
		"heart": return _heartbeat(dice)
		"ignition": return _ignition(dice)
		"wolf": return _wolf(dice)
		"radio": return _broadcast(dice)
		"bow": return _add(_thud(dice, 0.3, 190, 0.8, 0.1, 15.0), _whoosh(dice, 0.2), 0.6)
		"alarm": return _alarm(dice)
		"pad": return _pad()
		"bell": return _bell()
	return PackedFloat32Array([0.0])


## A throat: a buzzing tone through two resonances that move as the mouth
## opens, with an uneven rattle and breath
static func _voice(dice: RandomNumberGenerator, seconds: float, from: float, to: float, breath: float, loud: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var count := int(seconds * RATE)
	out.resize(count)
	var turn := 0.0
	var soft := 0.0
	var shake := 0.0
	var shake_to := 0.0
	var rattle := 0.0
	var throat := dice.randf_range(380, 540)
	var opens := dice.randf_range(1.15, 1.6)
	var strength := PackedFloat32Array()
	strength.resize(12)
	for i in count:
		var share := float(i) / count
		if i % 128 == 0: # what changes slowly
			shake_to = dice.randf_range(-1, 1)
			var now := throat * lerpf(1.0, opens, sin(share * PI))
			var base := lerpf(from, to, share)
			for k in 12:
				var pitch := base * (k + 1)
				strength[k] = exp(-pow((pitch - now) / 170.0, 2)) + 0.5 * exp(-pow((pitch - now * 2.4) / 260.0, 2)) + 0.22 / (k + 1)
		shake = lerpf(shake, shake_to, 0.012)
		turn += lerpf(from, to, share) * (1.0 + 0.06 * shake) / RATE
		var value := 0.0
		for k in 12:
			value += sin(TAU * turn * (k + 1)) * strength[k]
		var noise := dice.randf_range(-1, 1)
		soft = lerpf(soft, noise, 0.25)
		rattle = 0.72 + 0.28 * sin(TAU * turn * 0.5) * (0.6 + 0.4 * shake) # every second push of the throat is weaker
		value = value * 0.45 * rattle + soft * breath * 1.4 * (0.6 + 0.4 * sin(TAU * turn))
		out[i] = value * loud * minf(1.0, share * 9.0) * pow(1.0 - share, 0.7)
	return out


static func _add(one: PackedFloat32Array, other: PackedFloat32Array, loud: float) -> PackedFloat32Array:
	if other.size() > one.size():
		one.resize(other.size())
	for i in other.size():
		one[i] += other[i] * loud
	return one


static func _chirps(dice: RandomNumberGenerator) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var tone := dice.randf_range(3300, 4300)
	for note in dice.randi_range(2, 4):
		var long := int(dice.randf_range(0.07, 0.13) * RATE)
		var turn := 0.0
		var from := tone * (1.12 if note % 2 == 0 else 0.92)
		for i in long:
			var share := float(i) / long
			turn += lerpf(from, from * 0.9, share) / RATE
			out.append(sin(TAU * turn) * sin(share * PI) * 0.5)
		for i in int(0.06 * RATE):
			out.append(0.0)
	return out


## Someone far away, through the hiss of an old radio
static func _broadcast(dice: RandomNumberGenerator) -> PackedFloat32Array:
	var out := _voice(dice, 1.0, 150, 135, 0.1, 0.5)
	for part in 2:
		out.append_array(_voice(dice, dice.randf_range(0.5, 0.9), dice.randf_range(130, 180), 120, 0.1, 0.5))
	var soft := 0.0
	var low := 0.0
	for i in out.size():
		soft = lerpf(soft, out[i], 0.5)
		low = lerpf(low, soft, 0.12)
		var share := float(i) / out.size()
		var hiss := dice.randf_range(-1, 1) * (0.1 + 0.09 * sin(share * 23.0))
		var whistle := sin(TAU * 1400.0 * share * (1.0 + 0.4 * sin(share * 5.0))) * 0.05
		out[i] = (clampf((soft - low) * 1.6, -0.5, 0.5) + hiss + whistle) * minf(1.0, minf(share, 1.0 - share) * 20.0)
	return out


static func _hoots(dice: RandomNumberGenerator) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var tone := dice.randf_range(330, 390)
	for hoot: Vector2 in [Vector2(0.55, 0.5), Vector2(0.14, 0.09), Vector2(0.14, 0.07), Vector2(0.75, 0.05)]:
		var long := int(hoot.x * RATE)
		var turn := 0.0
		for i in long:
			var share := float(i) / long
			turn += tone * (1.0 + 0.05 * sin(share * PI)) / RATE
			out.append((sin(TAU * turn) + 0.15 * sin(TAU * turn * 2.0)) * pow(sin(share * PI), 0.7) * 0.6)
		for i in int(hoot.y * RATE):
			out.append(0.0)
	return out


## The starter whines three times, then the motor catches.
static func _ignition(dice: RandomNumberGenerator) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(1.5 * RATE))
	var soft := 0.0
	var turn := 0.0
	for i in out.size():
		var time := float(i) / RATE
		soft = lerpf(soft, dice.randf_range(-1, 1), 0.3)
		if time < 0.85:
			var pull := absf(sin(time * PI * 3.5))
			turn += (150.0 + 110.0 * pull) / RATE
			out[i] = (sin(TAU * turn) * 0.3 + signf(sin(TAU * turn * 0.5)) * 0.09 + soft * 0.35) * pull
		else:
			var on := time - 0.85
			out[i] = (sin(TAU * 58.0 * on) * 0.55 + soft * 0.8 * exp(-fposmod(on * 58.0, 1.0) * 4.0)) * minf(1.0, on * 20.0) * minf(1.0, (1.5 - time) * 5.0)
	return out


## Up, held for long, and slowly down, with a second one behind it
static func _wolf(dice: RandomNumberGenerator) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(4.6 * RATE))
	for one in 2:
		var tone := dice.randf_range(395, 450) * (1.0 if one == 0 else 1.19)
		var from := int(one * 1.3 * RATE)
		var long := int((3.1 - one * 0.2) * RATE)
		var turn := 0.0
		for i in mini(long, out.size() - from):
			var share := float(i) / long
			var rise := smoothstep(0.0, 0.16, share) * 0.45 - smoothstep(0.6, 1.0, share) * 0.35
			turn += tone * (0.62 + rise + 0.006 * sin(i * 0.0016)) / RATE
			out[from + i] += (sin(TAU * turn) + 0.32 * sin(TAU * turn * 2.0) + 0.1 * sin(TAU * turn * 3.0)) * pow(sin(share * PI), 0.6) * (0.4 - one * 0.12)
	return out


static func _heartbeat(dice: RandomNumberGenerator) -> PackedFloat32Array:
	var out := _thud(dice, 0.2, 52, 0.9, 0.05, 20.0)
	out.append_array(_thud(dice, 0.25, 44, 0.65, 0.04, 18.0))
	return out


## Two small bells struck by a hammer, very quickly
static func _alarm(dice: RandomNumberGenerator) -> PackedFloat32Array:
	var out := _thud(dice, 1.1, 1650, 0.0, 0.0, 9.0)
	for i in 14:
		var stroke := _thud(dice, 0.3, 1650 if i % 2 else 1980, 0.5, 0.12, 16.0)
		var from := int(out.size() * i / 14.5)
		for k in mini(stroke.size(), out.size() - from):
			out[from + k] += stroke[k]
	return out


## Slow strings: three voices, a little apart
static func _pad() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(11.0 * RATE))
	for i in out.size():
		var time := float(i) / RATE
		var value := 0.0
		for apart: float in [0.9972, 1.0, 1.0031]:
			var turn := TAU * 220.0 * apart * time
			value += sin(turn) + 0.34 * sin(turn * 2.0) + 0.14 * sin(turn * 3.0) + 0.05 * sin(turn * 4.0)
		out[i] = value * 0.17 * smoothstep(0.0, 2.6, time) * (1.0 - smoothstep(6.5, 11.0, time))
	return out


## Something between a piano and a music box
static func _bell() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(3.6 * RATE))
	for i in out.size():
		var time := float(i) / RATE
		var turn := TAU * 440.0 * time
		out[i] = (sin(turn) * exp(-time * 1.5) + 0.4 * sin(turn * 2.001) * exp(-time * 2.6) + 0.16 * sin(turn * 3.01) * exp(-time * 5.0) + 0.07 * sin(turn * 5.4) * exp(-time * 12.0)) * 0.55 * minf(1.0, time * 250.0) * minf(1.0, (3.6 - time) * 4.0)
	return out


static func _thud(dice: RandomNumberGenerator, seconds: float, tone: float, body: float, noise: float, fade: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	var turn := 0.0
	var soft := 0.0
	for i in out.size():
		var time := float(i) / RATE
		turn += tone * (1.0 + 1.2 * exp(-time * 40.0)) / RATE
		soft = lerpf(soft, dice.randf_range(-1, 1), 0.35)
		out[i] = (sin(TAU * turn) * body + soft * noise * 1.6 * exp(-time * fade)) * exp(-time * fade) * minf(1.0, time * 600.0)
	return out


## Wind that can go on forever: its end fades into its beginning
static func wind() -> AudioStreamWAV:
	var dice := RandomNumberGenerator.new()
	var count := 6 * RATE
	var fade := RATE
	var raw := PackedFloat32Array()
	raw.resize(count + fade)
	var low := 0.0
	var lower := 0.0
	for i in raw.size():
		var gust := 0.6 + 0.4 * sin(TAU * i / count) * sin(TAU * 2.0 * i / count + 1.0)
		low = lerpf(low, dice.randf_range(-1, 1), 0.05 + 0.05 * gust)
		lower = lerpf(lower, low, 0.12)
		raw[i] = (lower * 2.6 + low * 0.5) * gust
	for i in fade:
		raw[i] = lerpf(raw[count + i], raw[i], float(i) / fade)
	raw.resize(count)
	var wav := _wav(raw)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count - 1 # at count Godot plays one empty sample, which clicks
	return wav


static func _whoosh(dice: RandomNumberGenerator, seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	var soft := 0.0
	for i in out.size():
		var share := float(i) / out.size()
		soft = lerpf(soft, dice.randf_range(-1, 1), 0.1 + 0.35 * sin(share * PI))
		out[i] = soft * sin(share * PI) * 0.9
	return out
