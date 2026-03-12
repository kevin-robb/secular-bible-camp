extends Node
#### Globally Available Settings ####
## Whether to allow dev keypresses and actions
var DEVELOPER_MODE: bool = false
## Whether the game will capture focus during gameplay
var WIN_CAPTURE_FOCUS: bool = false
## Where screenshots will be saved
var SCREENSHOTS_DIR: String = "user://screenshots"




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
		action = action.substr(1, len(action)-2)  # remove {}
		var keybind: String = GlobalSettings.get_keybind_text(action)
		assert(!keybind.is_empty())
		message = regex.sub(message, keybind, true)
	return message

#push_warning("this is a warning")
#push_error("this is an error")
