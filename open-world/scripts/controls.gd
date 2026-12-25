class_name Controls
## The keys of the game, by their place on the keyboard.

const KEYS := {
	"forward": [KEY_W, KEY_UP],
	"back": [KEY_S, KEY_DOWN],
	"left": [KEY_A, KEY_LEFT],
	"right": [KEY_D, KEY_RIGHT],
	"run": [KEY_SHIFT],
	"sneak": [KEY_CTRL, KEY_C],
	"jump": [KEY_SPACE],
	"use": [KEY_E],
	"light": [KEY_F],
	"board": [KEY_B],
	"take_down": [KEY_X],
	"skills": [KEY_K],
	"map": [KEY_M],
	"weapon": [KEY_Q],
	"torch": [KEY_G],
	"turn": [KEY_R],
	"eat": [KEY_1],
	"bandage": [KEY_2],
	"bag": [KEY_TAB, KEY_I],
	"debug": [KEY_F3],
	"full_screen": [KEY_F11],
	"skip_time": [KEY_T],
}

const MOUSE := {"hit": MOUSE_BUTTON_LEFT, "shove": MOUSE_BUTTON_RIGHT}


static func set_up() -> void:
	for action: String in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: Key in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
	for action: String in MOUSE:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE[action]
			InputMap.action_add_event(action, event)
