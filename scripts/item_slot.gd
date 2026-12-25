class_name ItemSlot
extends Control
## One place in the backpack or in a chest, with what lies in it. It can be
## clicked, and dragged somewhere else.

signal picked(slot: ItemSlot) # clicked once
signal used(slot: ItemSlot) # twice, or with the right button
signal given(slot: ItemSlot, from: ItemSlot) # another one was dropped here

const BACK := Color(1, 1, 1, 0.045)
const RIM := Color(1, 1, 1, 0.1)
const CHOSEN := Color(0.93, 0.66, 0.32)

var id := "" # "" for an empty place
var many := 0
var left := 1.0 # share of a tool that is not worn off
var held := false # it is in the hand
var chosen := false:
	set(value):
		chosen = value
		queue_redraw()
var place := "" # which list it belongs to: "bag", "chest", "worn"
var faint := "" # what would belong here
var _over := false


func _init(where: String, wide := 74.0) -> void:
	place = where
	custom_minimum_size = Vector2(wide, wide)
	mouse_entered.connect(_hover.bind(true))
	mouse_exited.connect(_hover.bind(false))


func show_item(what: String, count := 1, condition := 1.0) -> void:
	id = what
	many = count
	left = condition
	tooltip_text = Items.ALL[id].name if id != "" else faint
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if id != "" else CURSOR_ARROW
	queue_redraw()


func _hover(on: bool) -> void:
	_over = on
	queue_redraw()


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	draw_rect(box, Color(1, 1, 1, 0.1) if _over and id != "" else BACK)
	draw_rect(box.grow(-0.5), CHOSEN if chosen else RIM, false, 2.0 if chosen else 1.0)
	var font := get_theme_default_font()
	if id == "":
		if faint != "":
			draw_multiline_string(font, Vector2(4, size.y / 2 - 2), faint, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 12, 2, Color(1, 1, 1, 0.35))
		return
	draw_texture_rect(ItemNotes.picture(id), box.grow(-5), false)
	if many > 1:
		var words := str(many)
		draw_string_outline(font, Vector2(4, size.y - 6), words, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 16, 6, Color(0, 0, 0, 0.8))
		draw_string(font, Vector2(4, size.y - 6), words, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 16)
	if held:
		draw_rect(Rect2(4, 4, 7, 7), CHOSEN)
	if left < 1.0:
		draw_rect(Rect2(5, size.y - 7, size.x - 10, 3), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(5, size.y - 7, (size.x - 10) * left, 3), Color(0.85, 0.3, 0.2).lerp(Color(0.5, 0.8, 0.4), left))


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed) or id == "":
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		picked.emit(self)
		if event.double_click:
			used.emit(self)
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		picked.emit(self)
		used.emit(self)


func _get_drag_data(_at: Vector2) -> Variant:
	if id == "":
		return null
	var picture := TextureRect.new()
	picture.texture = ItemNotes.picture(id)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = size
	picture.position = -size / 2
	var holder := Control.new()
	holder.add_child(picture)
	set_drag_preview(holder)
	return self


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is ItemSlot and data.place != place


func _drop_data(_at: Vector2, data: Variant) -> void:
	given.emit(self, data)
