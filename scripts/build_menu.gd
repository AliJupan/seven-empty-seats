class_name BuildMenu
extends Control
## What can be built, at the bottom of the screen. It opens only with the
## hammer in the hand. Time goes on, and a click leads to picking a place.

const ALL: Array[String] = ["wall", "slit", "gate", "door", "roof", "bed", "chest", "campfire", "planter", "spikes", "snare", "lure", "lamp"]
const WIDE := 112.0

var player: Player
var cards := {} # what -> Button
var _title := Label.new()
var _about := Label.new()
var _row := GridContainer.new()
var _seen := ""


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", BagScreen._box(Color(0.055, 0.06, 0.062, 0.93), 20, Color(1, 1, 1, 0.09)))
	add_child(panel)
	panel.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = GROW_DIRECTION_BOTH
	panel.grow_vertical = GROW_DIRECTION_BEGIN
	panel.position.y -= 60
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	_title.add_theme_font_size_override("font_size", 21)
	column.add_child(_title)
	_about.modulate = BagScreen.PALE
	column.add_child(_about)
	_row.columns = 7
	_row.add_theme_constant_override("h_separation", 6)
	_row.add_theme_constant_override("v_separation", 6)
	column.add_child(_row)
	for id in ALL:
		cards[id] = _card(id)
		_row.add_child(cards[id])
	visible = false


func _card(id: String) -> Button:
	var card := Button.new()
	card.custom_minimum_size = Vector2(WIDE, 134)
	card.focus_mode = FOCUS_NONE
	for look: Array in [["normal", Color(1, 1, 1, 0.07)], ["hover", Color(1, 1, 1, 0.17)], ["pressed", Color(0.93, 0.66, 0.32, 0.35)], ["disabled", Color(1, 1, 1, 0.025)]]:
		card.add_theme_stylebox_override(look[0], BagScreen._box(look[1], 6))
	card.pressed.connect(_choose.bind(id))
	card.mouse_entered.connect(_tell.bind(id))
	var inside := VBoxContainer.new()
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	inside.add_theme_constant_override("separation", 3)
	inside.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(inside)
	inside.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var picture := _picture(id, 58)
	picture.size_flags_horizontal = SIZE_SHRINK_CENTER
	inside.add_child(picture)
	var words := Label.new()
	words.text = Items.ALL[id].name
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_font_size_override("font_size", 14)
	inside.add_child(words)
	var needs := HBoxContainer.new()
	needs.name = "Needs"
	needs.alignment = BoxContainer.ALIGNMENT_CENTER
	needs.add_theme_constant_override("separation", 1)
	needs.mouse_filter = MOUSE_FILTER_IGNORE
	inside.add_child(needs)
	for need: String in Recipes.ALL[id].needs:
		needs.add_child(_picture(need, 22))
		var many := Label.new()
		many.text = str(Recipes.ALL[id].needs[need])
		many.set_meta("need", need)
		many.add_theme_font_size_override("font_size", 14)
		needs.add_child(many)
	return card


func _picture(id: String, wide: float) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = ItemNotes.picture(id)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.custom_minimum_size = Vector2(wide, wide)
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	return picture


func open(on: bool) -> void:
	if on and not player.can_build():
		return
	if on == visible:
		return
	visible = on
	player.bag_open = on
	if on:
		player.stop_placing()
		_title.text = "Build"
		_about.text = "Point at something to see what it is for. R or right click closes."
		_fill()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


func _process(_delta: float) -> void:
	if not visible:
		return
	if not player.can_build():
		open(false)
	elif str(player.bag.counts) != _seen:
		_fill()


## What there isn't enough for is grey, and what is missing red.
func _fill() -> void:
	_seen = str(player.bag.counts)
	for id: String in cards:
		var can := Recipes.can_make(id, player.bag)
		cards[id].disabled = not can
		cards[id].get_child(0).modulate.a = 1.0 if can else 0.55
		for part in cards[id].get_child(0).get_node("Needs").get_children():
			if part is Label:
				var need: String = part.get_meta("need")
				part.modulate = Color.WHITE if player.bag.count(need) >= Recipes.ALL[id].needs[need] else BagScreen.LACKS


func _tell(id: String) -> void:
	_title.text = Items.ALL[id].name
	var have: Array = Recipes.ALL[id].needs.keys().map(func(need: String) -> String: return "%s %d/%d" % [Items.ALL[need].name, player.bag.count(need), Recipes.ALL[id].needs[need]])
	_about.text = "%s   %s" % [ItemNotes.ABOUT[id], "  ·  ".join(have)]


func _choose(id: String) -> void:
	open(false)
	player.start_placing(id, true)


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("shove") or event.is_action_pressed("turn")):
		open(false)
		get_viewport().set_input_as_handled()
