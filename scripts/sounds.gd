class_name Sounds
## What you hear. Every sound is made from numbers, with no sound files.

const RATE := 22050
const LOUD := {"moan": -4.0, "alert": 2.0, "lunge": 3.0, "bash": 4.0, "door": -6.0, "step": -16.0, "swing": -9.0, "hit": -1.0, "hurt": -2.0, "fall": -4.0, "shove": -5.0, "nail": 1.0, "scream": 7.0, "crowd": 8.0, "shot": 11.0, "click": -12.0, "glass": 3.0, "chop": 0.0, "timber": 6.0, "stone": -1.0, "wheeze": 1.0,
	"growl": -2.0, "shuffle": -9.0, "snow": -14.0, "road": -15.0, "floor": -13.0, "creak": -15.0, "chirp": -13.0, "owl": -8.0, "heart": -7.0, "eat": -11.0, "rustle": -13.0, "ignition": 1.0, "wolf": 7.0, "snarl": 4.0, "yelp": -1.0, "radio": -9.0, "alarm": 4.0, "clang": 2.0, "bow": -7.0,
	"pad": 0.0, "bell": 0.0, "drum": 0.0}
const FAR := {"crowd": 180.0, "scream": 80.0, "shot": 180.0, "timber": 110.0, "chirp": 80.0, "owl": 110.0, "wolf": 200.0, "shuffle": 20.0, "alarm": 90.0} # others are heard from up to 55 meters
const ECHOES: Array[String] = ["shot", "scream", "timber", "crowd", "owl", "wolf"]
const VARIANTS := 4
const NOTES: Array[String] = ["pad", "bell", "drum"] # of the music. One of each

static var _made := {}
static var _loops := {}
static var _dice := RandomNumberGenerator.new()
static var _task := -1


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


## Makes every sound ahead of time in another thread, so that the game
## doesn't stop when one is heard for the first time.
static func prepare() -> void:
	if _task >= 0:
		return
	_task = WorkerThreadPool.add_task(func() -> void:
		for kind: String in ["wind", "howl", "crackle", "drone", "engine"]:
			_keep_loop.call_deferred(kind, _long(kind))
		var dice := RandomNumberGenerator.new()
		for kind: String in LOUD:
			var all: Array[AudioStreamWAV] = []
			for i in 1 if kind in NOTES else VARIANTS:
				dice.seed = hash(kind) + i
				all.append(_wav(_shape(kind, dice)))
			_keep.call_deferred(kind, all))


static func _keep(kind: String, all: Array[AudioStreamWAV]) -> void:
	_made[kind] = all


static func _keep_loop(kind: String, wav: AudioStreamWAV) -> void:
	_loops[kind] = wav


static func _long(kind: String) -> AudioStreamWAV:
	match kind:
		"wind": return wind()
		"howl": return howl()
		"crackle": return crackle()
		"engine": return engine()
	return drone()


## A sound that goes on forever, or null while it is still being made
static func loop(kind: String) -> AudioStreamWAV:
	return _loops.get(kind)


static func _home(near: Node3D) -> Node:
	var parent: Node = near
	while parent.get_parent() is Node3D:
		parent = parent.get_parent()
	return parent


