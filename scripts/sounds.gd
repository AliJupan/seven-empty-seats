class_name Sounds
## What you hear. Every sound is made from numbers, with no sound files.

const RATE := 22050
const LOUD := {"moan": -4.0, "alert": 2.0, "lunge": 3.0, "bash": 4.0, "door": -6.0, "step": -16.0, "swing": -9.0, "hit": -1.0, "hurt": -2.0, "fall": -4.0, "shove": -5.0, "nail": 1.0, "scream": 7.0, "crowd": 8.0, "shot": 9.0, "click": -12.0, "glass": 3.0, "chop": 0.0, "timber": 6.0, "stone": -1.0, "wheeze": 1.0}
const FAR := {"crowd": 180.0, "scream": 80.0, "shot": 180.0, "timber": 110.0} # others are heard from up to 55 meters
const VARIANTS := 3

static var _made := {}
static var _dice := RandomNumberGenerator.new()
static var _task := -1


## Heard from where it happens. The node may vanish: the sound goes on.
static func play_at(near: Node3D, at: Vector3, kind: String) -> void:
	if not near.is_inside_tree():
		return
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = stream(kind)
	speaker.volume_db = LOUD[kind]
	speaker.max_distance = FAR.get(kind, 55.0)
	speaker.unit_size = speaker.max_distance / 11.0
	speaker.pitch_scale = randf_range(0.88, 1.14)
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
		var dice := RandomNumberGenerator.new()
		for kind: String in LOUD:
			var all: Array[AudioStreamWAV] = []
			for i in VARIANTS:
				dice.seed = hash(kind) + i
				all.append(_wav(_shape(kind, dice)))
			_keep.call_deferred(kind, all))


static func _keep(kind: String, all: Array[AudioStreamWAV]) -> void:
	_made[kind] = all


static func _home(near: Node3D) -> Node:
	var parent: Node = near
	while parent.get_parent() is Node3D:
		parent = parent.get_parent()
	return parent


static func stream(kind: String) -> AudioStreamWAV:
	if not _made.has(kind):
		var all: Array[AudioStreamWAV] = []
		for i in VARIANTS:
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
		"hit": return _thud(dice, 0.2, 120, 0.8, 0.5, 20.0)
		"shove": return _thud(dice, 0.22, 80, 0.6, 0.4, 16.0)
		"fall": return _thud(dice, 0.45, 60, 0.8, 0.35, 9.0)
		"door": return _thud(dice, 0.25, 150, 0.4, 0.3, 18.0)
		"scream": return _voice(dice, 1.3, 430, 610, 0.5, 1.0)
		"crowd": return _many(dice)
		"shot": return _thud(dice, 0.7, 75, 0.9, 0.95, 8.0)
		"click": return _thud(dice, 0.06, 900, 0.5, 0.4, 60.0)
		"nail": return _knocks(dice)
		"chop": return _thud(dice, 0.2, 170, 0.7, 0.7, 24.0)
		"timber": return _thud(dice, 1.3, 46, 0.9, 0.9, 3.2)
		"stone": return _thud(dice, 0.14, 720, 0.4, 0.7, 38.0)
		"wheeze": return _voice(dice, 1.1, 74, 58, 1.3, 0.6)
		"glass": return _shards(dice)
		"bash": return _thud(dice, 0.5, 62, 0.95, 0.45, 9.0)
	return PackedFloat32Array([0.0])


## A throat: a buzzing tone through two resonances, rough and breathy
static func _voice(dice: RandomNumberGenerator, seconds: float, from: float, to: float, breath: float, loud: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var count := int(seconds * RATE)
	out.resize(count)
	var turn := 0.0
	var soft := 0.0
	var throat := dice.randf_range(420, 560)
	for i in count:
		var share := float(i) / count
		var tone := lerpf(from, to, share) * (1.0 + 0.03 * sin(i * 0.0021) + 0.02 * sin(i * 0.0073))
		turn += tone / RATE
		var value := 0.0
		for k in range(1, 9):
			var pitch := tone * k
			var strength := exp(-pow((pitch - throat) / 230.0, 2)) + 0.45 * exp(-pow((pitch - throat * 2.3) / 300.0, 2)) + 0.25 / k
			value += sin(TAU * turn * k) * strength
		soft = lerpf(soft, dice.randf_range(-1, 1), 0.25)
		var rough := 0.75 + 0.25 * sin(TAU * i / RATE * 27.0)
		value = value * 0.35 * rough + soft * breath
		out[i] = value * loud * minf(1.0, share * 9.0) * pow(1.0 - share, 0.7)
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
