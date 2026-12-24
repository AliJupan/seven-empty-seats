extends SceneTree
## Measures every sound: length, peak, average loudness, how much is cut off,
## and how long it takes to make. For loops also the jump where they begin again.
## With "-- wav" it also writes them to shots/sounds.
## godot --headless --path . -s res://tools/listen.gd


func _initialize() -> void:
	var write := "wav" in OS.get_cmdline_user_args()
	if write:
		DirAccess.make_dir_recursive_absolute("res://shots/sounds")
	var dice := RandomNumberGenerator.new()
	var whole := Time.get_ticks_msec()
	for kind: String in Sounds.LOUD:
		var from := Time.get_ticks_msec()
		dice.seed = hash(kind)
		var raw := Sounds._shape(kind, dice)
		_tell(kind, raw, Time.get_ticks_msec() - from)
		if write:
			Sounds._wav(raw).save_to_wav("res://shots/sounds/%s.wav" % kind)
	for loop: Array in [["wind", Sounds.wind], ["howl", Sounds.howl], ["crackle", Sounds.crackle], ["drone", Sounds.drone], ["engine", Sounds.engine]]:
		var from := Time.get_ticks_msec()
		var wav: AudioStreamWAV = loop[1].call()
		var took := Time.get_ticks_msec() - from
		var raw := PackedFloat32Array()
		for i in wav.data.size() / 2:
			raw.append(wav.data.decode_s16(i * 2) / 32000.0)
		_tell(loop[0], raw, took)
		print("      jump at the seam %.3f" % absf(raw[0] - raw[-1]))
		if write:
			wav.save_to_wav("res://shots/sounds/%s.wav" % loop[0])
	print("all: %d ms" % (Time.get_ticks_msec() - whole))
	quit()


func _tell(title: String, raw: PackedFloat32Array, took: int) -> void:
	var peak := 0.0
	var sum := 0.0
	var cut := 0
	for one in raw:
		peak = maxf(peak, absf(one))
		sum += one * one
		if absf(one) > 1.0:
			cut += 1
	print("%-8s %5.2f s  peak %5.2f  average %6.1f dB  cut %4.1f%%  end %.3f  %4d ms" % [title, raw.size() / float(Sounds.RATE), peak, linear_to_db(maxf(sqrt(sum / raw.size()), 0.0001)), 100.0 * cut / raw.size(), absf(raw[-1]), took])
