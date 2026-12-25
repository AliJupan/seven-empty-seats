class_name PauseMenu
extends CanvasLayer
## The game stands still: settings, and the way out.

signal go_on
signal quit

var on := Button.new()
var leave := Button.new()
var volume := HSlider.new()
var music := HSlider.new()
var mouse := HSlider.new()
var full := CheckButton.new()
var injuries := CheckButton.new()


func _ready() -> void:
	layer = 6
	visible = false
	var all := StartMenu.backdrop(self)
	all.add_child(StartMenu.text_of("Paused", 40))
	all.add_child(StartMenu.text_of("Your game is saved", 19, 0.75))
	_slider(all, "Volume", volume, 0.0, 1.0)
	_slider(all, "Music", music, 0.0, 1.0)
	_slider(all, "Mouse speed", mouse, 0.2, 3.0)
	_switch(all, "Full screen", full)
	_switch(all, "Injuries and sickness", injuries)
	on.text = "Go on"
	StartMenu.dress(on)
	on.pressed.connect(func() -> void: go_on.emit())
	all.add_child(on)
	StartMenu.plain(leave, "Quit the game")
	leave.pressed.connect(func() -> void: quit.emit())
	all.add_child(leave)


func open(yes: bool) -> void:
	if yes:
		volume.set_value_no_signal(Settings.volume)
		music.set_value_no_signal(Settings.music)
		mouse.set_value_no_signal(Settings.mouse)
		full.set_pressed_no_signal(Settings.full_screen)
		injuries.set_pressed_no_signal(Settings.injuries)
	visible = yes


func _switch(parent: Control, title: String, switch: CheckButton) -> void:
	switch.text = title
	switch.focus_mode = Control.FOCUS_NONE
	switch.add_theme_font_size_override("font_size", 20)
	switch.toggled.connect(func(_down: bool) -> void: _changed())
	parent.add_child(switch)


func _slider(parent: Control, title: String, slider: HSlider, low: float, high: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var words := StartMenu.text_of(title, 20)
	words.custom_minimum_size.x = 150
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(words)
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.custom_minimum_size = Vector2(300, 32)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(func(_value: float) -> void: _changed())
	row.add_child(slider)
	parent.add_child(row)


func _changed() -> void:
	Settings.volume = volume.value
	Settings.music = music.value
	Settings.mouse = mouse.value
	Settings.full_screen = full.button_pressed
	Settings.injuries = injuries.button_pressed
	Settings.save()
