class_name Settings
## What the player likes: kept apart from the saved game.

static var path := "user://settings.json"
static var volume := 0.8
static var music := 0.7
static var mouse := 1.0 # times the usual speed
static var full_screen := false
static var injuries := true # bites, sprains and frostbite


static func load_all() -> void:
	if FileAccess.file_exists(path):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary:
			volume = clampf(float(data.get("volume", volume)), 0.0, 1.0)
			music = clampf(float(data.get("music", music)), 0.0, 1.0)
			mouse = clampf(float(data.get("mouse", mouse)), 0.2, 3.0)
			full_screen = bool(data.get("full_screen", full_screen))
			injuries = bool(data.get("injuries", injuries))
	apply()


static func save() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"volume": volume, "music": music, "mouse": mouse, "full_screen": full_screen, "injuries": injuries}))
	apply()


static func apply() -> void:
	AudioServer.set_bus_mute(0, volume < 0.01)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.01)))
	var bus := AudioServer.get_bus_index("Music")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, music < 0.01)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(music, 0.01)))
	if DisplayServer.get_name() == "headless":
		return
	var now := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if now != full_screen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full_screen else DisplayServer.WINDOW_MODE_MAXIMIZED)
