extends Node
## Autoload that owns player-facing input bindings and tracks which input device is in use.
##
## - Each action has separate bindings for keyboard+mouse and for controller. Defaults come from
##   Project Settings -> Input Map (split by event type); user rebinds are stored as overrides in
##   settings.ini, so new actions/defaults added to the project are picked up automatically.
## - The active device switches automatically when the player uses the other one (unless locked
##   via device_mode), emitting device_changed so prompts/HUD can update.
## - Provides display text for bindings of the active device (menus, HUD, interaction prompts).

signal device_changed(device: Device)
signal bindings_changed

enum Device { KEYBOARD_AND_MOUSE = 0, GAMEPAD = 1 }
enum DeviceMode { AUTO = 0, KEYBOARD_AND_MOUSE = 1, GAMEPAD = 2 }
enum GamepadStyle { XBOX = 0, PLAYSTATION = 1, NINTENDO = 2 }

const DEVICES: Array[Device] = [Device.KEYBOARD_AND_MOUSE, Device.GAMEPAD]
const DEVICE_NAMES: Array[String] = ["Keyboard & Mouse", "Controller"]
const DEVICE_MODE_NAMES: Array[String] = ["Auto-Detect", "Keyboard & Mouse", "Controller"]
const CONFIG_SECTIONS: Array[String] = ["keybinding_kbm", "keybinding_gamepad"]
## Pre-overhaul config section (single keyboard/mouse binding per action); migrated on load
const LEGACY_CONFIG_SECTION: String = "keybinding"

## Stick/trigger deflection required to count as controller use (avoids drift switching device)
const JOY_AXIS_THRESHOLD: float = 0.5
## Mouse movement (px) in one event required to count as mouse use (avoids desk bumps switching device)
const MOUSE_MOTION_THRESHOLD: float = 3.0

## Friendlier names for actions whose InputMap names don't read well
const ACTION_DISPLAY_NAMES: Dictionary[String, String] = {
	"primary_fire_to_mouse_cursor": "Fire (Aim at Cursor)",
	"primary_fire_non_mouse": "Fire (Aim with Keys)",
	"secondary_fire": "Secondary Fire",
	"weapon_aim_left": "Aim Left",
	"weapon_aim_right": "Aim Right",
	"weapon_aim_up": "Aim Up",
	"weapon_aim_down": "Aim Down",
}
## Per-controller overrides of ACTION_DISPLAY_NAMES
const GAMEPAD_ACTION_DISPLAY_NAMES: Dictionary[String, String] = {
	"primary_fire_non_mouse": "Fire",
}

var active_device: Device = Device.KEYBOARD_AND_MOUSE
var device_mode: DeviceMode = DeviceMode.AUTO

## Project-default events: { action: { Device: Array[InputEvent] } }
var _defaults: Dictionary[StringName, Dictionary] = { }
## User overrides, same shape, only containing (action, device) pairs that were rebound
var _overrides: Dictionary[StringName, Dictionary] = { }
## Most recently used controller, for choosing button names (Xbox/PlayStation/Nintendo)
var _last_joy_device: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # keep tracking devices while paused (menus)
	_capture_defaults()
	_load_overrides()
	_apply_all()

	if ConfigFileHandler.setting_exists("input", "device_mode"):
		device_mode = int(ConfigFileHandler.load_setting("input", "device_mode")) as DeviceMode
	if device_mode != DeviceMode.AUTO:
		active_device = _device_for_mode(device_mode)
	GlobalSettings.INPUT_SCHEME = active_device as GlobalSettings.INPUT_SCHEMES
	_apply_mouse_mode()

	# window_input fires before the event propagates through the tree, so nodes that
	# consume input (e.g. menus) can't stop device detection; _input is a fallback.
	get_tree().root.window_input.connect(_detect_device)


func _input(event: InputEvent) -> void:
	_detect_device(event)


#### Device detection ####

## Which device an event came from, or -1 for events that don't belong to either.
func get_event_device(event: InputEvent) -> int:
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion:
		return Device.KEYBOARD_AND_MOUSE
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		return Device.GAMEPAD
	return -1


