class_name BagScreen
extends PanelContainer
## What is in the backpack. Time goes on while it is open.

var player: Player
var _title := Label.new()
var _rows := VBoxContainer.new()


func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.08, 0.14, 0.92)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(24)
	add_theme_stylebox_override("panel", style)
	custom_minimum_size = Vector2(520, 0)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 14)
	add_child(all)
	_title.add_theme_font_size_override("font_size", 24)
	all.add_child(_title)
	_rows.add_theme_constant_override("separation", 8)
	all.add_child(_rows)
	visible = false
	player.bag.changed.connect(_fill)


func open(on: bool) -> void:
	visible = on
	player.bag_open = on
	if on:
		_fill()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


func _fill() -> void:
	if not visible:
		return
	_title.text = "Backpack   %d of %d" % [player.bag.size(), Config.BAG_SIZE]
	for row in _rows.get_children():
		row.queue_free()
	for id: String in Items.ALL:
		if player.bag.count(id) == 0:
			continue
		var item: Dictionary = Items.ALL[id]
		var row := HBoxContainer.new()
		var words := Label.new()
		words.text = "%d x %s" % [player.bag.count(id), item.name]
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_font_size_override("font_size", 19)
		row.add_child(words)
		var verb := "Eat" if item.has("food") else "Use" if item.has("health") else "Wear" if item.has("wear") else ""
		if verb != "":
			row.add_child(_button(verb, player.consume.bind(id)))
		row.add_child(_button("Throw away", player.bag.take.bind(id)))
		_rows.add_child(row)
	if player.bag.size() == 0:
		var empty := Label.new()
		empty.text = "Empty"
		_rows.add_child(empty)


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(84, 34)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button
