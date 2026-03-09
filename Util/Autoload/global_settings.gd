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
	for c in Time.get_datetime_string_from_system():
		if c == ':':
			out += '-'
		else:
			out += c
	return out

#push_warning("this is a warning")
#push_error("this is an error")
