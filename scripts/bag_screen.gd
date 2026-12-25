class_name BagScreen
extends Control
## The backpack: the survivor and what they wear, the places with what is in
## them, and beside it what you can make, or the chest you opened. What is
## built has a menu of its own (BuildMenu). Time goes on while it is open.

const COLUMNS := 6
const PALE := Color(1, 1, 1, 0.6)
const LACKS := Color(0.95, 0.45, 0.36)
const ACCENT := Color(0.93, 0.66, 0.32)
const KINDS := {
	"Survive": ["roast", "fried_fish", "baked", "bandage", "splint", "clothes", "torch", "rod"],
	"Tools": ["hammer", "planks", "nails", "plate", "cloth", "radio"],
	"Weapons": ["knife", "machete", "bat", "axe", "sledge", "spear", "bow", "arrow"],
	"Car": ["ram", "big_tank", "chains", "muffler"],
}

var player: Player
var chest: Chest = null
var slots: Array[ItemSlot] = [] # those of the backpack
var chest_slots: Array[ItemSlot] = []
var buttons := {} # what can be done with the chosen item: words -> Button
var makes := {} # recipe -> Button
const WORN := [["hat", "Hat"], ["scarf", "Scarf"], ["coat", "Coat"], ["armor", "Armor"], ["pack", "Pack"], ["jacket", "Jacket"], ["shirt", "Shirt"], ["jeans", "Jeans"], ["trousers", "Warm pants"], ["boots", "Boots"]]

var _worn := {} # "hand", "left" or a piece of clothing (see Player.worn) -> ItemSlot
var _mirror := Mirror.new()
var _warmth := Label.new()
var _grip := Label.new()
var _bars := {} # name -> ProgressBar
var _title := Label.new()
var _grid := GridContainer.new()
var _side_title := Label.new()
var _tabs := HBoxContainer.new()
var _side := VBoxContainer.new()
var _about := HBoxContainer.new()
var _chosen := "" # id
var _chosen_place := "bag"
var _chosen_piece := "" # of what is worn
var _kind := "Survive"
var _seen := ""
var _stale := true


func _ready() -> void:
	theme = _looks()
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.015, 0.02, 0.55)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(PRESET_CENTER)
	panel.grow_horizontal = GROW_DIRECTION_BOTH
	panel.grow_vertical = GROW_DIRECTION_BOTH
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 34)
	panel.add_child(columns)
	columns.add_child(_person())
	columns.add_child(_backpack())
	columns.add_child(_beside())
	visible = false
	player.bag.changed.connect(_mark)


func _looks() -> Theme:
	var out := Theme.new()
	out.set_stylebox("panel", "PanelContainer", _box(Color(0.055, 0.06, 0.062, 0.97), 26, Color(1, 1, 1, 0.09)))
	out.set_stylebox("normal", "Button", _box(Color(1, 1, 1, 0.08), 8))
	out.set_stylebox("hover", "Button", _box(Color(1, 1, 1, 0.16), 8))
	out.set_stylebox("pressed", "Button", _box(Color(0.93, 0.66, 0.32, 0.35), 8))
	out.set_stylebox("disabled", "Button", _box(Color(1, 1, 1, 0.03), 8))
	out.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.3))
	out.set_stylebox("fill", "ProgressBar", _box(Color(0.82, 0.85, 0.84), 0))
	out.set_font_size("font_size", "Button", 16)
	out.set_font_size("font_size", "Label", 16)
	out.set_stylebox("panel", "TooltipPanel", _box(Color(0.03, 0.03, 0.035, 0.95), 8, Color(1, 1, 1, 0.15)))
	return out


