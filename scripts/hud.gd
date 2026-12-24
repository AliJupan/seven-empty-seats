class_name Hud
extends CanvasLayer
## The few words on the screen.

var _time := Label.new()
var _prompt := Label.new()
var _debug := Label.new()
var _breath := ColorRect.new()
var _breath_back := ColorRect.new()
var _pause := ColorRect.new()
var _blood := ColorRect.new()
var _life := ColorRect.new()
var _life_back := ColorRect.new()
var _noise := Label.new()
var _end := Label.new()
var _end_back := ColorRect.new()
var danger := Danger.new()


func _ready() -> void:
	_blood.color = Color(0.55, 0.02, 0.02, 0.0)
	danger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for full: Control in [_blood, danger]:
		add_child(full)
		full.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blood.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label(_noise, 17, Control.PRESET_TOP_LEFT, Vector2(28, 86))
	_label(_time, 26, Control.PRESET_TOP_LEFT, Vector2(28, 20))
	_label(_debug, 16, Control.PRESET_TOP_LEFT, Vector2(28, 130))
	_label(_prompt, 22, Control.PRESET_CENTER_BOTTOM, Vector2(-200, -150))
	_prompt.custom_minimum_size.x = 400
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var keys := Label.new()
	_label(keys, 15, Control.PRESET_BOTTOM_LEFT, Vector2(28, -44))
	keys.text = "WASD move  ·  Mouse look  ·  Shift run  ·  Ctrl sneak  ·  Space jump  ·  Left click hit  ·  Right click shove  ·  E doors  ·  F flashlight  ·  Esc pause"
	keys.modulate.a = 0.7
	for bar: ColorRect in [_life_back, _life, _breath_back, _breath]:
		add_child(bar)
		bar.position = Vector2(30, 60)
		bar.size = Vector2(180, 8)
	for bar: ColorRect in [_breath_back, _breath]:
		bar.position.y = 73
		bar.size.y = 5
	for back: ColorRect in [_breath_back, _life_back]:
		back.color = Color(0, 0, 0, 0.45)

	_pause.color = Color(0.02, 0.04, 0.09, 0.72)
	_pause.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pause)
	var text := Label.new()
	text.text = "Paused\n\nClick to go on  ·  Alt+F4 to quit"
	text.set_anchors_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size", 30)
	_pause.add_child(text)
	_pause.visible = false

	_end_back.color = Color(0.03, 0.02, 0.04, 0.0)
	_end_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_end_back)
	_end_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_end.add_theme_font_size_override("font_size", 30)
	_end_back.add_child(_end)
	_end_back.visible = false


func show_state(clock: DayClock, player: Player) -> void:
	_time.text = "Day %d   %s" % [clock.day, clock.text()]
	_breath.size.x = 180.0 * player.stamina.share()
	_breath.color = Color(0.75, 0.75, 0.78) if player.stamina.spent else Color(0.95, 0.85, 0.6)
	_breath.visible = player.stamina.share() < 1.0
	_breath_back.visible = _breath.visible
	var life := player.health / Config.HEALTH
	_life.size.x = 180.0 * life
	_life.color = Color(0.75, 0.16, 0.14).lerp(Color(0.86, 0.9, 0.9), smoothstep(0.2, 0.7, life))
	_blood.color.a = move_toward(_blood.color.a, 0.16 * (1.0 - smoothstep(0.0, 0.45, life)), 0.012)
	_noise.text = "Silent" if player.noise == 0 else "Quiet" if player.noise <= Config.NOISE_SNEAK else "Heard nearby" if player.noise <= Config.NOISE_WALK else "Loud"
	_noise.modulate = Color(1.0, 0.75, 0.45) if player.noise > Config.NOISE_WALK else Color(1, 1, 1, 0.75)
	var door := player.door_in_reach() if not player.dead else null
	_prompt.text = "" if door == null else "E: close the door" if door.is_open else "E: open the door"


func flash_hurt() -> void:
	_blood.color.a = 0.45


func show_end(clock: DayClock, killed: int) -> void:
	var days := clock.day
	_end.text = "The town got you\n\nYou lasted until day %d, %s\nZombies put down: %d\n\nEnter: start again in a new town" % [days, clock.text(), killed]
	_end_back.visible = true
	create_tween().tween_property(_end_back, "color:a", 0.78, 2.0)


func show_pause(on: bool) -> void:
	_pause.visible = on


func show_debug(text: String) -> void:
	_debug.text = text


func _label(label: Label, size: int, preset: Control.LayoutPreset, offset: Vector2) -> void:
	add_child(label)
	label.set_anchors_and_offsets_preset(preset)
	label.position += offset
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	label.add_theme_constant_override("outline_size", 6)
