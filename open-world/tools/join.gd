extends SceneTree
## Puts pictures from shots/ together in one: godot --headless --path . -s res://tools/join.gd -- a b c


func _initialize() -> void:
	var names := OS.get_cmdline_user_args()
	var out := Image.create(1280, 360 * ceili(names.size() / 2.0), false, Image.FORMAT_RGB8)
	for i in names.size():
		var one := Image.load_from_file("res://shots/%s.png" % names[i])
		one.convert(Image.FORMAT_RGB8)
		one.resize(640, 360)
		out.blit_rect(one, Rect2i(0, 0, 640, 360), Vector2i(i % 2 * 640, i / 2 * 360))
	out.save_png("res://shots/all.png")
	quit()
