class_name StartMenu
extends CanvasLayer
## Spend points on the skills: before the game, and later on what you
## earned by surviving.

signal started(skills: Skills)
signal back

const WARM := Color(1.0, 0.78, 0.42)

var skills := Skills.new()
var in_game := false
var has_save := false # then there is a way back to it
var return_button := Button.new()
var more := {} # skill -> the button that raises it
var less := {} # and the one that takes a point back
var go := Button.new()
var _points := Label.new()
var _numbers := {}
var _pips := {} # skill -> ten small bars
var _now := {}
var _next := {}


## With the skills of a running game. What was learned earlier stays.
func continue_with(now: Skills) -> void:
	in_game = true
	skills.from_dict(now.to_dict())
	skills.kept = skills.levels.duplicate()


func _ready() -> void:
	layer = 5
	if not in_game:
		skills = Skills.new(Skills.last)
	var all := backdrop(self)
	all.add_child(text_of("Skills" if in_game else "Seven Empty Seats: Open World", 40))
	all.add_child(text_of("You earn %d points for every night you survive." % Config.POINTS_A_NIGHT if in_game else "Survive as long as you can. What is your survivor good at?", 20, 0.75))
	_points = text_of("", 24)
	_points.modulate = WARM
	all.add_child(_points)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	all.add_child(rows)
	for id: String in Skills.NAMES:
		rows.add_child(_row(id))
	go.text = "Go on" if in_game else "Start"
	dress(go)
	go.pressed.connect(finish)
	all.add_child(go)
	if has_save:
		plain(return_button, "Back to the saved game")
		return_button.pressed.connect(func() -> void: back.emit())
		all.add_child(return_button)
	_show()


## Name, minus, number, plus, ten bars, and what it does now and one level up
func _row(id: String) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.15, 0.24, 0.95)
	style.set_corner_radius_all(8)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	panel.add_theme_stylebox_override("panel", style)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	panel.add_child(line)
	var title := text_of(Skills.NAMES[id], 23)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.custom_minimum_size.x = 112
	line.add_child(title)
	less[id] = _step("-", id, skills.lower)
	line.add_child(less[id])
	var number := text_of("", 30)
	number.custom_minimum_size.x = 44
	number.modulate = WARM
	_numbers[id] = number
	line.add_child(number)
	more[id] = _step("+", id, skills.raise)
	line.add_child(more[id])
	var pips := HBoxContainer.new()
	pips.add_theme_constant_override("separation", 4)
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in Skills.HIGHEST:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(12, 24)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.add_child(pip)
	_pips[id] = pips
	line.add_child(pips)
	var words := VBoxContainer.new()
	words.custom_minimum_size.x = 540
	words.add_theme_constant_override("separation", 0)
	_now[id] = text_of("", 16, 0.95)
	_next[id] = text_of("", 14, 0.55)
	for label: Label in [_now[id], _next[id]]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words.add_child(label)
	line.add_child(words)
	return panel


func _step(sign_text: String, id: String, does: Callable) -> Button:
	var button := Button.new()
	button.text = sign_text
	button.custom_minimum_size = Vector2(40, 40)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 24)
	button.pressed.connect(func() -> void:
		does.call(id)
		_show())
	return button


func _show() -> void:
	var left := skills.points_left()
	_points.text = "You have learned everything" if skills.spent() == Skills.most() else "All points spent" if left == 0 else "1 point left" if left == 1 else "%d points left" % left
	for id: String in Skills.NAMES:
		var level: int = skills.levels[id]
		_numbers[id].text = str(level)
		more[id].disabled = not skills.can_raise(id)
		less[id].disabled = not skills.can_lower(id)
		for i in Skills.HIGHEST:
			_pips[id].get_child(i).color = WARM if i < level else Color(0.25, 0.31, 0.42)
		_now[id].text = Skills.text(id, level) if level > Skills.LOWEST else "Nothing special yet"
		_next[id].text = "The most there is" if level == Skills.HIGHEST else "At %d:  %s" % [level + 1, Skills.text(id, level + 1)]


func finish() -> void:
	if not in_game:
		Skills.last = skills.levels.duplicate()
	started.emit(skills)
	queue_free()


## A dark cover over the town, with a column in the middle
static func backdrop(layer_of: CanvasLayer) -> VBoxContainer:
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.05, 0.1, 0.8)
	layer_of.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	layer_of.add_child(middle)
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 18)
	middle.add_child(all)
	return all


## The one button that leads on
static func dress(button: Button) -> void:
	button.custom_minimum_size = Vector2(260, 60)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 26)
	for look: String in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = WARM.lightened(0.25) if look == "hover" else WARM
		style.set_corner_radius_all(8)
		button.add_theme_stylebox_override(look, style)
	for word: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(word, Color(0.12, 0.09, 0.04))


## A button that is only words
static func plain(button: Button, words: String) -> void:
	button.text = words
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 19)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


static func text_of(text: String, size: int, strength := 1.0) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.modulate.a = strength
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
