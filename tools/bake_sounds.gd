extends SceneTree
## Cuts the recordings in packs/sounds and mixes them into assets/sounds.res.
## Run tools/unflac.py on the FLAC files first.
## godot --headless --path . -s res://tools/bake_sounds.gd [-- wav]
## With "wav" it also writes each into shots/sounds.
##
## All come from opengameart.org and are CC0. The pistol asks to name its
## maker, Vincent Sevedge (CC BY 3.0), in the file that lies beside it.

const RATE := 44100
const Z := "zombies-sound-pack/x/zombies/zombie-%d.wav"
const DOOR := "door-open-door-close-set/x/qubodup-DoorSet/ogg/qubodup-Door%s.ogg"
const WOOD := "35-wooden-crackshitsdestructions/x/wood_impact/%s.mp3.wav"
const MW := "100-cc0-metal-and-wood-sfx/x/%s.ogg"
const ONE := "100-cc0-sfx/x/%s.ogg"
const TWO := "100-cc0-sfx-2/x/sfx100v2_%s.ogg"
const SNOW := "41-snow-shoe-steps/x/Corsica_S-Snow_Shoes/Corsica_S-Snow_Shoes-%02d.wav"
const ICE := "snow-and-gravel/x/Corsica_S-Walking_in_Snow/Corsica_S-Walking_on_snow_covered_gravel_and_ice_%02d.wav"
const DARK := "dark-ambiences/x/dark_ambiences/ambience-%d.wav"
const MOANS := "zombie-moans/darsycho__zombie-moans_0.ogg"
const ZOMBEY := "zomby-sfx-pack/%s.mp3"
const NOISES := "zombie-noises-and-moans/x/%s.ogg"

## How loud each one is in its loudest fifth of a second, without the deepest
## tones. LOUD in sounds.gd comes on top.
const LEVEL := {"moan": 0.2, "alert": 0.25, "lunge": 0.26, "bash": 0.19, "door": 0.085, "step": 0.06, "hit": 0.17, "hurt": 0.14, "fall": 0.13, "shove": 0.11, "nail": 0.13, "scream": 0.25, "crowd": 0.2, "shot": 0.28, "click": 0.05, "glass": 0.15, "chop": 0.15, "timber": 0.24, "stone": 0.09, "wheeze": 0.2, "growl": 0.24, "shuffle": 0.1, "snow": 0.09, "road": 0.055, "floor": 0.07, "creak": 0.08, "eat": 0.06, "rustle": 0.09, "snarl": 0.24, "yelp": 0.16, "clang": 0.18,
	"dark": 0.16, "groan": 0.12, "toll": 0.14, "drum": 0.15, "howl": 0.2, "crackle": 0.05, "drone": 0.12, "engine": 0.11}

var _read := {}
var _dice := RandomNumberGenerator.new()
var _kinds := {}
var _loops := {}


func _initialize() -> void:
	_dice.seed = 4
	_voices()
	_blows()
	_things()
	_feet()
	_music()
	var box := SoundBox.new()
	box.kinds = _kinds
	box.loops = _loops
	print("saved: ", ResourceSaver.save(box, "res://assets/sounds.res", ResourceSaver.FLAG_COMPRESS))
	quit()


# What is heard