static func _box(color: Color, inside: float, rim := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(3)
	box.set_content_margin_all(inside)
	if inside < 20:
		box.content_margin_top = 4
		box.content_margin_bottom = 4
	if rim.a > 0:
		box.set_border_width_all(1)
		box.border_color = rim
	return box


func _column(title: Label, wide: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(wide, 700)
	column.add_theme_constant_override("separation", 12)
	title.add_theme_font_size_override("font_size", 23)
	column.add_child(title)
	return column


func _scroll(inside: Control, high: float) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = high
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inside.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(inside)
	return scroll


func _person() -> VBoxContainer:
	var title := Label.new()
	title.text = "You"
	var column := _column(title, 296)
	_mirror.custom_minimum_size = Vector2(296, 330)
	_mirror.given.connect(func(from: ItemSlot) -> void: player.consume(from.id))
	column.add_child(_mirror)
	for line: Array in [[["hand", "Right hand"], ["left", "Left hand"]], WORN.slice(0, 5), WORN.slice(5)]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		column.add_child(row)
		for one: Array in line:
			var slot := ItemSlot.new("worn", 54)
			slot.faint = one[1]
			slot.show_item("")
			slot.picked.connect(_pick)
			slot.used.connect(_use)
			slot.given.connect(_put_on)
			row.add_child(slot)
			_worn[one[0]] = slot
		if line.size() == 2:
			_grip.modulate = PALE
			row.add_child(_grip)
	_warmth.modulate = PALE
	column.add_child(_warmth)
	for name_of: String in ["Health", "Food", "Warmth"]: # one can't see the others behind this
		var bar := ProgressBar.new()
		bar.custom_minimum_size.y = 14
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", _box(Color(1, 1, 1, 0.08), 0))
		var line := HBoxContainer.new()
		var words := Label.new()
		words.text = name_of
		words.custom_minimum_size.x = 76
		words.add_theme_font_size_override("font_size", 14)
		bar.size_flags_horizontal = SIZE_EXPAND_FILL
		bar.size_flags_vertical = SIZE_SHRINK_CENTER
		line.add_child(words)
		line.add_child(bar)
		column.add_child(line)
		_bars[name_of] = bar
	return column


func _backpack() -> VBoxContainer:
	var column := _column(_title, 484)
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	column.add_child(_scroll(_grid, 476))
	_about.add_theme_constant_override("separation", 14)
	_about.custom_minimum_size.y = 150
	column.add_child(_about)
	return column


func _beside() -> VBoxContainer:
	var column := _column(_side_title, 484)
	_tabs.add_theme_constant_override("separation", 6)
	column.add_child(_tabs)
	for kind: String in KINDS:
		var tab := _button(kind, _show_kind.bind(kind))
		tab.toggle_mode = true
		_tabs.add_child(tab)
	_side.add_theme_constant_override("separation", 5)
	column.add_child(_scroll(_side, 610))
	return column


func open(on: bool, with: Chest = null) -> void:
	if chest:
		chest.bag.changed.disconnect(_mark)
	chest = with if on else null
	if chest:
		chest.bag.changed.connect(_mark)
	visible = on
	player.bag_open = on
	if on:
		player.stop_placing()
		_fill()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


func _mark() -> void:
	_stale = true


## Once in a picture at most, and never while a click is still being told around
func _process(_delta: float) -> void:
	if not visible:
		return
	for one: Array in [["Health", player.health, player.most_health], ["Food", player.needs.food, 100.0], ["Warmth", player.needs.warmth, 100.0]]:
		var bar: ProgressBar = _bars[one[0]]
		bar.max_value = one[2]
		bar.value = one[1]
		bar.modulate = Color(1.0, 0.45, 0.35) if one[1] < one[2] * 0.3 else Color.WHITE
	if (_stale or _state() != _seen) and not get_viewport().gui_is_dragging():
		_fill()


## What is shown besides the things in the bags
func _state() -> String:
	return str(player.weapon, player.torch_up, player.needs.layers, player.needs.lacks, player.gear, player.place, player.wear)


func _fill() -> void:
	_stale = false
	_seen = _state()
	_mirror.show_like(player)
	_worn.hand.show_item(player.weapon if Items.ALL.has(player.weapon) else "")
	var both := player.two_handed()
	_worn.left.show_item(player.weapon if both else "torch" if player.torch_up else "")
	_worn.left.modulate.a = 0.45 if both else 1.0
	_grip.text = "Both hands" if both else "One hand"
	for one: Array in WORN:
		_worn[one[0]].show_item(player.worn(one[0]))
		if one[0] in Wear.LAYERS and player.worn(one[0]) != "":
			_worn[one[0]].tooltip_text = Wear.LAYER_NAMES[one[0]]
	var cold := player.needs.chilled()
	_warmth.text = "Cold that gets through: %d%%" % roundi(cold * 100)
	_warmth.modulate = LACKS if cold > 1.01 else PALE
	_title.text = "%s   %d of %d" % [Items.ALL[player.pack()].name if player.pack() != "" else "Pockets", player.bag.size(), player.bag.most]
	slots = _show_bag(_grid, player.bag, "bag")
	_clear(_side)
	makes.clear()
	chest_slots = []
	_tabs.visible = chest == null
	if chest:
		_side_title.text = "Chest   %d of %d" % [chest.bag.size(), chest.bag.most]
		var grid := GridContainer.new()
		grid.columns = COLUMNS
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		_side.add_child(grid)
		chest_slots = _show_bag(grid, chest.bag, "chest")
	else:
		_side_title.text = "Make"
		_fill_recipes()
	_choose()


## Fills the places of a bag, one for each stack
func _show_bag(grid: GridContainer, bag: Bag, place: String) -> Array[ItemSlot]:
	var stacks := []
	for id: String in Items.ALL:
		var rest := bag.count(id)
		while rest > 0:
			var here := mini(rest, Items.ALL[id].get("stack", 1))
			stacks.append([id, here])
			rest -= here
	var out: Array[ItemSlot] = []
	for i in maxi(bag.most, stacks.size()):
		var slot: ItemSlot
		if i < grid.get_child_count():
			slot = grid.get_child(i)
		else:
			slot = ItemSlot.new(place)
			slot.picked.connect(_pick)
			slot.used.connect(_use)
			slot.given.connect(_give)
			grid.add_child(slot)
		var id: String = stacks[i][0] if i < stacks.size() else ""
		slot.held = id != "" and place == "bag" and id == player.weapon
		slot.show_item(id, stacks[i][1] if id != "" else 0, player.condition(id) if place == "bag" and id != "" else 1.0)
		out.append(slot)
	while grid.get_child_count() > out.size():
		var last := grid.get_child(-1)
		grid.remove_child(last)
		last.queue_free()
	return out


func _pick(slot: ItemSlot) -> void:
	_chosen = slot.id
	_chosen_place = slot.place
	_chosen_piece = _piece(slot)
	_choose()


## What a place among the worn things is for
func _piece(slot: ItemSlot) -> String:
	return str(_worn.find_key(slot)) if slot.place == "worn" else ""


## The first thing one would do with it
func _use(slot: ItemSlot) -> void:
	if slot == _worn.left and player.torch_up:
		player.raise_torch(false)
	elif slot.place == "worn":
		player.take_off(_piece(slot))
	elif slot.place == "chest":
		_move(slot.id, chest.bag, player.bag)
	elif chest:
		_move(slot.id, player.bag, chest.bag)
	elif _verb(Items.ALL[slot.id]) != "":
		player.consume(slot.id)


## Dragged onto the survivor
func _put_on(to: ItemSlot, from: ItemSlot) -> void:
	if to == _worn.left and from.id == "torch":
		player.raise_torch(true)
	else:
		player.consume(from.id)


## Dragged from one list to the other
func _give(to: ItemSlot, from: ItemSlot) -> void:
	if from.place == "worn":
		player.take_off(_piece(from))
	elif chest:
		_move(from.id, player.bag if from.place == "bag" else chest.bag, player.bag if to.place == "bag" else chest.bag)


## Dragged out of the window: it lands on the ground.
func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is ItemSlot and data.place == "bag"


func _drop_data(_at: Vector2, data: Variant) -> void:
	player.put_down(data.id, data.many)


## Shows what is chosen, and what one can do with it
func _choose() -> void:
	var there := {"bag": player.bag.count(_chosen), "chest": chest.bag.count(_chosen) if chest else 0, "worn": 0}
	for slot: ItemSlot in _worn.values():
		there.worn += 1 if slot.id == _chosen and _piece(slot) == _chosen_piece else 0
	if _chosen != "" and there[_chosen_place] == 0:
		_chosen = ""
	var marked := false
	for slot: ItemSlot in slots + chest_slots + _worn.values():
		slot.chosen = not marked and slot.id != "" and slot.id == _chosen and slot.place == _chosen_place and (slot.place != "worn" or _piece(slot) == _chosen_piece)
		marked = marked or slot.chosen
	_clear(_about)
	buttons.clear()
	if _chosen == "":
		var hint := _words("Click a thing to see what you can do with it.\nDouble click uses it. Drag it out of the window to put it down.", PALE)
		_about.add_child(hint)
		return
	var item: Dictionary = Items.ALL[_chosen]
	var picture := TextureRect.new()
	picture.texture = ItemNotes.picture(_chosen)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.custom_minimum_size = Vector2(120, 120)
	picture.size_flags_vertical = SIZE_SHRINK_BEGIN
	_about.add_child(picture)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 7)
	_about.add_child(text)
	var name_of := _words(Wear.LAYER_NAMES[_chosen_piece] if _chosen_place == "worn" and Wear.LAYER_NAMES.has(_chosen_piece) else item.name, Color.WHITE)
	name_of.add_theme_font_size_override("font_size", 20)
	text.add_child(name_of)
	var about: String = ItemNotes.ABOUT.get(_chosen, "The one you woke up with. It never breaks.")
	if item.has("food"):
		about += " Food +%d." % item.food
	if item.has("health"):
		about += " Health +%d." % item.health
	if player.condition(_chosen) < 1.0:
		about += " %d%% left." % ceili(player.condition(_chosen) * 100)
	if Config.WEAPONS.has(_chosen):
		about = ("Two hands. " if Config.WEAPONS[_chosen].hands == 2 else "One hand. ") + about
	text.add_child(_words(about, PALE))
	if Config.WEAPONS.has(_chosen):
		text.add_child(_strengths(Config.WEAPONS[_chosen]))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	text.add_child(row)
	var many := player.bag.count(_chosen)
	if _chosen_place == "worn":
		if item.has("wear") or item.has("gear") or item.has("basic"):
			_act(row, "Take off", player.take_off.bind(_chosen_piece))
		return
	if _chosen_place == "chest":
		_act(row, "Take", _move.bind(_chosen, chest.bag, player.bag))
		return
	if chest:
		_act(row, "Put in", _move.bind(_chosen, player.bag, chest.bag))
	elif _verb(item) != "":
		_act(row, _verb(item), player.consume.bind(_chosen))
		if _chosen == "torch":
			_act(row, "Put away" if player.torch_up else "Left hand", player.raise_torch.bind(not player.torch_up))
	if Config.LASTS.has(_chosen) and player.wear.has(_chosen):
		var mends := _act(row, "Mend", player.mend.bind(_chosen))
		mends.disabled = not player.can_mend(_chosen)
		mends.tooltip_text = "Takes: " + Items.ALL[Config.MENDS[_chosen]].name
	_act(row, "Put down", player.put_down.bind(_chosen))
	if many > 1:
		_act(row, "Put down all", player.put_down.bind(_chosen, many))


## Three short bars that compare weapons
func _strengths(weapon: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for one: Array in [["Power", weapon.blows / 4.0], ["Speed", 0.45 / weapon.wait], ["Reach", minf(weapon.reach / 3.5, 1.0)]]:
		var words := Label.new()
		words.text = one[0]
		words.add_theme_font_size_override("font_size", 13)
		words.modulate = PALE
		row.add_child(words)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.step = 0.01
		bar.value = one[1]
		bar.custom_minimum_size = Vector2(56, 8)
		bar.size_flags_vertical = SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override("background", _box(Color(1, 1, 1, 0.1), 0))
		row.add_child(bar)
	return row


func _act(row: Control, words: String, action: Callable) -> Button:
	buttons[words] = _button(words, action)
	row.add_child(buttons[words])
	return buttons[words]


func _show_kind(kind: String) -> void:
	_kind = kind
	_side.get_parent().scroll_vertical = 0
	_mark()


func _fill_recipes() -> void:
	for tab: Button in _tabs.get_children():
		tab.set_pressed_no_signal(tab.text == _kind)
	for id: String in KINDS[_kind]:
		var back := PanelContainer.new()
		back.add_theme_stylebox_override("panel", _box(Color(1, 1, 1, 0.045), 8))
		back.tooltip_text = ItemNotes.ABOUT[id]
		_side.add_child(back)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		back.add_child(row)
		row.add_child(_picture(id, 54))
		var middle := VBoxContainer.new()
		middle.size_flags_horizontal = SIZE_EXPAND_FILL
		middle.alignment = BoxContainer.ALIGNMENT_CENTER
		middle.add_theme_constant_override("separation", 2)
		row.add_child(middle)
		var many: int = Recipes.ALL[id].makes + player.more_from(id)
		var words := Label.new()
		words.text = Items.ALL[id].name if many == 1 else "%d x %s" % [many, Items.ALL[id].name]
		middle.add_child(words)
		var needs := HBoxContainer.new()
		needs.add_theme_constant_override("separation", 4)
		middle.add_child(needs)
		for need: String in Recipes.ALL[id].needs:
			_need(needs, need, "%d/%d" % [player.bag.count(need), Recipes.ALL[id].needs[need]], player.bag.count(need) >= Recipes.ALL[id].needs[need])
		var ready := Recipes.can_make(id, player.bag) and player.has_fire_for(id)
		if Recipes.needs_fire(id):
			_need(needs, "campfire", "", player.has_fire_for(id))
		var button := _button("Make", player.craft.bind(id))
		button.disabled = not ready
		button.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(button)
		makes[id] = button


func _need(row: HBoxContainer, id: String, words: String, has: bool) -> void:
	var picture := _picture(id, 26)
	picture.tooltip_text = "A burning stove or campfire" if id == "campfire" else Items.ALL[id].name
	picture.mouse_filter = MOUSE_FILTER_PASS
	picture.modulate = Color.WHITE if has else Color(1.0, 0.5, 0.45, 0.75)
	row.add_child(picture)
	var label := Label.new()
	label.text = words + " "
	label.add_theme_font_size_override("font_size", 14)
	label.modulate = PALE if has else LACKS
	row.add_child(label)


func _picture(id: String, wide: float) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = ItemNotes.picture(id)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.custom_minimum_size = Vector2(wide, wide)
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	return picture


## One of them, or the whole handful of small things
func _move(id: String, from: Bag, to: Bag) -> void:
	for i in mini(from.count(id), Items.ALL[id].get("stack", 1)):
		if not to.add(id):
			player.says.emit("There is no room for it")
			return
		from.take(id)


func _verb(item: Dictionary) -> String:
	return "Eat" if item.has("food") else "Use" if item.has("health") or item.has("cures") or item.has("splint") else "Wear" if item.has("wear") or item.has("gear") or item.has("basic") else "Place" if item.has("place") else "Hold" if item.has("weapon") else "Listen" if item.has("listen") else ""


func _words(text: String, color: Color) -> Label:
	var words := Label.new()
	words.text = text
	words.modulate = color
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	return words


## At once, so that counting and clicking never meet old rows
func _clear(rows: Control) -> void:
	for row in rows.get_children():
		rows.remove_child(row)
		row.queue_free()


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(84, 32)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button
