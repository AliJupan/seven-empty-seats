class_name BagScreen
extends PanelContainer
## What is in the backpack, and beside it what you can make, or the chest
## you opened. Time goes on while it is open.

const HIGHEST := 700.0

var player: Player
var chest: Chest = null
var _title := Label.new()
var _rows := VBoxContainer.new()
var _side_title := Label.new()
var _side := VBoxContainer.new()


func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.08, 0.14, 0.92)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(24)
	add_theme_stylebox_override("panel", style)
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 48)
	add_child(both)
	both.add_child(_column(_title, _rows, 430))
	both.add_child(_column(_side_title, _side, 430))
	visible = false
	player.bag.changed.connect(_fill)


func _column(title: Label, rows: VBoxContainer, wide: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = wide
	column.add_theme_constant_override("separation", 14)
	title.add_theme_font_size_override("font_size", 24)
	column.add_child(title)
	rows.add_theme_constant_override("separation", 3)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new() # there is more than fits on the screen
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(rows)
	column.add_child(scroll)
	return column


func open(on: bool, with: Chest = null) -> void:
	if chest:
		chest.bag.changed.disconnect(_fill)
	chest = with if on else null
	if chest:
		chest.bag.changed.connect(_fill)
	visible = on
	player.bag_open = on
	if on:
		player.stop_placing()
	if on:
		_fill()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


func _fill() -> void:
	if not visible:
		return
	var before := [_rows, _side].map(func(rows: VBoxContainer) -> int: return rows.get_parent().scroll_vertical)
	_clear(_rows)
	_clear(_side)
	_title.text = "Backpack   %d of %d" % [player.bag.size(), player.bag.most]
	for id: String in Items.ALL:
		if player.bag.count(id) == 0:
			continue
		var row := _row(_rows, "%d x %s" % [player.bag.count(id), Items.ALL[id].name])
		if chest:
			row.add_child(_button("Put in", _move.bind(id, player.bag, chest.bag)))
			continue
		var verb := _verb(Items.ALL[id])
		if verb != "":
			row.add_child(_button(verb, player.consume.bind(id)))
		if Config.LASTS.has(id) and player.wear.has(id):
			var mends := _button("Mend %d%%" % ceili(player.condition(id) * 100), player.mend.bind(id))
			mends.disabled = not player.can_mend(id)
			mends.tooltip_text = "Takes: " + Items.ALL[Config.MENDS[id]].name
			row.add_child(mends)
		row.add_child(_button("Throw away", player.bag.take.bind(id)))
	if player.bag.size() == 0:
		_row(_rows, "Empty")
	if chest:
		_fill_chest()
	else:
		_fill_recipes()
	for rows: VBoxContainer in [_rows, _side]:
		rows.get_parent().custom_minimum_size.y = minf(rows.get_combined_minimum_size().y, HIGHEST)
	reset_size()
	await get_tree().process_frame # what one was looking at stays in sight
	_rows.get_parent().scroll_vertical = before[0]
	_side.get_parent().scroll_vertical = before[1]


func _fill_chest() -> void:
	_side_title.text = "Chest   %d of %d" % [chest.bag.size(), chest.bag.most]
	for id: String in Items.ALL:
		if chest.bag.count(id) > 0:
			var row := _row(_side, "%d x %s" % [chest.bag.count(id), Items.ALL[id].name])
			row.add_child(_button("Take", _move.bind(id, chest.bag, player.bag)))
	if chest.bag.size() == 0:
		_row(_side, "Empty")


func _fill_recipes() -> void:
	_side_title.text = "Make or build"
	for id: String in Recipes.ALL:
		var many: int = Recipes.ALL[id].makes + player.more_from(id)
		var row := _row(_side, Items.ALL[id].name if many == 1 else "%d x %s" % [many, Items.ALL[id].name])
		var needs := Label.new()
		needs.text = Recipes.text(id)
		needs.modulate.a = 0.65
		row.add_child(needs)
		var built := Recipes.is_built(id)
		var button := _button("Build" if built else "Make", player.start_placing.bind(id, true) if built else player.craft.bind(id))
		button.disabled = not Recipes.can_make(id, player.bag) or not player.has_fire_for(id)
		row.add_child(button)


## One of them, or the whole handful of small things
func _move(id: String, from: Bag, to: Bag) -> void:
	for i in mini(from.count(id), Items.ALL[id].get("stack", 1)):
		if not to.add(id):
			player.says.emit("There is no room for it")
			return
		from.take(id)


func _verb(item: Dictionary) -> String:
	return "Eat" if item.has("food") else "Use" if item.has("health") or item.has("cures") or item.has("splint") else "Wear" if item.has("wear") or item.has("gear") else "Place" if item.has("place") else "Hold" if item.has("weapon") else "Listen" if item.has("listen") else ""


func _row(parent: VBoxContainer, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 28
	row.add_theme_constant_override("separation", 10)
	var words := Label.new()
	words.text = text
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_font_size_override("font_size", 19)
	row.add_child(words)
	parent.add_child(row)
	return row


## At once, so that counting and clicking never meet old rows
func _clear(rows: VBoxContainer) -> void:
	for row in rows.get_children():
		rows.remove_child(row)
		row.queue_free()


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(84, 28)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button
