## Autoload node to handle config file reading/writing, mainly for setup and while in menus
extends Node

const VERSION = "0.1.1"
const SETTINGS_FILE_PATH = "user://settings.ini"
var config := ConfigFile.new()

## Default options used when creating the config file for the first time.
## Keybinds use godot's ProjectSettings->InputMap as defaults; only rebinds are saved (see InputManager)
const DEFAULT_OPTIONS = {
	# audio
	# (volumes default in VolumeLabelWithSlider, resolution in OptionsMenu)
	"muted": false,
	# video
	"window_mode": 0, # saved as index
	# input
	"device_mode": 0, # InputManager.DeviceMode, saved as index
}


func _ready() -> void:
	if not FileAccess.file_exists(SETTINGS_FILE_PATH):
		# example settings to create the file with default values
		config.set_value("metadata", "version", VERSION)
		config.set_value("metadata", "developer_mode", GlobalSettings.DEVELOPER_MODE)
		config.set_value("audio", "muted", DEFAULT_OPTIONS["muted"])
		config.set_value("video", "window_mode", GlobalSettings.get_current_window_mode_index())
		config.set_value("input", "device_mode", DEFAULT_OPTIONS["device_mode"])
		config.save(SETTINGS_FILE_PATH)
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


## Remove a single section-key pair from the config file (e.g. after migrating it)
func erase_setting(section: StringName, key: StringName) -> void:
	if config.has_section_key(section, key):
		config.erase_section_key(section, key)
		config.save(SETTINGS_FILE_PATH)


## Read the value for a specific section-key pair (or default if it isn't saved)
func load_setting(section: StringName, key: StringName, default: Variant = null) -> Variant:
	return config.get_value(section, key, default)


## Read all configs for given section into a dictionary
func load_section_settings(section: StringName) -> Dictionary:
	assert(not section.begins_with("keybinding"), "For keybindings, use InputManager")
	var section_settings: Dictionary = { }
	for key in config.get_section_keys(section):
		section_settings[key] = config.get_value(section, key)
	return section_settings


## Remove a whole section (e.g. a device's keybinding overrides) from the config file
func erase_section(section: StringName) -> void:
	if config.has_section(section):
		config.erase_section(section)
		config.save(SETTINGS_FILE_PATH)