static func stream(kind: String) -> AudioStreamWAV:
	if not _made.has(kind):
		var all: Array[AudioStreamWAV] = []
		for i in 1 if kind in NOTES else VARIANTS:
			_dice.seed = hash(kind) + i
			all.append(_wav(_shape(kind, _dice)))
		_made[kind] = all
	return _made[kind].pick_random()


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
		"moan": return _voice(dice, 1.7, 92, 66, 0.25, 0.5)
		"alert": return _voice(dice, 0.8, 120, 185, 0.45, 0.8)
		"lunge": return _voice(dice, 0.5, 210, 130, 0.6, 0.95)
		"hurt": return _voice(dice, 0.35, 230, 150, 0.2, 0.7)
		"step": return _thud(dice, 0.13, 90, 0.15, 0.55, 26.0)
		"swing": return _whoosh(dice, 0.24)
		"hit": return _add(_thud(dice, 0.24, 105, 0.7, 0.45, 18.0), _crunch(dice, 0.12, 9, 0.3), 0.8)
		"shove": return _thud(dice, 0.22, 80, 0.6, 0.4, 16.0)
		"fall": return _thud(dice, 0.45, 60, 0.8, 0.35, 9.0)
		"door": return _thud(dice, 0.25, 150, 0.4, 0.3, 18.0)
		"scream": return _voice(dice, 1.3, 430, 610, 0.5, 1.0)
		"crowd": return _many(dice)
		"shot": return _add(_thud(dice, 0.9, 62, 0.7, 0.6, 6.0), _thud(dice, 0.09, 1400, 0.3, 1.0, 45.0), 0.7)
		"click": return _thud(dice, 0.06, 900, 0.5, 0.4, 60.0)
		"nail": return _knocks(dice)
		"chop": return _thud(dice, 0.2, 170, 0.7, 0.7, 24.0)
		"timber": return _thud(dice, 1.3, 46, 0.9, 0.9, 3.2)
		"stone": return _thud(dice, 0.14, 720, 0.4, 0.7, 38.0)
		"wheeze": return _voice(dice, 1.1, 74, 58, 1.3, 0.6)
		"glass": return _shards(dice)
		"growl": return _voice(dice, 1.1, 78, 104, 0.35, 0.75)
		"snow": return _add(_crunch(dice, 0.2, 26, 0.55), _thud(dice, 0.1, 70, 0.25, 0.1, 30.0), 1.0)
		"road": return _add(_thud(dice, 0.12, 95, 0.2, 0.5, 30.0), _crunch(dice, 0.1, 8, 0.25), 1.0)
		"floor": return _thud(dice, 0.2, dice.randf_range(120, 150), 0.6, 0.2, 24.0)
		"shuffle": return _add(_crunch(dice, 0.34, 30, 0.4), _thud(dice, 0.2, 58, 0.5, 0.15, 18.0), 1.0)
		"creak": return _creaking(dice)
		"chirp": return _chirps(dice)
		"owl": return _hoots(dice)
		"heart": return _heartbeat(dice)
		"eat": return _chewing(dice)
		"rustle": return _cloth(dice)
		"ignition": return _ignition(dice)
		"wolf": return _wolf(dice)
		"snarl": return _voice(dice, 0.7, 88, 128, 0.75, 0.8)
		"yelp": return _voice(dice, 0.3, 760, 420, 0.15, 0.95)
		"radio": return _broadcast(dice)
		"bow": return _add(_thud(dice, 0.3, 190, 0.8, 0.1, 15.0), _whoosh(dice, 0.2), 0.6)
		"alarm": return _alarm(dice)
		"clang": return _add(_thud(dice, 0.5, 340, 0.6, 0.15, 9.0), _thud(dice, 0.4, 910, 0.35, 0.1, 13.0), 0.7)
		"pad": return _pad()
		"bell": return _bell()
		"drum": return _thud(dice, 0.9, 50, 0.9, 0.12, 6.5)
		"bash": return _thud(dice, 0.5, 62, 0.95, 0.45, 9.0)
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


