class_name Hud
extends CanvasLayer
## The few words and bars on the screen.

const PALE := Color(0.86, 0.9, 0.9)

var danger := Danger.new()
var map := MapView.new()
var bag_screen := BagScreen.new()
var build_menu := BuildMenu.new()
var _skill := Label.new() # the one that has just been practised
var _skill_bar := ColorRect.new()
var _skill_back := ColorRect.new()
var _skill_left := 0.0
var _time := Label.new()
var _bars := {} # name -> [bar, back, words]
var _noise := Label.new()
var _points := Label.new()
var _weapon := Label.new()
var _keys := Label.new()
var _aim := ColorRect.new()
var _prompt := Label.new()
var _work := ColorRect.new()
var _news := Label.new()
var _news_left := 0.0
var _debug := Label.new()
var _wounds := Label.new()
var _radio := Label.new()
var _radio_left := 0.0
var _blood := ColorRect.new()
var _frost := ColorRect.new()
var pause := PauseMenu.new()
var _sleep := ColorRect.new()
var _sleep_words := Label.new()
var _end := ColorRect.new()
var _end_words := Label.new()


func _ready() -> void:
	_cover(_frost, Color(0.75, 0.86, 1.0, 0.0))
	_cover(_blood, Color(0.55, 0.02, 0.02, 0.0))
	add_child(danger)
	danger.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	danger.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_label(_time, 26, Control.PRESET_TOP_LEFT, Vector2(28, 20))
	var y := 64.0
	for bar: String in ["Health", "Food", "Warmth", "Breath"]:
		_add_bar(bar, y)
		y += 24.0
	_label(_noise, 17, Control.PRESET_TOP_LEFT, Vector2(28, y + 2))
	_label(_points, 17, Control.PRESET_TOP_LEFT, Vector2(28, y + 28))
	_points.modulate = Color(1.0, 0.78, 0.42)
	_label(_weapon, 19, Control.PRESET_BOTTOM_RIGHT, Vector2(-328, -78))
	_weapon.custom_minimum_size.x = 300
	_weapon.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_aim)
	_aim.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_aim.size = Vector2(4, 4)
	_aim.color = Color(1, 1, 1, 0.85)
	_aim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label(_radio, 18, Control.PRESET_TOP_RIGHT, Vector2(-488, 24))
	_radio.custom_minimum_size.x = 460
	_radio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_radio.modulate = Color(0.8, 0.95, 0.75, 0.0)
	_label(_wounds, 17, Control.PRESET_TOP_LEFT, Vector2(28, y + 54))
	_wounds.modulate = Color(1.0, 0.55, 0.45)
	_label(_debug, 16, Control.PRESET_TOP_LEFT, Vector2(28, y + 140))
	_label(_prompt, 22, Control.PRESET_CENTER_BOTTOM, Vector2(-300, -150))
	_label(_news, 21, Control.PRESET_CENTER_BOTTOM, Vector2(-300, -210))
	for words: Label in [_prompt, _news]:
		words.custom_minimum_size.x = 600
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_work)
	_work.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_work.position += Vector2(-100, -112)
	_work.size = Vector2(0, 5)
	_work.color = Color(0.95, 0.85, 0.6)
	_label(_skill, 16, Control.PRESET_BOTTOM_RIGHT, Vector2(-328, -122))
	_skill.custom_minimum_size.x = 300
	_skill.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for rect: ColorRect in [_skill_back, _skill_bar]:
		add_child(rect)
		rect.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		rect.position += Vector2(-148, -94)
		rect.size = Vector2(120, 4)
		rect.color = Color(0, 0, 0, 0.45) if rect == _skill_back else Color(1.0, 0.78, 0.42)
	_label(_keys, 15, Control.PRESET_BOTTOM_LEFT, Vector2(28, -44))
	_keys.text = "WASD move  ·  Shift run  ·  Ctrl sneak  ·  Left click hit (hold)  ·  Right click shove  ·  Q weapon  ·  G torch  ·  E use  ·  B board up  ·  F flashlight  ·  1 eat  ·  2 bandage  ·  Tab inventory  ·  K skills  ·  M map  ·  Esc pause"
	_keys.modulate.a = 0.7

	add_child(map)
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bag_screen)
	bag_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(build_menu)
	build_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	add_child(pause)
	_cover(_sleep, Color(0.01, 0.015, 0.04, 0.0))
	_middle(_sleep_words, _sleep)
	_sleep_words.modulate.a = 0.0
	_cover(_end, Color(0.03, 0.02, 0.04, 0.0))
	_middle(_end_words, _end)
	_end.visible = false