func _voices() -> void:
	# Long and tired. A second throat an octave below makes them less human.
	var long := _parts(cut(MOANS))
	for i in long.size():
		if long[i].size() > 1.6 * RATE:
			_add("moan", _throat(pitch(long[i].slice(0, int(2.6 * RATE)), 0.86), 0.35), 0.7)
	for one: Array in [[Z % 17, 0.8], [Z % 16, 0.74], [Z % 18, 0.78], [Z % 21, 0.76], [ZOMBEY % "06_zombey", 0.84], [ZOMBEY % "03_zombey", 0.8]]:
		_add("moan", _throat(stretch(pitch(cut(one[0]), one[1]), 1.5), 0.4), 0.5)
	for one: Array in [[15, 0.85], [20, 0.9], [19, 0.82], [2, 0.85], [12, 0.8], [4, 0.9], [22, 0.82], [23, 0.86]]:
		_add("growl", _throat(stretch(pitch(cut(Z % one[0]), one[1]), 1.3), 0.45), 0.2)
	for one: Array in [[8, 0.98], [9, 0.95], [10, 0.92], [1, 1.0], [14, 0.95]]:
		_add("alert", _throat(pitch(cut(Z % one[0]), one[1]), 0.4))
	for one: Array in [[11, 1.05], [24, 0.85], [13, 1.08], [6, 1.12], [7, 1.1]]:
		var raw := pitch(cut(Z % one[0]), one[1])
		_add("lunge", mix(_throat(raw, 0.3), pitch(cut(NOISES % "fastzombie1"), 0.9), 0.5))
	for one: Array in [[NOISES % "zombienoise3", 0.7], [NOISES % "zombienoise1", 0.85], [ZOMBEY % "04_zombey_0", 0.8]]:
		_add("wheeze", stretch(pitch(cut(one[0]), one[1]), 1.2))
	# Two voices, far higher than any other zombie
	for one: Array in [[10, 9], [8, 11], [13, 10]]:
		var high := stretch(pitch(cut(Z % one[0]), 2.1), 4.2)
		var rough := stretch(pitch(cut(Z % one[1]), 1.55), 2.6)
		_add("scream", mix(high, rough, 0.7).slice(0, int(1.6 * RATE)), 0.25)
	for i in 3:
		var all := PackedFloat32Array()
		all.resize(5 * RATE)
		for k in 22:
			var from: Array = _raws.moan + _raws.growl
			var raw: PackedFloat32Array = from[_dice.randi() % from.size()]
			raw = pitch(raw, _dice.randf_range(0.8, 1.25))
			all = mix(all, raw, _dice.randf_range(0.3, 1.0), _dice.randf_range(0.0, 3.2))
		_add("crowd", low(all.slice(0, 5 * RATE), 2600.0), 0.6)
	for one: Array in [[5, 1.35], [6, 1.3], [7, 1.25], [3, 1.4]]:
		_add("snarl", mix(pitch(cut(Z % one[0]), one[1]), pitch(cut(Z % 20), 1.5), 0.6))
	for one: Array in [[24, 2.3], [7, 2.6]]:
		_add("yelp", pitch(cut(Z % one[0]), one[1]))
	# You: the blow, and the air it knocks out of you
	for one: Array in [["hit_01", 24], ["hit_02", 13], ["hit_01", 11]]:
		_add("hurt", mix(cut(TWO % one[0]), high(pitch(cut(Z % one[1]), 1.45), 300.0), 0.4, 0.03))


