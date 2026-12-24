extends SceneTree
## Writes the licenses of Godot and what it contains, which must go along
## with the game: godot --headless --path . -s res://tools/license.gd


func _initialize() -> void:
	var text := "This game was made with Godot Engine (https://godotengine.org).\n\n" + Engine.get_license_text() + "\n\nGodot contains work by others:\n"
	for part: Dictionary in Engine.get_copyright_info():
		text += "\n" + part.name + "\n"
		for piece: Dictionary in part.parts:
			text += "  (c) " + "\n  (c) ".join(piece.copyright) + "\n  License: " + piece.license + "\n"
	var all := Engine.get_license_info()
	for name: String in all:
		text += "\n\n--- " + name + " ---\n\n" + all[name]
	var file := FileAccess.open("res://build/LICENSES.txt", FileAccess.WRITE)
	file.store_string(text)
	quit()