## Many grains that break: snow under a boot
static func _crunch(dice: RandomNumberGenerator, seconds: float, grains: int, loud: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	for grain in grains:
		var from := int(pow(dice.randf(), 1.3) * out.size() * 0.8)
		var long := dice.randi_range(60, 260)
		var strong := dice.randf_range(0.3, 1.0) * loud
		var soft := 0.0
		for i in mini(long, out.size() - from):
			var noise := dice.randf_range(-1, 1)
			soft = lerpf(soft, noise, 0.3)
			out[from + i] += (noise * 0.35 + soft) * strong * (1.0 - float(i) / long)
	return out


## Wood that sticks and slips
static func _creaking(dice: RandomNumberGenerator) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(dice.randf_range(0.6, 1.1) * RATE))
	var first := Vector2.ZERO # the last two values of a resonance
	var second := Vector2.ZERO
	var tones := Vector2(dice.randf_range(520, 760), dice.randf_range(1150, 1600))
	var next := 0.0
	for i in out.size():
		var share := float(i) / out.size()
		var push := 0.0
		if i >= next:
			next = i + RATE / lerpf(28.0, 85.0, share) * dice.randf_range(0.8, 1.25)
			push = dice.randf_range(0.5, 1.0)
		first = Vector2(push + 2.0 * 0.985 * cos(TAU * tones.x / RATE) * first.x - 0.985 * 0.985 * first.y, first.x)
		second = Vector2(push + 2.0 * 0.975 * cos(TAU * tones.y / RATE) * second.x - 0.975 * 0.975 * second.y, second.x)
		out[i] = (first.x * 0.09 + second.x * 0.06) * sin(share * PI)
	return out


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


static func _chewing(dice: RandomNumberGenerator) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in 3:
		out.append_array(_crunch(dice, 0.2, 14, 0.5))
		var rest := PackedFloat32Array()
		rest.resize(int(0.12 * RATE))
		out.append_array(rest)
	return out


static func _cloth(dice: RandomNumberGenerator) -> PackedFloat32Array:
	var out := _whoosh(dice, 0.16)
	out.append_array(_whoosh(dice, 0.24))
	return out


# The notes of the music. All are an A.

## Slow strings: three voices, a little apart
## Two small bells struck by a hammer, very quickly
static func _alarm(dice: RandomNumberGenerator) -> PackedFloat32Array:
	var out := _thud(dice, 1.1, 1650, 0.0, 0.0, 9.0)
	for i in 14:
		var stroke := _thud(dice, 0.3, 1650 if i % 2 else 1980, 0.5, 0.12, 16.0)
		var from := int(out.size() * i / 14.5)
		for k in mini(stroke.size(), out.size() - from):
			out[from + k] += stroke[k]
	return out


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


## A low hum that goes on forever. All of its tones fit into 8 seconds.
static func drone() -> AudioStreamWAV:
	var raw := PackedFloat32Array()
	raw.resize(8 * RATE)
	for i in raw.size():
		var time := float(i) / RATE
		var swell := 0.75 + 0.25 * sin(TAU * time / 4.0)
		raw[i] = (sin(TAU * 55.0 * time) + 0.6 * sin(TAU * 55.375 * time) + 0.45 * sin(TAU * 110.25 * time) * swell + 0.3 * sin(TAU * 116.5 * time) * swell + 0.12 * sin(TAU * 220.5 * time)) * 0.32
	return _loop(raw)


## An old motor: four bangs that aren't quite alike, and a rattle
static func engine() -> AudioStreamWAV:
	var dice := RandomNumberGenerator.new()
	dice.seed = 12
	var raw := PackedFloat32Array()
	raw.resize(2 * RATE)
	var soft := 0.0
	for i in raw.size():
		var time := float(i) / RATE
		var bang := fposmod(time * 52.0, 1.0) # 104 in two seconds, so that the ends meet
		var which := int(time * 52.0) % 4
		soft = lerpf(soft, dice.randf_range(-1, 1), 0.2)
		var push := exp(-bang * 5.0) * (1.0 - 0.13 * which)
		raw[i] = (sin(TAU * time * 52.0) * 0.4 + sin(TAU * time * 104.0 + 0.6) * 0.3 + sin(TAU * time * 26.0) * 0.25) * (0.5 + 0.5 * push) + soft * push * 1.1
	return _loop(raw)