func _blows() -> void:
	# A dull blow, something that breaks, and something wet
	for one: Array in [["wood_hit_09", 1, 1], ["wood_hit_08", 2, 2], ["wood_slam_04", 3, 1], ["wood_slam_01", 4, 2], ["wood_close_01", 1, 2]]:
		var raw := low(pitch(cut(MW % one[0]), 0.8), 1800.0)
		raw = mix(raw, pitch(cut(MW % ("wood_cracking_%02d" % one[1])), 0.75), 0.4, 0.015)
		raw = mix(raw, low(pitch(cut(ONE % ("splash_%02d" % one[2])).slice(0, int(0.22 * RATE)), 0.8), 3500.0), 0.6, 0.01)
		_add("hit", raw)
	for one: String in ["impactwood07", "impactwood08", "impactwood10", "impactwood11", "impactwood12"]:
		var raw := pitch(cut(WOOD % one).slice(0, int(0.9 * RATE)), 0.88)
		_add("bash", mix(fade(raw, 0.4), pitch(cut(ONE % "slam_02"), 0.8), 0.9))
	for one: Array in [["crack01", "impactwood05"], ["crack03", "impactwood04"], ["crack04", "impactwood01"], ["crack06", "impactwood02"]]:
		var raw := pitch(cut(WOOD % one[0]).slice(0, int(1.5 * RATE)), 0.8)
		_add("timber", mix(raw, pitch(cut(WOOD % one[1]).slice(0, int(1.8 * RATE)), 0.75), 0.9, 1.1))
	for one: Array in [["slam_02", 3], ["slam_03", 9], ["slam_06", 14]]:
		_add("fall", mix(low(pitch(cut(ONE % one[0]), 0.75), 900.0), cut(SNOW % one[1]), 0.45, 0.04))
	for one: Array in [["paper_02", "hit_02"], ["paper_01", "hit_01"], ["paper_02", "hit_01"]]:
		_add("shove", mix(low(cut(TWO % one[1]), 900.0), low(cut(ONE % one[0]), 2500.0), 0.5))
	for one: Array in [["wood_hammer_01", 1], ["wood_hammer_02", 2], ["wood_hit_07", 3], ["wood_hit_05", 4]]:
		var raw := mix(pitch(cut(MW % one[0]), 0.85), cut(MW % ("wood_cracking_%02d" % one[1])), 0.45)
		_add("chop", mix(raw, pitch(cut(TWO % "wood_hit_01"), 1.0), 0.6))
	for one: Array in [["metal_hit_04", 1], ["metal_hit_01", 2], ["metal_hit_05", 3], ["metal_hit_01", 1]]:
		_add("stone", mix(pitch(cut(MW % one[0]), 0.9), cut(TWO % ("stones_%02d" % one[1])), 0.8, 0.01))
	for one: Array in [["metal_slam_01", "metal_08"], ["metal_hit_03", "metal_12"], ["metal_sheet_05", "metal_09"], ["metal_sheet_03", "metal_07"]]:
		_add("clang", mix(cut(MW % one[0]), pitch(cut(ONE % one[1]), 0.85), 0.9))
	for one: Array in [["glass_04", "glass_03"], ["glass_05", "glass_02"], ["glass_04", "glass_06"]]:
		_add("glass", mix(mix(cut(TWO % one[1]), cut(ONE % one[0]), 0.9, 0.04), pitch(cut(TWO % "glass_05"), 1.1), 0.35, 0.3))
	for i in 3:
		var raw := PackedFloat32Array()
		for k in 3:
			var stroke := mix(cut(MW % ("wood_hammer_%02d" % (1 + (i + k) % 2))), cut(MW % ("hammer_%02d" % (1 + (i + k) % 4))), 0.35)
			raw = mix(raw, pitch(stroke, _dice.randf_range(0.94, 1.06)), 1.0, k * 0.27)
		_add("nail", raw)
	for raw in _bangs(cut("gunshot-sounds/x/sounds/cz.wav"), 1.1):
		_add("shot", raw)


func _things() -> void:
	for one: String in ["Open05", "Open06", "Open08", "Close06", "Close08", "Close10"]:
		_add("door", cut(DOOR % one))
	for one: String in ["switch_01", "switch_02"]:
		_add("click", cut(TWO % one))
		_add("click", cut(ONE % one))
	var first := cut(ONE % "door_01")
	var second := cut(ONE % "door_02")
	_add("creak", pitch(first.slice(0, int(1.4 * RATE)), 0.8))
	_add("creak", pitch(second.slice(0, int(1.5 * RATE)), 0.72))
	_add("creak", pitch(second.slice(int(1.2 * RATE)), 0.8))
	_add("creak", pitch(cut(MW % "wood_squeak_01"), 0.6))
	for i in 3:
		var raw := low(cut(ONE % "paper_02"), 1800.0)
		for k in 3:
			raw = mix(raw, low(pitch(cut(ICE % (2 + i * 3 + k)), 1.35), 2600.0), 0.5, 0.05 + k * 0.33)
		_add("eat", raw)
	for i in 4:
		_add("rustle", low(pitch(cut(ONE % ("paper_%02d" % (i + 1))), 0.75), 2600.0))
	_loop("engine", _round(cut(TWO % "loop_machine_04"), 0.4))
	# Fire: a soft roar, and wood that bursts
	var fire := PackedFloat32Array()
	fire.resize(9 * RATE)
	var soft := 0.0
	for i in fire.size():
		soft = lerpf(soft, _dice.randf_range(-1, 1), 0.02)
		fire[i] = soft * 0.35
	for i in 90:
		var pop := pitch(cut(MW % ("wood_cracking_%02d" % (1 + _dice.randi() % 4))), _dice.randf_range(0.8, 2.2))
		fire = mix(fire, pop.slice(0, int(_dice.randf_range(0.01, 0.12) * RATE)), pow(_dice.randf(), 2.5) * 0.9, _dice.randf_range(0.0, 8.7))
	_loop("crackle", _round(fire, 0.8))
	var wind := cut("wind/x/wind/Wind.ogg")
	var other := pitch(cut("wind/x/wind/Wind2.ogg"), 0.8)
	_loop("howl", _round(_chain([pitch(wind, 0.75), other, pitch(wind, 0.9)], 1.5), 1.5))