func show_state(clock: DayClock, player: Player, delta: float) -> void:
	_time.text = "Day %d   %s%s" % [clock.day, clock.text(), "   Blizzard" if player.storm > 0.4 else ""]
	var life := player.health / player.most_health
	_set_bar("Health", life, 0.35)
	_set_bar("Food", player.needs.food / 100.0, Config.WARN_FOOD / 100.0)
	_set_bar("Warmth", player.needs.warmth / 100.0, Config.WARN_WARMTH / 100.0)
	_set_bar("Breath", player.stamina.share(), 0.2)
	_bars["Breath"][2].modulate.a = 0.45 if player.stamina.spent else 1.0
	var warms := {Needs.Place.BY_FIRE: "  by the fire", Needs.Place.INSIDE: "  indoors", Needs.Place.OUTSIDE: ""}
	_bars["Warmth"][2].text = "Warmth" + ("  in the car" if player.car else warms[player.place])

	_blood.color.a = move_toward(_blood.color.a, 0.16 * (1.0 - smoothstep(0.0, 0.45, life)), 0.7 * delta)
	_frost.color.a = 0.14 * (1.0 - smoothstep(0.0, 0.3, player.needs.warmth / 100.0))
	_noise.text = "Silent" if player.noise == 0 else "Quiet" if player.noise <= Config.NOISE_SNEAK else "Heard nearby" if player.noise <= Config.NOISE_WALK else "Loud"
	if player.storm > 0.4 and player.noise > 0:
		_noise.text += ", but the storm covers you"
	_weapon.text = Items.ALL[player.weapon].name if player.weapon != "crowbar" else "Crowbar"
	if player.wear.has(player.weapon):
		_weapon.text += "  %d%%" % ceili(player.condition(player.weapon) * 100)
	if player.torch_up:
		_weapon.text += "  +  Torch"
	if player.weapon == "hammer":
		_weapon.text = "R: build  ·  " + _weapon.text
	if player.weapon == "torch" or player.torch_up:
		_weapon.text += "  %d%%" % ceili(player.torch_left / Config.TORCH_LASTS * 100)
	if player.weapon == "pistol":
		var rounds := player.bag.count("rounds")
		_weapon.text += ": 1 round" if rounds == 1 else ": %d rounds" % rounds
	if player.weapon == "bow":
		var arrows := player.bag.count("arrow")
		_weapon.text += ": 1 arrow" if arrows == 1 else ": %d arrows" % arrows
	_keys.visible = player.car == null
	if player.car:
		_weapon.text = "%d km/h    Fuel %d%%    Car %d%%" % [roundi(absf(player.car.speed) * 3.6), ceili(player.car.fuel / player.car.tank() * 100), ceili(player.car.condition)]
	_aim.position = _aim.get_viewport_rect().size / 2 - _aim.size / 2
	_aim.visible = player.weapon in ["pistol", "bow"] and player.car == null and not player.bag_open and not player.sleeping and not map.visible
	_wounds.text = player.injuries.words()
	var points := player.skills.points_left()
	_points.text = "" if points == 0 else "1 skill point: press K" if points == 1 else "%d skill points: press K" % points
	_noise.modulate = Color(1.0, 0.75, 0.45) if player.noise > Config.NOISE_WALK else Color(1, 1, 1, 0.75)
	var busy := player.dead or player.bag_open or player.placing != null or player.car != null
	var thing := player.thing_in_reach() if not busy else null
	_prompt.text = thing.prompt(player) if thing else ""
	if thing == null and not busy:
		_prompt.text = _gathering(player)
	if not busy and player.silent_target():
		_prompt.text = "Left click: silent attack"
	if not busy and _prompt.text == "":
		var built := player.built_in_reach()
		if built:
			_prompt.text = "Hold X: take the %s apart" % Items.ALL[built.to_dict().thing].name.to_lower()
			if built is Planter:
				_prompt.text = built.state() + "\n" + _prompt.text
	if player.car and not player.bag_open and absf(player.car.speed) < 2.0:
		_prompt.text = "W and S: drive  ·  A and D: steer  ·  F: lights  ·  E: get out"
		if not player.car.runs():
			_prompt.text = "It needs %s  ·  E: get out" % player.car.needs()
	if player.placing:
		_prompt.text = player.placing.hint()
	elif player.bag.count("planks") + player.bag.count("plate") > 0 and not busy:
		var opening := player.opening_in_reach()
		if opening and opening.why_no_board(player.bag) == "":
			_prompt.text += "\n" + opening.board_hint(player.bag)
	_work.size.x = 200.0 * player.work_share()
	_sleep.color.a = move_toward(_sleep.color.a, 0.86 if player.sleeping else 0.0, delta * 1.6)
	_sleep_words.modulate.a = _sleep.color.a
	_sleep_words.text = "Sleeping\n%s\n\nPress E to get up" % clock.text()
	_skill_left -= delta
	for part: CanvasItem in [_skill, _skill_back, _skill_bar]:
		part.modulate.a = clampf(_skill_left, 0.0, 1.0)
	_radio_left -= delta
	_radio.modulate.a = clampf(_radio_left, 0.0, 1.0)
	_news_left -= delta
	_news.modulate.a = clampf(_news_left, 0.0, 1.0)
	_news.position.y = _prompt.position.y - 30.0 - _news.get_minimum_size().y # several lines grow upwards


