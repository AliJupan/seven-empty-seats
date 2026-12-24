class_name StartMenu
extends CanvasLayer
## Spend points on the skill tree: before the game, and later on what you
## earned by surviving.

signal started(skills: Skills)
signal back

const WARM := Color(1.0, 0.78, 0.42)

var skills := Skills.new()
var in_game := false
var has_save := false # then there is a way back to it
var return_button := Button.new()
var cards := {} # skill -> Button
var go := Button.new()
var _points := Label.new()
var _links := {} # skill -> the line down to it


## With the skills of a running game. What was taken earlier stays.
func continue_with(now: Skills) -> void:
	in_game = true
	skills.from_dict(now.to_dict())
	skills.kept = skills.chosen.size()


func _ready() -> void:
	layer = 5
	if not in_game:
		skills.chosen = Skills.last.duplicate()
	var all := backdrop(self)
	all.add_child(text_of("Skills" if in_game else "Seven Empty Seats: Open World", 40))
	all.add_child(text_of("You earn a point for every night you survive." if in_game else "Survive as long as you can. What is your survivor good at?", 20, 0.75))
	_points = text_of("", 24)
	_points.modulate = WARM
	all.add_child(_points)
	var tree := HBoxContainer.new()
	tree.add_theme_constant_override("separation", 18)
	all.add_child(tree)
	for title: String in Skills.BRANCHES:
		tree.add_child(_branch(title))
	go.text = "Go on" if in_game else "Start"
	dress(go)
	go.pressed.connect(finish)
	all.add_child(go)
	if has_save:
		plain(return_button, "Back to the saved game")
		return_button.pressed.connect(func() -> void: back.emit())
		all.add_child(return_button)
	_show()


func _branch(title: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	var head := text_of(title, 23)
	head.custom_minimum_size.y = 42
	column.add_child(head)
	for id: String in Skills.BRANCHES[title]:
		if column.get_child_count() > 1:
			var link := ColorRect.new()
			link.custom_minimum_size = Vector2(4, 18)
			link.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			link.mouse_filter = Control.MOUSE_FILTER_IGNORE
			column.add_child(link)
			_links[id] = link
		column.add_child(_card(id))
	return column


func _card(id: String) -> Button:
	var card := Button.new()
	card.custom_minimum_size = Vector2(246, 112)
	card.focus_mode = Control.FOCUS_NONE
	card.pressed.connect(func() -> void:
		skills.toggle(id)
		_show())
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(words)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(text_of(Skills.ALL[id][0], 20))
	var what := text_of(Skills.ALL[id][1], 15, 0.8)
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(what)
	cards[id] = card
	return card


func _show() -> void:
	var left := skills.points_left()
	_points.text = "You have learned everything" if skills.chosen.size() == Skills.ALL.size() else "All points spent" if left == 0 else "1 point left" if left == 1 else "%d points left" % left
	for id: String in cards:
		var card: Button = cards[id]
		var on := skills.has(id)
		var free := skills.can_take(id)
		card.disabled = not on and not free
		card.modulate.a = 1.0 if on or free else 0.45
		for look: String in ["normal", "hover", "pressed", "disabled"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color(0.36, 0.25, 0.1, 0.95) if on else Color(0.1, 0.15, 0.24, 0.95)
			if look == "hover":
				style.bg_color = style.bg_color.lightened(0.1)
			style.border_color = WARM if on else Color(0.45, 0.55, 0.7) if free else Color(0.25, 0.3, 0.4)
			style.set_border_width_all(2)
			style.set_corner_radius_all(8)
			card.add_theme_stylebox_override(look, style)
		if _links.has(id):
			_links[id].color = WARM if on else Color(0.35, 0.42, 0.55)


func finish() -> void:
	if not in_game:
		Skills.last = skills.chosen.duplicate()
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