func _feet() -> void:
	for i in [1, 3, 5, 7, 9, 13, 15, 17, 21, 25, 27, 31]:
		_add("snow", cut(SNOW % i))
	for i in [1, 4, 6, 9, 11, 14, 18, 21]:
		_add("road", cut(ICE % i))
	for i in 4:
		_add("floor", mix(cut(TWO % ("footstep_wood_%02d" % (i + 1))), cut(TWO % ("footstep_%02d" % (1 + i % 2))), 0.25))
	for i in [2, 8, 19, 24]:
		_add("step", pitch(cut(SNOW % i), 0.8))
	# One foot, and the other that is dragged after it
	for i in [2, 6, 10, 19, 23, 29]:
		_add("shuffle", mix(pitch(cut(SNOW % i), 0.8), pitch(cut(SNOW % (i + 10)), 0.65), 0.7, 0.22).slice(0, int(1.15 * RATE)), 0.3)


func _music() -> void:
	for i in 5:
		_add("dark", fade(pitch(stretch(cut(DARK % (i + 1)), 2.6 if i in [1, 2, 3] else 1.6), 0.8), 2.0))
	for one: Array in [["door_02", 0.3], ["spring_02", 0.28], ["door_01", 0.25]]:
		_add("groan", fade(low(pitch(cut(ONE % one[0]), one[1]), 900.0), 1.5))
	_add("toll", fade(pitch(cut(ONE % "gong_02"), 0.3), 2.0))
	_add("toll", fade(low(pitch(cut(ONE % "gong_01"), 0.25), 900.0), 2.5))
	_add("drum", mix(low(pitch(cut(TWO % "wood_hit_01"), 0.5), 500.0), low(pitch(cut(ONE % "metal_08"), 0.45), 350.0), 0.6))
	_add("drum", mix(low(pitch(cut(MW % "wood_hit_09"), 0.45), 500.0), low(pitch(cut(ONE % "metal_08"), 0.4), 350.0), 0.6))
	_loop("drone", _round(_chain([pitch(cut(DARK % 1), 0.7), pitch(cut(DARK % 5), 0.7), pitch(cut(DARK % 3), 0.5)], 1.2), 1.2))


# How it is made

var _raws := {}


## Brings it to its level, takes the edges off and packs it.
func _add(kind: String, raw: PackedFloat32Array, end := 0.05) -> void:
	if not _raws.has(kind):
		_raws[kind] = []
		_kinds[kind] = [] as Array[AudioStreamWAV]
	raw = fade(raw, end)
	_raws[kind].append(raw)
	var wav := _pack(_level(raw, LEVEL[kind]))
	_kinds[kind].append(wav)
	_tell(kind + str(_kinds[kind].size()), raw, wav)


func _loop(kind: String, raw: PackedFloat32Array) -> void:
	raw = _level(raw, LEVEL[kind])
	var wav := _pack(raw)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = raw.size() - 1 # at raw.size() Godot plays one empty sample, which clicks
	_loops[kind] = wav
	_tell(kind, raw, wav)


func _tell(title: String, raw: PackedFloat32Array, wav: AudioStreamWAV) -> void:
	var most := 0.0
	for one in _leveled:
		most = maxf(most, absf(one))
	print("%-9s %5.2f s  peak %.2f  loudest %.3f" % [title, raw.size() / float(RATE), most, loudest(_leveled)])
	if "wav" in OS.get_cmdline_user_args():
		DirAccess.make_dir_recursive_absolute("res://shots/sounds")
		var file := FileAccess.open("res://shots/sounds/%s.wav" % title, FileAccess.WRITE)
		file.store_buffer(_file(_leveled))


var _leveled: PackedFloat32Array


