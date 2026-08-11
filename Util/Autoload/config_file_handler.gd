## Autoload node to handle config file reading/writing, mainly for setup and while in menus
extends Node

const VERSION = "0.1.1"
const SETTINGS_FILE_PATH = "user://settings.ini"
var config := ConfigFile.new()

## Default options used when creating the config file for the first time.
## Keybinds use godot's ProjectSettings->InputMap as defaults
const DEFAULT_OPTIONS = {
	# audio
	"master_volume": 0.5,
	"music_volume": 0.5,
	"sfx_volume": 0.5,
	"muted": false,
	# video
	"window_mode": 0, # saved as index
	"resolution": 0, # saved as index
	# input
	"input_scheme": 0, # saved as index
}


func _ready() -> void:
	if not FileAccess.file_exists(SETTINGS_FILE_PATH):
		# example settings to create the file with default values
		config.set_value("metadata", "version", VERSION)
		config.set_value("metadata", "developer_mode", GlobalSettings.DEVELOPER_MODE)
		config.set_value("audio", "master_volume", DEFAULT_OPTIONS["master_volume"])
		config.set_value("audio", "music_volume", DEFAULT_OPTIONS["music_volume"])
		config.set_value("audio", "sfx_volume", DEFAULT_OPTIONS["sfx_volume"])
		config.set_value("audio", "muted", DEFAULT_OPTIONS["muted"])
		config.set_value("video", "window_mode", GlobalSettings.get_current_window_mode_index())
		config.set_value("video", "resolution", DEFAULT_OPTIONS["resolution"])
		config.set_value("input", "input_scheme", DEFAULT_OPTIONS["input_scheme"])
		config.save(SETTINGS_FILE_PATH)
		init_keybinding_config()
		Console.print_line("Created settings.ini file on disk. On linux, this is at ~/.local/share/godot/app_userdata/Secular Bible Camp/settings.ini")
	else:
		config.load(SETTINGS_FILE_PATH)


## Wrapper for checking if the setting exists in the config
func setting_exists(section: StringName, key: StringName) -> bool:
	return config.has_section_key(section, key)


## Write a key: value pair to the given section in config file
func save_setting(section: StringName, key: StringName, value: Variant) -> void:
	config.set_value(section, key, value)
	config.save(SETTINGS_FILE_PATH)


## Read the value for a specific section-key pair
func load_setting(section: StringName, key: StringName) -> Variant:
	return config.get_value(section, key)


## Read all configs for given section into a dictionary
func load_section_settings(section: StringName) -> Dictionary:
	assert(section != "keybinding", "For keybindings, use dedicated function")
	var section_settings: Dictionary = { }
	for key in config.get_section_keys(section):
		section_settings[key] = config.get_value(section, key)
	return section_settings


## Read all keybinds from project and write to config file.
## This can be used to reset to default settings, or to initialize the file for the first time
func init_keybinding_config() -> void:
	InputMap.load_from_project_settings()
	for action in InputMap.get_actions():
		if action.substr(0, 3) == "ui_":
			continue # skip built-in
		var events := InputMap.action_get_events(action)
		var event: InputEvent # leave unset to indicate no keybind
		if not events.is_empty():
			event = events[0]
		save_keybinding(action, event)


## Write an action-key pair to the keybinding section of config file
func save_keybinding(action: StringName, event: InputEvent) -> void:
	var event_str: String
	if not event:
		event_str = "unset"
	elif event is InputEventKey:
		event_str = OS.get_keycode_string(event.physical_keycode)
	elif event is InputEventMouseButton:
		event_str = "mouse_" + str(event.button_index)
	else:
		assert(false, "Unhandled event type: " + str(event))

	save_setting("keybinding", action, event_str)


## Read all keybinding configs from file
func load_keybindings() -> Dictionary[StringName, InputEvent]:
	var keybindings: Dictionary[StringName, InputEvent] = { }
	var keys: PackedStringArray = config.get_section_keys("keybinding")
	for key in keys:
		var input_event: InputEvent
		var event_str: String = config.get_value("keybinding", key)
		if event_str.contains("mouse_"):
			input_event = InputEventMouseButton.new()
			input_event.button_index = int(event_str.split("_")[1])
		else:
			input_event = InputEventKey.new()
			input_event.keycode = OS.find_keycode_from_string(event_str)

		keybindings[key] = input_event
	return keybindings
