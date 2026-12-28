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
## Whether objects the player can't walk through (trees, rocks, ...) block the player's light at night and in
## dark levels, casting shadows; otherwise light passes through them. Individual objects can opt out with
## EntityStats.blocks_light. Try it live with the "lightblock" console command.
static var LIGHT_BLOCKED_BY_OBJECTS: bool = false

## Canvas layers, bottom to top (the world itself is the default canvas, layer 0).
## The dev console is above all of these (console/canvas_layer in project.godot), and the
## level transition fade is layer 100.
const CANVAS_LAYER_DEBUG_OVERLAY: int = 1
const CANVAS_LAYER_HUD: int = 2
const CANVAS_LAYER_MENUS: int = 3

## Emitted when show_controls_hud changes (options menu checkbox or dev console)
signal show_controls_hud_changed(on: bool)
## Whether the on-screen controls hint panel is shown. Setting it saves to settings.ini.
## Loaded from config by InterfaceMenu at startup.
var show_controls_hud: bool = true:
	set(value):
		show_controls_hud = value
		ConfigFileHandler.save_setting("interface", "show_controls_hud", value)
		show_controls_hud_changed.emit(value)

## Whether the aim direction arrow is always shown around the player, on any input device (otherwise
## only while using the aim keys in keyboard-only mode). Setting it saves to settings.ini.
## Loaded from config by InterfaceMenu at startup.
var always_show_aim_indicator: bool = false:
	set(value):
		always_show_aim_indicator = value
		ConfigFileHandler.save_setting("interface", "always_show_aim_indicator", value)

## Whether the FPS counter is shown. Setting it saves to settings.ini.
## Loaded from config by InterfaceMenu at startup.
var show_fps: bool = true:
	set(value):
		show_fps = value
		ConfigFileHandler.save_setting("interface", "show_fps", value)

## Whether damage numbers pop up when something is hurt. Setting it saves to settings.ini.
## Loaded from config by InterfaceMenu at startup.
var show_damage_numbers: bool = true:
	set(value):
		show_damage_numbers = value
		ConfigFileHandler.save_setting("interface", "show_damage_numbers", value)

## Supported input peripheral types
enum INPUT_SCHEMES { KEYBOARD_AND_MOUSE, GAMEPAD, KEYBOARD_ONLY, TOUCH_SCREEN } # first three match InputManager.Device
## Which type of input is currently in use; kept in sync automatically by InputManager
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


## Get the keybinding for an action on the active input device, for display in-game
func get_keybind_text(action: String) -> String:
	return InputManager.get_action_text(action)


## Replace every {action} in the text with the active input device's keybind for "action"
func fill_keybind_action_text(message: String) -> String:
	return InputManager.fill_keybind_action_text(message)


## Parse a dev console on/off argument: "" toggles, on/1/true/yes and off/0/false/no set explicitly.
## Returns the new state, or -1 (after printing usage) if the argument is invalid.
func parse_console_toggle(param: String, current: bool, usage: String) -> int:
	match param.to_lower():
		"":
			return int(not current)
		"on", "1", "true", "yes", "show":
			return 1
		"off", "0", "false", "no", "hide":
			return 0
	Console.print_error("Invalid argument '%s'. Usage: %s" % [param, usage])
	return -1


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
## Window mode options, by index (saved to config as the index)
const SUPPORTED_WINDOW_MODES: Array[String] = [
	"Full-Screen",
	"Borderless Full-Screen",
	"Windowed",
	"Borderless Windowed",
]
enum WINDOW_MODES { FULLSCREEN = 0, BORDERLESS_FULLSCREEN = 1, WINDOWED = 2, BORDERLESS_WINDOWED = 3 }


## NOTE: window changes go through the root Window node rather than DisplayServer directly, so the
## Window (and its stretched viewport) updates immediately instead of waiting for the OS to report back.
func set_window_mode(index: int) -> void:
	assert(index >= 0 and index < GlobalSettings.SUPPORTED_WINDOW_MODES.size())
	var window: Window = get_window()
	match index:
		WINDOW_MODES.FULLSCREEN:
			# exclusive full-screen (Godot's MODE_FULLSCREEN is the borderless kind)
			window.borderless = false
			window.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
		WINDOW_MODES.BORDERLESS_FULLSCREEN:
			window.borderless = false
			window.mode = Window.MODE_FULLSCREEN
		_:
			window.mode = Window.MODE_WINDOWED
			window.borderless = index == WINDOW_MODES.BORDERLESS_WINDOWED
			# leaving full-screen restores the old window size, so re-apply the chosen resolution
			_reapply_resolution()