## Louder or quieter. What would be cut off is bent instead.
func _level(raw: PackedFloat32Array, goal: float) -> PackedFloat32Array:
	raw = raw.duplicate()
	for turn in 3:
		var by := goal / maxf(loudest(raw), 0.00001)
		for i in raw.size():
			var value := raw[i] * by
			if absf(value) > 0.6:
				value = signf(value) * (0.6 + 0.38 * tanh((absf(value) - 0.6) / 0.38))
			raw[i] = value
	_leveled = raw
	return raw


func _pack(raw: PackedFloat32Array) -> AudioStreamWAV:
	return AudioStreamWAV.load_from_buffer(_file(raw), {"compress/mode": 2, "force/mono": true})


func _file(raw: PackedFloat32Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(44 + raw.size() * 2)
	for part: Array in [[0, "RIFF"], [8, "WAVE"], [12, "fmt "], [36, "data"]]:
		for i in 4:
			out[part[0] + i] = part[1].unicode_at(i)
	out.encode_u32(4, 36 + raw.size() * 2)
	out.encode_u32(16, 16)
	out.encode_u16(20, 1)
	out.encode_u16(22, 1)
	out.encode_u32(24, RATE)
	out.encode_u32(28, RATE * 2)
	out.encode_u16(32, 2)
	out.encode_u16(34, 16)
	out.encode_u32(40, raw.size() * 2)
	for i in raw.size():
		out.encode_s16(44 + i * 2, int(clampf(raw[i], -1, 1) * 32700))
	return out


static func loudest(raw: PackedFloat32Array) -> float:
	var deep := 0.0
	var step := RATE / 20
	var parts: Array[float] = []
	var sum := 0.0
	for i in raw.size():
		deep += (raw[i] - deep) * 0.0211
		sum += (raw[i] - deep) * (raw[i] - deep)
		if i % step == step - 1 or i == raw.size() - 1:
			parts.append(sum)
			sum = 0.0
	var most := 0.0
	for i in parts.size():
		var four := 0.0
		for k in range(i, mini(i + 4, parts.size())):
			four += parts[k]
		most = maxf(most, four)
	return sqrt(most / (step * 4))


## A recording without the silence around it, as loud as it can be
func cut(path: String) -> PackedFloat32Array:
	if _read.has(path):
		return _read[path]
	var whole := ProjectSettings.globalize_path("res://packs/sounds/" + path)
	var stream: AudioStream
	match path.get_extension():
		"ogg": stream = AudioStreamOggVorbis.load_from_file(whole)
		"mp3": stream = AudioStreamMP3.load_from_file(whole)
		_: stream = AudioStreamWAV.load_from_file(whole)
	var play := stream.instantiate_playback()
	play.start(0.0)
	var both := play.mix_audio(1.0, int(stream.get_length() * AudioServer.get_mix_rate()))
	var raw := PackedFloat32Array()
	raw.resize(both.size())
	var middle := 0.0
	for i in both.size():
		raw[i] = (both[i].x + both[i].y) / 2.0
		middle += raw[i]
	middle /= raw.size()
	var most := 0.0
	for i in raw.size():
		raw[i] -= middle
		most = maxf(most, absf(raw[i]))
	var from := 0
	while absf(raw[from]) < most * 0.03:
		from += 1
	var to := raw.size() - 1
	while absf(raw[to]) < most * 0.012:
		to -= 1
	raw = raw.slice(maxi(0, from - 200), to)
	for i in raw.size():
		raw[i] /= most
	_read[path] = raw
	return raw


## Higher and shorter, or lower and longer
func pitch(raw: PackedFloat32Array, by: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int((raw.size() - 1) / by))
	if by > 1.2:
		raw = low(raw, 18000.0 / by)
	for i in out.size():
		var at := i * by
		var k := int(at)
		out[i] = lerpf(raw[k], raw[mini(k + 1, raw.size() - 1)], at - k)
	return out


## Longer without getting lower: pieces that overlap where they fit best
func stretch(raw: PackedFloat32Array, by: float) -> PackedFloat32Array:
	var piece := 2048
	var half := piece / 2
	if raw.size() < piece * 2:
		return raw
	var out := PackedFloat32Array()
	out.resize(int((raw.size() - piece) * by) + half) # or the last piece would be heard again and again
	var last := 0
	for n in range(0, out.size() / half - 1):
		var goal := int(n * half / by)
		var at := clampi(goal, 0, raw.size() - piece - 1)
		if n > 0:
			var best := -INF
			var next := mini(last + half, raw.size() - piece - 1)
			for shift in range(-500, 501, 10):
				var from := clampi(goal + shift, 0, raw.size() - piece - 1)
				var fits := 0.0
				for k in range(0, half, 16):
					fits += raw[from + k] * raw[next + k]
				if fits > best:
					best = fits
					at = from
		for k in piece:
			if n * half + k < out.size():
				out[n * half + k] += raw[at + k] * (0.5 - 0.5 * cos(TAU * k / piece)) if n > 0 or k > half else raw[at + k]
		last = at
	return out


func mix(one: PackedFloat32Array, other: PackedFloat32Array, loud: float, late := 0.0) -> PackedFloat32Array:
	var out := one.duplicate()
	var from := int(late * RATE)
	if out.size() < from + other.size():
		out.resize(from + other.size())
	for i in other.size():
		out[from + i] += other[i] * loud
	return out


func low(raw: PackedFloat32Array, tone: float) -> PackedFloat32Array:
	var by := 1.0 - exp(-TAU * tone / RATE)
	var out := raw.duplicate()
	var a := 0.0
	var b := 0.0
	for i in out.size():
		a += (out[i] - a) * by
		b += (a - b) * by
		out[i] = b
	return out


func high(raw: PackedFloat32Array, tone: float) -> PackedFloat32Array:
	var deep := low(raw, tone)
	for i in deep.size():
		deep[i] = raw[i] - deep[i]
	return deep


func fade(raw: PackedFloat32Array, end: float) -> PackedFloat32Array:
	var out := raw.duplicate()
	var start := mini(120, out.size() / 4)
	for i in start:
		out[i] *= float(i) / start
	var long := mini(int(end * RATE), out.size() / 2)
	for i in long:
		out[-1 - i] *= smoothstep(0.0, 1.0, float(i) / long)
	return out


func _throat(raw: PackedFloat32Array, loud: float) -> PackedFloat32Array:
	return mix(raw, stretch(pitch(raw, 0.5), 0.5), loud)


## Cuts a long recording where it is silent.
func _parts(raw: PackedFloat32Array) -> Array[PackedFloat32Array]:
	var out: Array[PackedFloat32Array] = []
	var from := -1
	var quiet := 0
	for i in range(0, raw.size() - 441, 441):
		var most := 0.0
		for k in 441:
			most = maxf(most, absf(raw[i + k]))
		if most > 0.03:
			if from < 0:
				from = i
			quiet = 0
		elif from >= 0:
			quiet += 1
			if quiet > 12:
				if i - from > RATE / 3:
					out.append(raw.slice(from, i - 5000))
				from = -1
	if from >= 0:
		out.append(raw.slice(from))
	return out


## Every shot in a recording of several
func _bangs(raw: PackedFloat32Array, seconds: float) -> Array[PackedFloat32Array]:
	var out: Array[PackedFloat32Array] = []
	var i := 0
	while i < raw.size():
		if absf(raw[i]) > 0.4:
			out.append(fade(raw.slice(maxi(0, i - 150), i + int(seconds * RATE)), 0.6))
			i += int(seconds * RATE)
		i += 1
	return out


## One after the other, each fading into the next
func _chain(all: Array, over: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = all[0]
	for i in range(1, all.size()):
		var next: PackedFloat32Array = all[i].duplicate()
		out = out.duplicate()
		var long := mini(int(over * RATE), mini(out.size(), next.size()) / 2)
		for k in long:
			out[out.size() - long + k] = out[out.size() - long + k] * sqrt(1.0 - float(k) / long) + next[k] * sqrt(float(k) / long)
		out.append_array(next.slice(long))
	return out


## Its end fades into its beginning.
func _round(raw: PackedFloat32Array, over: float) -> PackedFloat32Array:
	var long := int(over * RATE)
	var out := raw.slice(0, raw.size() - long)
	for k in long:
		out[k] = raw[raw.size() - long + k] * sqrt(1.0 - float(k) / long) + raw[k] * sqrt(float(k) / long)
	return out