## Whether the event is a deliberate press/deflection (not a release, echo, drift, or tiny mouse nudge).
func is_deliberate_input(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo
	if event is InputEventMouseButton:
		return event.pressed
	if event is InputEventMouseMotion:
		# screen_relative is unaffected by viewport stretch scaling
		return (event as InputEventMouseMotion).screen_relative.length() >= MOUSE_MOTION_THRESHOLD
	if event is InputEventJoypadButton:
		return event.pressed
	if event is InputEventJoypadMotion:
		return absf((event as InputEventJoypadMotion).axis_value) >= JOY_AXIS_THRESHOLD
	return false


func _detect_device(event: InputEvent) -> void:
	var device: int = get_event_device(event)
	if device == -1 or not is_deliberate_input(event):
		return
	if device == Device.GAMEPAD:
		_last_joy_device = event.device
	if device_mode == DeviceMode.AUTO:
		set_active_device(device as Device)


func set_active_device(device: Device) -> void:
	if device == active_device:
		return
	active_device = device
	GlobalSettings.INPUT_SCHEME = device as GlobalSettings.INPUT_SCHEMES
	_apply_mouse_mode()
	device_changed.emit(device)


## Set whether the device is auto-detected or locked to one device. Saved to config.
func set_device_mode(mode: DeviceMode) -> void:
	device_mode = mode
	ConfigFileHandler.save_setting("input", "device_mode", int(mode))
	if mode != DeviceMode.AUTO:
		set_active_device(_device_for_mode(mode))


func _device_for_mode(mode: DeviceMode) -> Device:
	return Device.GAMEPAD if mode == DeviceMode.GAMEPAD else Device.KEYBOARD_AND_MOUSE


## Hide the mouse cursor while playing with a controller.
func _apply_mouse_mode() -> void:
	if active_device == Device.GAMEPAD:
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN if GlobalSettings.WIN_CAPTURE_FOCUS else Input.MOUSE_MODE_HIDDEN
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED if GlobalSettings.WIN_CAPTURE_FOCUS else Input.MOUSE_MODE_VISIBLE


#### Bindings ####

## Actions that can be shown/rebound for a device, in InputMap order.
## Hides dev_ actions outside DEVELOPER_MODE, and actions with nothing bound for this device by default.
func get_rebindable_actions(device: Device) -> Array[StringName]:
	var out: Array[StringName] = []
	for action: StringName in _defaults.keys():
		if action.begins_with("dev_") and not GlobalSettings.DEVELOPER_MODE:
			continue
		var has_default: bool = not (_defaults[action][device] as Array).is_empty()
		var has_override: bool = _overrides.has(action) and _overrides[action].has(device)
		if has_default or has_override:
			out.append(action)
	return out


## Events currently bound to an action for one device.
func get_events(action: StringName, device: Device) -> Array[InputEvent]:
	var out: Array[InputEvent] = []
	if _overrides.has(action) and _overrides[action].has(device):
		out.assign(_overrides[action][device])
	elif _defaults.has(action):
		out.assign(_defaults[action][device])
	return out


## Replace an action's bindings for one device with a single event, apply it, and save it.
func rebind(action: StringName, device: Device, event: InputEvent) -> void:
	assert(_defaults.has(action), "Unknown rebindable action: " + action)
	assert(get_event_device(event) == device, "Event does not belong to device %s" % DEVICE_NAMES[device])
	var events: Array[InputEvent] = [_sanitize_event(event)]
	if not _overrides.has(action):
		_overrides[action] = { }
	_overrides[action][device] = events
	ConfigFileHandler.save_setting(CONFIG_SECTIONS[device], action, _events_to_strings(events))
	_apply_action(action)
	bindings_changed.emit()


## Drop all user overrides for both devices, reverting to Project Settings defaults.
func reset_to_defaults() -> void:
	_overrides.clear()
	for section in CONFIG_SECTIONS:
		ConfigFileHandler.erase_section(section)
	_apply_all()
	bindings_changed.emit()


func _capture_defaults() -> void:
	for action: StringName in InputMap.get_actions():
		if action.begins_with("ui_"):
			continue # leave built-in UI navigation actions untouched
		var per_device: Dictionary = { }
		for device in DEVICES:
			per_device[device] = [] as Array[InputEvent]
		for event: InputEvent in InputMap.action_get_events(action):
			var device: int = get_event_device(event)
			if device != -1:
				(per_device[device] as Array[InputEvent]).append(event.duplicate())
		_defaults[action] = per_device


func _load_overrides() -> void:
	var config: ConfigFile = ConfigFileHandler.config
	for device in DEVICES:
		var section: String = CONFIG_SECTIONS[device]
		if not config.has_section(section):
			continue
		for action: String in config.get_section_keys(section):
			if not _defaults.has(StringName(action)):
				continue # stale action no longer in the project
			var events: Array[InputEvent] = []
			for s: String in config.get_value(section, action, PackedStringArray()):
				var event: InputEvent = string_to_event(s)
				if event:
					events.append(event)
			if not _overrides.has(StringName(action)):
				_overrides[StringName(action)] = { }
			_overrides[StringName(action)][device] = events
	_migrate_legacy_config()


## Old configs stored one keyboard/mouse binding per action (and wrote every default on first launch).
## Keep only the ones that differ from current defaults, then drop the old section.
func _migrate_legacy_config() -> void:
	var config: ConfigFile = ConfigFileHandler.config
	if not config.has_section(LEGACY_CONFIG_SECTION):
		return
	var device := Device.KEYBOARD_AND_MOUSE
	for action: String in config.get_section_keys(LEGACY_CONFIG_SECTION):
		var value: String = str(config.get_value(LEGACY_CONFIG_SECTION, action, "unset"))
		if not _defaults.has(StringName(action)) or value == "unset":
			continue
		var event: InputEvent
		if value.begins_with("mouse_"):
			event = string_to_event("mouse:" + value.trim_prefix("mouse_"))
		else:
			event = string_to_event("key:" + value)
		if not event:
			continue
		var matches_default: bool = false
		for default_event: InputEvent in _defaults[StringName(action)][device]:
			if _events_equal(event, default_event):
				matches_default = true
		if not matches_default and not (_overrides.has(StringName(action)) and _overrides[StringName(action)].has(device)):
			var events: Array[InputEvent] = [event]
			if not _overrides.has(StringName(action)):
				_overrides[StringName(action)] = { }
			_overrides[StringName(action)][device] = events
			config.set_value(CONFIG_SECTIONS[device], action, _events_to_strings(events))
	config.erase_section(LEGACY_CONFIG_SECTION)
	config.save(ConfigFileHandler.SETTINGS_FILE_PATH)
	Console.print_line("Migrated keybindings to separate keyboard/controller config sections")


func _apply_all() -> void:
	for action: StringName in _defaults.keys():
		_apply_action(action)


func _apply_action(action: StringName) -> void:
	InputMap.action_erase_events(action)
	for device in DEVICES:
		for event in get_events(action, device):
			InputMap.action_add_event(action, event)


## Normalize an event captured from the player into a clean binding.
func _sanitize_event(event: InputEvent) -> InputEvent:
	if event is InputEventKey:
		var key := InputEventKey.new()
		var src := event as InputEventKey
		key.physical_keycode = src.physical_keycode
		if key.physical_keycode == KEY_NONE:
			key.keycode = src.keycode
		return key
	if event is InputEventMouseButton:
		var mb := InputEventMouseButton.new()
		mb.button_index = (event as InputEventMouseButton).button_index
		return mb
	if event is InputEventJoypadButton:
		var jb := InputEventJoypadButton.new()
		jb.device = -1 # any controller
		jb.button_index = (event as InputEventJoypadButton).button_index
		return jb
	if event is InputEventJoypadMotion:
		var jm := InputEventJoypadMotion.new()
		jm.device = -1 # any controller
		jm.axis = (event as InputEventJoypadMotion).axis
		jm.axis_value = signf((event as InputEventJoypadMotion).axis_value)
		return jm
	return event


func _events_equal(a: InputEvent, b: InputEvent) -> bool:
	return event_to_string(a) == event_to_string(b)


#### Serialization ####

## Config-file representation of a binding, e.g. "key:W", "mouse:1", "joy_button:0", "joy_axis:5:+"
func event_to_string(event: InputEvent) -> String:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.physical_keycode != KEY_NONE:
			return "key:" + OS.get_keycode_string(key.physical_keycode)
		return "keycode:" + OS.get_keycode_string(key.keycode)
	if event is InputEventMouseButton:
		return "mouse:%d" % (event as InputEventMouseButton).button_index
	if event is InputEventJoypadButton:
		return "joy_button:%d" % (event as InputEventJoypadButton).button_index
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		return "joy_axis:%d:%s" % [motion.axis, "+" if motion.axis_value >= 0.0 else "-"]
	return ""


## Inverse of event_to_string; returns null for unrecognized strings.
func string_to_event(s: String) -> InputEvent:
	var parts: PackedStringArray = s.split(":", true, 1)
	if parts.size() != 2:
		return null
	var kind: String = parts[0]
	var value: String = parts[1]
	match kind:
		"key", "keycode":
			var keycode: Key = OS.find_keycode_from_string(value)
			if keycode == KEY_NONE:
				return null
			var key := InputEventKey.new()
			if kind == "key":
				key.physical_keycode = keycode
			else:
				key.keycode = keycode
			return key
		"mouse":
			var mb := InputEventMouseButton.new()
			mb.button_index = int(value) as MouseButton
			return mb
		"joy_button":
			var jb := InputEventJoypadButton.new()
			jb.device = -1
			jb.button_index = int(value) as JoyButton
			return jb
		"joy_axis":
			var axis_parts: PackedStringArray = value.split(":")
			if axis_parts.size() != 2:
				return null
			var jm := InputEventJoypadMotion.new()
			jm.device = -1
			jm.axis = int(axis_parts[0]) as JoyAxis
			jm.axis_value = -1.0 if axis_parts[1] == "-" else 1.0
			return jm
	return null


func _events_to_strings(events: Array[InputEvent]) -> PackedStringArray:
	var out := PackedStringArray()
	for event in events:
		out.append(event_to_string(event))
	return out


#### Display text ####

func get_action_display_name(action: StringName, device: Device = active_device) -> String:
	if device == Device.GAMEPAD and GAMEPAD_ACTION_DISPLAY_NAMES.has(action):
		return GAMEPAD_ACTION_DISPLAY_NAMES[action]
	if ACTION_DISPLAY_NAMES.has(action):
		return ACTION_DISPLAY_NAMES[action]
	return GlobalSettings.sanitize_action_name(action)


## Display text for everything bound to an action on a device, e.g. "RMB / '" or "LT / RT".
func get_action_text(action: StringName, device: Device = active_device) -> String:
	var parts := PackedStringArray()
	for event in get_events(action, device):
		parts.append(get_event_text(event))
	return "Unbound" if parts.is_empty() else " / ".join(parts)


## Display text for a set of 4 directional actions (order: up, left, down, right),
## collapsed where possible, e.g. "WASD" or "Left Stick".
func get_directional_text(actions: Array[StringName], device: Device = active_device) -> String:
	if device == Device.GAMEPAD:
		for stick: String in ["Left Stick", "Right Stick"]:
			var axes: Array = [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y] if stick == "Left Stick" else [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]
			var all_on_stick: bool = true
			for action in actions:
				var found: bool = false
				for event in get_events(action, device):
					if event is InputEventJoypadMotion and (event as InputEventJoypadMotion).axis in axes:
						found = true
				all_on_stick = all_on_stick and found
			if all_on_stick:
				return stick
	var parts := PackedStringArray()
	var all_single_char: bool = true
	for action in actions:
		var events: Array[InputEvent] = get_events(action, device)
		var text: String = get_event_text(events[0]) if not events.is_empty() else "-"
		all_single_char = all_single_char and text.length() == 1
		parts.append(text)
	return "".join(parts) if all_single_char else "/".join(parts)


## Replace every {action_name} in the message with the active device's binding for that action.
func fill_keybind_action_text(message: String) -> String:
	var regex: RegEx = RegEx.create_from_string("\\{([A-Za-z0-9_]+)\\}")
	var out: String = message
	for result: RegExMatch in regex.search_all(message):
		var action: String = result.get_string(1)
		if InputMap.has_action(action):
			out = out.replace(result.get_string(), get_action_text(action))
	return out


func get_event_text(event: InputEvent) -> String:
	if event is InputEventKey:
		var key := event as InputEventKey
		var keycode: Key = key.keycode
		if key.physical_keycode != KEY_NONE:
			keycode = key.physical_keycode
			# show the label for the player's keyboard layout (e.g. AZERTY); unsupported on headless
			if DisplayServer.get_name() != "headless":
				keycode = DisplayServer.keyboard_get_keycode_from_physical(key.physical_keycode)
		# printable keys (letters, digits, punctuation) display as their symbol, e.g. ";" not "Semicolon"
		if keycode > KEY_SPACE and keycode < 127:
			return char(keycode)
		return OS.get_keycode_string(keycode)
	if event is InputEventMouseButton:
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT: return "LMB"
			MOUSE_BUTTON_RIGHT: return "RMB"
			MOUSE_BUTTON_MIDDLE: return "MMB"
			MOUSE_BUTTON_WHEEL_UP: return "Wheel Up"
			MOUSE_BUTTON_WHEEL_DOWN: return "Wheel Down"
			MOUSE_BUTTON_WHEEL_LEFT: return "Wheel Left"
			MOUSE_BUTTON_WHEEL_RIGHT: return "Wheel Right"
			MOUSE_BUTTON_XBUTTON1: return "Mouse 4"
			MOUSE_BUTTON_XBUTTON2: return "Mouse 5"
		return "Mouse %d" % (event as InputEventMouseButton).button_index
	if event is InputEventJoypadButton:
		return _joy_button_text((event as InputEventJoypadButton).button_index)
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		var positive: bool = motion.axis_value >= 0.0
		var style: GamepadStyle = _gamepad_style()
		match motion.axis:
			JOY_AXIS_LEFT_X: return "Left Stick " + ("Right" if positive else "Left")
			JOY_AXIS_LEFT_Y: return "Left Stick " + ("Down" if positive else "Up")
			JOY_AXIS_RIGHT_X: return "Right Stick " + ("Right" if positive else "Left")
			JOY_AXIS_RIGHT_Y: return "Right Stick " + ("Down" if positive else "Up")
			JOY_AXIS_TRIGGER_LEFT: return ["LT", "L2", "ZL"][style]
			JOY_AXIS_TRIGGER_RIGHT: return ["RT", "R2", "ZR"][style]
		return "Axis %d%s" % [motion.axis, "+" if positive else "-"]
	return event.as_text()


func _joy_button_text(button: JoyButton) -> String:
	var style: GamepadStyle = _gamepad_style()
	match button:
		JOY_BUTTON_A: return ["A", "Cross", "B"][style]
		JOY_BUTTON_B: return ["B", "Circle", "A"][style]
		JOY_BUTTON_X: return ["X", "Square", "Y"][style]
		JOY_BUTTON_Y: return ["Y", "Triangle", "X"][style]
		JOY_BUTTON_BACK: return ["Back", "Share", "-"][style]
		JOY_BUTTON_GUIDE: return ["Guide", "PS", "Home"][style]
		JOY_BUTTON_START: return ["Start", "Options", "+"][style]
		JOY_BUTTON_LEFT_STICK: return ["LS", "L3", "LS"][style]
		JOY_BUTTON_RIGHT_STICK: return ["RS", "R3", "RS"][style]
		JOY_BUTTON_LEFT_SHOULDER: return ["LB", "L1", "L"][style]
		JOY_BUTTON_RIGHT_SHOULDER: return ["RB", "R1", "R"][style]
		JOY_BUTTON_DPAD_UP: return "D-Pad Up"
		JOY_BUTTON_DPAD_DOWN: return "D-Pad Down"
		JOY_BUTTON_DPAD_LEFT: return "D-Pad Left"
		JOY_BUTTON_DPAD_RIGHT: return "D-Pad Right"
		JOY_BUTTON_MISC1: return ["Share", "Mic", "Capture"][style]
		JOY_BUTTON_TOUCHPAD: return "Touchpad"
	return "Button %d" % button


## Guess the button naming scheme from the most recently used controller's name.
func _gamepad_style() -> GamepadStyle:
	var joy_name: String = Input.get_joy_name(_last_joy_device).to_lower()
	for hint: String in ["playstation", "dualshock", "dualsense", "ps3", "ps4", "ps5", "sony"]:
		if joy_name.contains(hint):
			return GamepadStyle.PLAYSTATION
	for hint: String in ["nintendo", "switch", "joy-con", "joycon"]:
		if joy_name.contains(hint):
			return GamepadStyle.NINTENDO
	return GamepadStyle.XBOX
