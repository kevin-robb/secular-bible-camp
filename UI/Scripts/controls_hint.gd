class_name ControlsHint
extends PanelContainer
## HUD panel listing the main controls for the active input device.
## Updates live when the player switches between keyboard+mouse and controller, or rebinds.
## Shown according to GlobalSettings.show_controls_hud (options menu checkbox, saved to settings.ini),
## which the "controlshud [on|off]" dev console command also sets.

const MAIN_THEME: Theme = preload("res://UI/Theme/main_theme.tres")
const FONT_SIZE: int = 12
const SCREEN_MARGIN: float = 16.0
const CONSOLE_USAGE: String = "controlshud [on|off]"

## Whether the panel is turned on (mirrors GlobalSettings.show_controls_hud);
## it's also hidden while the whole HUD is hidden (paused) or the crafting menu is in its place
var enabled: bool = true
var _hud_hidden: bool = false
var _crafting_menu_open: bool = false

var _title: Label
var _grid: GridContainer


func _init() -> void:
	name = "ControlsHint"
	theme = MAIN_THEME
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.45)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(6)
	add_theme_stylebox_override("panel", style)

	var v_box := VBoxContainer.new()
	add_child(v_box)
	_title = _make_label("")
	_title.modulate = Color(1, 1, 1, 0.7)
	v_box.add_child(_title)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 0)
	v_box.add_child(_grid)

	# anchor to the top-right corner of the screen, growing leftward/downward with content
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 0.0
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -SCREEN_MARGIN
	offset_left = -SCREEN_MARGIN
	offset_top = SCREEN_MARGIN


func _ready() -> void:
	InputManager.device_changed.connect(_refresh.unbind(1))
	InputManager.bindings_changed.connect(_refresh)
	_refresh()
	GlobalSettings.show_controls_hud_changed.connect(_apply_enabled)
	_apply_enabled(GlobalSettings.show_controls_hud)
	Console.add_command("controlshud", console_controlshud, ["state"], 0, "Toggle the on-screen controls hint panel")


func _exit_tree() -> void:
	Console.remove_command("controlshud")


## Turn the panel on/off and save the choice (same as the options menu checkbox)
func set_enabled(on: bool) -> void:
	GlobalSettings.show_controls_hud = on # applied via show_controls_hud_changed
	Console.print_line("Controls HUD: " + str(on))


func _apply_enabled(on: bool) -> void:
	enabled = on
	_update_visible()


## Called by PlayerHUD when the whole HUD is hidden/shown (e.g. pause), without changing `enabled`
func set_hud_hidden(hide_it: bool) -> void:
	_hud_hidden = hide_it
	_update_visible()


## Called by PlayerHUD when the crafting menu, which covers the same part of the screen, opens/closes
func set_crafting_menu_open(open: bool) -> void:
	_crafting_menu_open = open
	_update_visible()


func _update_visible() -> void:
	visible = enabled and not _hud_hidden and not _crafting_menu_open


## Console command: "controlshud" toggles, "controlshud on|off" sets it
func console_controlshud(state_param: String) -> void:
	if state_param in ["h", "help"]:
		Console.print_line("Usage: " + CONSOLE_USAGE)
		return
	var state: int = GlobalSettings.parse_console_toggle(state_param, enabled, CONSOLE_USAGE)
	if state != -1:
		set_enabled(state == 1)


func _refresh() -> void:
	var device: InputManager.Device = InputManager.active_device
	var uses_mouse: bool = device == InputManager.Device.KEYBOARD_AND_MOUSE
	_title.text = InputManager.DEVICE_NAMES[device]

	var rows: Array[Array] = [
		["Move", InputManager.get_directional_text([&"move_up", &"move_left", &"move_down", &"move_right"], device)],
		["Aim", "Mouse" if uses_mouse else InputManager.get_directional_text([&"weapon_aim_up", &"weapon_aim_left", &"weapon_aim_down", &"weapon_aim_right"], device)],
		["Fire", InputManager.get_action_text(&"primary_fire_to_mouse_cursor" if uses_mouse else &"primary_fire_non_mouse", device)],
		["Alt Fire", InputManager.get_action_text(&"secondary_fire", device)],
		["Dash", InputManager.get_action_text(&"dash", device)],
		["Interact", InputManager.get_action_text(&"interact", device)],
		["Weapon", InputManager.get_action_text(&"previous_weapon", device) + " / " + InputManager.get_action_text(&"next_weapon", device)],
		["Pause", InputManager.get_action_text(&"pause", device)],
	]
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	for row in rows:
		var action_label: Label = _make_label(row[0])
		action_label.modulate = Color(1, 1, 1, 0.7)
		_grid.add_child(action_label)
		_grid.add_child(_make_label(row[1]))
	offset_left = offset_right # collapse to min size (grows leftward) so it shrinks/expands to fit the new text


func _make_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