## What blows would do to the thing in front of you
func _gathering(player: Player) -> String:
	var what: Variant = player.to_gather()
	if what == null:
		return ""
	var tree := what is Dictionary
	var blow := player.gather_blow("tree" if tree else what.kind)
	var title: String = "Fell the tree" if tree else Breakable.NAMES[what.kind]
	if blow == 0:
		return title + ": you need the crowbar or an axe"
	var left := ceili((player._area().tree_left(what) if tree else what.left) / blow - 0.01)
	return "Hold left click: %s (%s)" % [title.to_lower(), "1 blow" if left == 1 else "%d blows" % left]


func tell(text: String) -> void:
	# Several things at once stand below each other.
	_news.text = _news.text + "\n" + text if _news_left > 3.4 else text
	_news_left = 4.0


## What one gets better at just now, and how far the next level is
func show_practice(id: String, _new_level: bool) -> void:
	var skills := build_menu.player.skills
	_skill.text = "%s %d" % [Skills.NAMES[id], skills.levels[id]]
	_skill_bar.size.x = 120.0 * skills.progress(id)
	_skill_left = 2.5


## What the radio says stays longer.
func hear_radio(text: String) -> void:
	_radio.text = "Radio\n" + text
	_radio_left = Config.RADIO_SHOWN


func flash_hurt() -> void:
	_blood.color.a = 0.45


func show_end(clock: DayClock, player: Player) -> void:
	_end_words.text = "%s\n\nYou lasted until day %d, %s\nZombies put down: %d\n\nEnter: choose skills and start again" % [player.died_of, clock.day, clock.text(), player.killed]
	_end.visible = true
	create_tween().tween_property(_end, "color:a", 0.78, 2.0)


func show_pause(on: bool) -> void:
	pause.open(on)


func show_debug(text: String) -> void:
	_debug.text = text


func _add_bar(title: String, y: float) -> void:
	var back := ColorRect.new()
	var bar := ColorRect.new()
	for rect: ColorRect in [back, bar]:
		add_child(rect)
		rect.position = Vector2(30, y + 5)
		rect.size = Vector2(150, 8)
	back.color = Color(0, 0, 0, 0.45)
	var words := Label.new()
	_label(words, 15, Control.PRESET_TOP_LEFT, Vector2(190, y - 3))
	words.text = title
	_bars[title] = [bar, back, words]


func _set_bar(title: String, share: float, low: float) -> void:
	var bar: ColorRect = _bars[title][0]
	bar.size.x = 150.0 * minf(share, 1.0)
	bar.color = Color(1.0, 0.5, 0.25) if share < low else PALE


func _cover(rect: ColorRect, color: Color) -> void:
	add_child(rect)
	rect.color = color
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _middle(words: Label, parent: Control) -> void:
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.add_theme_font_size_override("font_size", 30)
	parent.add_child(words)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _label(label: Label, size: int, preset: Control.LayoutPreset, offset: Vector2) -> void:
	add_child(label)
	label.set_anchors_and_offsets_preset(preset)
	label.position += offset
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	label.add_theme_constant_override("outline_size", 6)
