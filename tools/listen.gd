extends SceneTree
## Measures every sound: length, peak, average loudness and how much is cut
## off. For loops also the jump where they begin again.
## With "-- wav" it also writes them to shots/sounds.
## godot --headless --path . -s res://tools/listen.gd


func _initialize() -> void:
	var write := "wav" in OS.get_cmdline_user_args()
	if write:
		DirAccess.make_dir_recursive_absolute("res://shots/sounds")
	Sounds.prepare()
	for kind: String in Sounds.LOUD:
		for wav: AudioStreamWAV in Sounds.all_of(kind):
			_tell(kind, Sounds.samples(wav))
			if write:
				_write(kind, wav)
	for kind: String in ["wind", "howl", "crackle", "drone", "engine"]:
		var wav := Sounds.wind() if kind == "wind" else Sounds.loop(kind)
		var raw := Sounds.samples(wav)
		_tell(kind, raw)
		print("      jump at the seam %.3f" % absf(raw[0] - raw[-1]))
	quit()


func _write(kind: String, wav: AudioStreamWAV) -> void:
	if wav.format == AudioStreamWAV.FORMAT_16_BITS: # the others are written by bake_sounds.gd
		wav.save_to_wav("res://shots/sounds/%s.wav" % kind)


func _tell(title: String, raw: PackedFloat32Array) -> void:
	var peak := 0.0
	var sum := 0.0
	var cut := 0
	for one in raw:
		peak = maxf(peak, absf(one))
		sum += one * one
		if absf(one) > 1.0:
			cut += 1
	print("%-8s %5.2f s  peak %5.2f  average %6.1f dB  cut %4.1f%%  end %.3f" % [title, raw.size() / AudioServer.get_mix_rate(), peak, linear_to_db(maxf(sqrt(sum / raw.size()), 0.0001)), 100.0 * cut / raw.size(), absf(raw[-1])])