## Apply the chosen resolution now, and again once the window manager has settled: after border or
## mode changes it can resize the window itself (e.g. keeping the outer size when the title bar is
## removed, which made Borderless Windowed 1280x757 instead of 1280x720).
func _reapply_resolution() -> void:
	if resolution == Vector2i.ZERO:
		return
	set_resolution(resolution)
	await get_tree().create_timer(0.25).timeout
	if not is_fullscreen_window_mode(get_current_window_mode_index()) and get_window().size != resolution:
		set_resolution(resolution)


func is_fullscreen_window_mode(index: int) -> bool:
	return index in [WINDOW_MODES.FULLSCREEN, WINDOW_MODES.BORDERLESS_FULLSCREEN]


## Check the current active window mode and get its index
func get_current_window_mode_index() -> int:
	var window: Window = get_window()
	match window.mode:
		Window.MODE_EXCLUSIVE_FULLSCREEN:
			return WINDOW_MODES.FULLSCREEN
		Window.MODE_FULLSCREEN:
			return WINDOW_MODES.BORDERLESS_FULLSCREEN
	# windowed, maximized, or minimized
	if window.borderless:
		return WINDOW_MODES.BORDERLESS_WINDOWED
	return WINDOW_MODES.WINDOWED


## Whether the game is running embedded in the editor's Game tab, where it can't
## change its own window mode/size (disable Game -> Embedding Options -> Embed Game On Next Play)
func is_window_embedded() -> bool:
	return Engine.is_embedded_in_editor()


## Windowed-mode sizes to offer (16:9, matching the 1280x720 viewport); filtered to the screen
const RESOLUTION_CANDIDATES: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3200, 1800),
	Vector2i(3840, 2160),
]
## The resolution list from before resolutions were saved as "WxH", for migrating saved indices
const LEGACY_RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(240, 180),
	Vector2i(1920, 1080),
]
## Chosen windowed-mode size (ZERO until set)
var resolution: Vector2i = Vector2i.ZERO


## Resolutions that fit on the current screen (always at least the smallest)
func get_supported_resolutions() -> Array[Vector2i]:
	var usable: Vector2i = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen()).size
	var out: Array[Vector2i] = []
	for r in RESOLUTION_CANDIDATES:
		if usable == Vector2i.ZERO or (r.x <= usable.x and r.y <= usable.y):
			out.append(r)
	if out.is_empty():
		out.append(RESOLUTION_CANDIDATES[0])
	return out


func resolution_to_string(r: Vector2i) -> String:
	return "%dx%d" % [r.x, r.y]


## Parse a saved resolution ("1600x900", or a legacy list index); ZERO if invalid
func parse_resolution(value: Variant) -> Vector2i:
	if value is int:
		var i: int = value
		return LEGACY_RESOLUTIONS[i] if i >= 0 and i < LEGACY_RESOLUTIONS.size() else Vector2i.ZERO
	var parts: PackedStringArray = str(value).split("x")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return Vector2i.ZERO
	return Vector2i(int(parts[0]), int(parts[1]))


## Set the windowed-mode size and resize/re-center the window (no visible effect while full-screen)
func set_resolution(r: Vector2i) -> void:
	resolution = r
	if is_fullscreen_window_mode(get_current_window_mode_index()):
		return
	get_window().size = r # updates the stretched viewport right away (DisplayServer.window_set_size doesn't)
	_center_window.call_deferred() # size (with decorations) is only known after the resize


func _center_window() -> void:
	var window: Window = get_window()
	var screen_rect: Rect2i = DisplayServer.screen_get_usable_rect(window.current_screen)
	var window_size: Vector2i = window.get_size_with_decorations()
	@warning_ignore("integer_division")
	window.position = screen_rect.position + (screen_rect.size - window_size) / 2
