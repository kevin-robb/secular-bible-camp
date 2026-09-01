extends Node

#### Globally Available Settings ####
## Whether to allow dev keypresses and actions
static var DEVELOPER_MODE: bool = false
## Whether to boot straight into the game when DEVELOPER_MODE is on
static var DEV_SKIP_MAIN_MENU: bool = false
## Whether the game will capture focus during gameplay
static var WIN_CAPTURE_FOCUS: bool = false
## Where screenshots will be saved
static var SCREENSHOTS_DIR: String = "user://screenshots"

## Supported input peripheral types
enum INPUT_SCHEMES { KEYBOARD_AND_MOUSE, GAMEPAD, TOUCH_SCREEN }
## Which type of input to expect
static var INPUT_SCHEME: INPUT_SCHEMES = INPUT_SCHEMES.KEYBOARD_AND_MOUSE


#### Common Util Functions ####
## Get the current datetime as a sanitized string appropriate for a filename
func datetime() -> String:
	var out: String = ""
	for c: String in Time.get_datetime_string_from_system():
		if c == ':':
			out += '-'
		else:
			out += c
	return out


## Get the keybinding for an action, sanitizing it for display in-game
func get_keybind_text(action: String) -> String:
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	return "" if events.is_empty() else events[0].as_text().trim_suffix(" (Physical)")


## Search the provided text for pattern {action}, replacing with the current keybind for "action"
func fill_keybind_action_text(message: String) -> String:
	var regex: RegEx = RegEx.create_from_string("[{](.)+[}]")
	var result: RegExMatch = regex.search(message)
	if result:
		var action: String = result.get_string()
		action = action.substr(1, len(action) - 2) # remove {}
		var keybind: String = GlobalSettings.get_keybind_text(action)
		assert(!keybind.is_empty())
		message = regex.sub(message, keybind, true)
	return message


## Clean up the official input map's action_name into a more display-friendly version
func sanitize_action_name(action: String) -> String:
	var out: String = ""
	var start_of_word: bool = true
	for c in action:
		if c == '_':
			if not start_of_word:
				out += ' '
			start_of_word = true
		else:
			if start_of_word:
				start_of_word = false
				out += c.to_upper()
			else:
				out += c.to_lower()
	return out

#push_warning("this is a warning")
#push_error("this is an error")

## Supported window modes
const SUPPORTED_WINDOW_MODES: Array[String] = [
	"Full-Screen",
	"Borderless Full-Screen",
	"Windowed",
	"Borderless Windowed",
]


func set_window_mode(index: int) -> void:
	assert(index >= 0 and index < GlobalSettings.SUPPORTED_WINDOW_MODES.size())
	#var m: String = GlobalSettings.SUPPORTED_WINDOW_MODES[index]
	var full: bool = index in [0, 1]
	var borderless: bool = index in [1, 3]
	if full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, borderless)


## Check the current active window mode and get its index
func get_current_window_mode_index() -> int:
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	var borderless: bool = DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS)
	var index: int
	match mode:
		DisplayServer.WINDOW_MODE_FULLSCREEN:
			index = 0
		DisplayServer.WINDOW_MODE_WINDOWED:
			index = 2
		_:
			push_error("Unsupported window mode detected: ", mode)
	if borderless:
		index += 1
	return index

## Supported resolutions
## NOTE: For resizing to work, must disable Game -> Embedding Options -> Embed Game On Next Play
## Also change display/window/size/viewport_width and height, default 1280x720
## Maybe change style from canvas_items to viewport
const SUPPORTED_RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(240, 180),
	Vector2i(1920, 1080),
]


## Set the game resolution and resize the window
func set_resolution(index: int) -> void:
	assert(index >= 0 and index < GlobalSettings.SUPPORTED_RESOLUTIONS.size())
	var r: Vector2i = GlobalSettings.SUPPORTED_RESOLUTIONS[index]
	assert(r in GlobalSettings.SUPPORTED_RESOLUTIONS)
	DisplayServer.window_set_size(r)
	# re-center the window
	@warning_ignore("integer_division")
	var centre_screen: Vector2i = DisplayServer.screen_get_position() + DisplayServer.screen_get_size() / 2
	var window_size: Vector2i = get_window().get_size_with_decorations()
	@warning_ignore("integer_division")
	get_window().set_position(centre_screen - window_size / 2)