## Fire: a soft roar with pops
static func crackle() -> AudioStreamWAV:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var raw := _hiss(dice, 6, 0.05, func(_share: float) -> float: return 0.5)
	for pop in 85:
		var from := dice.randi() % raw.size()
		var strong := pow(dice.randf(), 2.5) * 0.8 + 0.06
		var long := dice.randi_range(30, 260)
		for i in long:
			raw[(from + i) % raw.size()] += dice.randf_range(-1, 1) * strong * exp(-6.0 * i / long)
	return _loop(raw)


## The whistle of a storm around corners
static func howl() -> AudioStreamWAV:
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	var seconds := 9
	var count := seconds * RATE
	var fade := RATE
	var raw := PackedFloat32Array()
	raw.resize(count + fade)
	var last := Vector2.ZERO
	for i in raw.size():
		var share := float(i % count) / count
		var tone := 430.0 + 130.0 * sin(TAU * share) + 60.0 * sin(TAU * 3.0 * share + 2.0)
		last = Vector2(dice.randf_range(-1, 1) * 0.02 + 2.0 * 0.996 * cos(TAU * tone / RATE) * last.x - 0.996 * 0.996 * last.y, last.x)
		raw[i] = clampf(last.x * (0.5 + 0.5 * sin(TAU * 2.0 * share + 0.7)) * 0.3, -1, 1)
	return _loop(_join_ends(raw, count))


static func _hiss(dice: RandomNumberGenerator, seconds: int, soft: float, loud: Callable) -> PackedFloat32Array:
	var count := seconds * RATE
	var raw := PackedFloat32Array()
	raw.resize(count + RATE)
	var low := 0.0
	for i in raw.size():
		low = lerpf(low, dice.randf_range(-1, 1), soft)
		raw[i] = low * loud.call(float(i % count) / count)
	return _join_ends(raw, count)


## What is too much at the end fades into the beginning.
static func _join_ends(raw: PackedFloat32Array, count: int) -> PackedFloat32Array:
	var fade := raw.size() - count
	for i in fade:
		raw[i] = lerpf(raw[count + i], raw[i], float(i) / fade)
	raw.resize(count)
	return raw


static func _loop(raw: PackedFloat32Array) -> AudioStreamWAV:
	var wav := _wav(raw)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = raw.size()
	return wav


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


## Many throats at once
static func _many(dice: RandomNumberGenerator) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(4.0 * RATE))
	for i in 9:
		var tone := dice.randf_range(75, 135)
		var one := _voice(dice, dice.randf_range(1.4, 2.2), tone, tone * 0.75, 0.25, 0.3)
		var from := dice.randi_range(0, out.size() - one.size())
		for k in one.size():
			out[from + k] += one[k]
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
	wav.loop_end = count
	return wav


## Three strokes of a hammer
static func _knocks(dice: RandomNumberGenerator) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in 3:
		out.append_array(_thud(dice, 0.2, 210, 0.7, 0.4, 24.0))
	return out


static func _shards(dice: RandomNumberGenerator) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(0.8 * RATE))
	var bells: Array[Vector3] = [] # tone, start, loudness
	for i in 16:
		bells.append(Vector3(dice.randf_range(1800, 6500), dice.randf_range(0, 0.35), dice.randf_range(0.06, 0.2)))
	for i in out.size():
		var time := float(i) / RATE
		var value := dice.randf_range(-1, 1) * 0.6 * exp(-time * 22.0)
		for bell in bells:
			if time > bell.y:
				value += sin(TAU * bell.x * time) * bell.z * exp(-(time - bell.y) * 16.0)
		out[i] = value
	return out


static func _whoosh(dice: RandomNumberGenerator, seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	var soft := 0.0
	for i in out.size():
		var share := float(i) / out.size()
		soft = lerpf(soft, dice.randf_range(-1, 1), 0.1 + 0.35 * sin(share * PI))
		out[i] = soft * sin(share * PI) * 0.9
	return out
