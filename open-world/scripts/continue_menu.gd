class_name ContinueMenu
extends CanvasLayer
## Shown when there is a saved game: go on with it, or give it up.

signal go_on
signal start_new

var on := Button.new()
var fresh := Button.new()
var words := ""


func _init(clock: DayClock) -> void:
	words = "Day %d, %s" % [clock.day, clock.text()]


func _ready() -> void:
	layer = 5
	var all := StartMenu.backdrop(self)
	all.add_child(StartMenu.text_of("Seven Empty Seats: Open World", 40))
	all.add_child(StartMenu.text_of("Your survivor is still out there. " + words, 22, 0.8))
	on.text = "Continue"
	StartMenu.dress(on)
	on.pressed.connect(func() -> void: go_on.emit())
	all.add_child(on)
	fresh.text = "New game (gives up this survivor)"
	fresh.flat = true
	fresh.focus_mode = Control.FOCUS_NONE
	fresh.add_theme_font_size_override("font_size", 19)
	fresh.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fresh.pressed.connect(func() -> void: start_new.emit())
	all.add_child(fresh)
