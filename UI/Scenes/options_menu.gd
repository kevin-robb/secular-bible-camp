class_name OptionsMenu
extends MenuBase

## Reference to keybindings menu
@export var keybindings_menu: KeybindingsMenu

@onready var master_volume: VolumeLabelWithSlider = $CanvasLayer/PanelContainer/MarginContainer/VBoxContainer/MasterVolume
@onready var music_volume: VolumeLabelWithSlider = $CanvasLayer/PanelContainer/MarginContainer/VBoxContainer/MusicVolume
@onready var sfx_volume: VolumeLabelWithSlider = $CanvasLayer/PanelContainer/MarginContainer/VBoxContainer/SfxVolume
@onready var mute_check_box: CheckBox = $CanvasLayer/PanelContainer/MarginContainer/VBoxContainer/MuteCheckBox
@onready var window_mode_option_button: OptionButton = $CanvasLayer/PanelContainer/MarginContainer/VBoxContainer/HBoxContainer2/WindowModeOptionButton
@onready var resolution_option_button: OptionButton = $CanvasLayer/PanelContainer/MarginContainer/VBoxContainer/HBoxContainer/ResolutionOptionButton
@onready var dev_mode_check_button: CheckButton = $CanvasLayer/PanelContainer/MarginContainer/VBoxContainer/DevModeCheckButton
@onready var input_scheme_option_button: OptionButton = $CanvasLayer/PanelContainer/MarginContainer/VBoxContainer/HBoxContainer3/InputSchemeOptionButton
@onready var back_button: Button = $CanvasLayer/PanelContainer/MarginContainer/VBoxContainer/BackButton
@onready var controls_hud_check_box: CheckBox = $CanvasLayer/PanelContainer/MarginContainer/VBoxContainer/ControlsHudCheckBox
@onready var aim_indicator_check_box: CheckBox = $CanvasLayer/PanelContainer/MarginContainer/VBoxContainer/AimIndicatorCheckBox


## Read current options from config, assign them across the codebase, then disable self until activated
func _ready() -> void:
	back_button.pressed.connect(go_to_previous_menu)
	mute_check_box.button_pressed = ConfigFileHandler.load_setting("audio", "muted", false) # will trigger callback immediately

	if OS.is_debug_build():
		# in a debug build, load developer_mode from settings.
		dev_mode_check_button.button_pressed = ConfigFileHandler.load_setting("metadata", "developer_mode", false)
	else:
		# in a release build, force developer_mode to false and hide the option to enable it.
		GlobalSettings.DEVELOPER_MODE = false
		dev_mode_check_button.queue_free()

	# Setup developer console (plugin by jitspoe)
	Console.pause_enabled = true # pause the game while the console is open
	Console.enable_on_release_build = GlobalSettings.DEVELOPER_MODE
	# --- other developer console usage ---
	#Console.console_opened.connect(on_console_opened)
	#Console.console_closed.connect(on_console_closed)
	#Console.console_unknown_command.connect(on_unknown_command)
	#Console.print_line("Console enabled!")
	#Console.add_command("my_command", console_funcname, ["arg1", "arg2"], 2, "this is a description")
	#func console_funcname(params: String):
	#Console.print_line("Hello %s!" % params)
	#var paramlist = params.split(" ")
	# Or list all args explicitly
	#func console_funcname(param1: String, param2: String):
	#var x: float = param1.to_float()
	#var y: float = param2.to_float()
	# If node is not always loaded, need to remove commands on exit to avoid a crash if run afterwards
	#func _exit_tree() -> void:
	#Console.remove_command("spawn")

	# Init window mode options, and apply the saved mode
	for m in GlobalSettings.SUPPORTED_WINDOW_MODES:
		window_mode_option_button.add_item(m)
	var w_ind: int = GlobalSettings.get_current_window_mode_index()
	if ConfigFileHandler.setting_exists("video", "window_mode"):
		w_ind = clampi(int(ConfigFileHandler.load_setting("video", "window_mode")), 0, GlobalSettings.SUPPORTED_WINDOW_MODES.size() - 1)

	# Init resolution options (only sizes that fit this screen), and pick the saved one
	var resolutions: Array[Vector2i] = GlobalSettings.get_supported_resolutions()
	for r in resolutions:
		resolution_option_button.add_item(GlobalSettings.resolution_to_string(r))
	var res: Vector2i = Vector2i.ZERO
	if ConfigFileHandler.setting_exists("video", "resolution"):
		res = GlobalSettings.parse_resolution(ConfigFileHandler.load_setting("video", "resolution"))
	if res not in resolutions:
		# nothing saved, an old/invalid value, or too big for this screen: use the largest size that fits
		res = resolutions[resolutions.size() - 1]
	ConfigFileHandler.save_setting("video", "resolution", GlobalSettings.resolution_to_string(res))
	resolution_option_button.select(resolutions.find(res))

	if GlobalSettings.is_window_embedded():
		# the editor's embedded Game tab owns the window; changing it would do nothing
		for button: OptionButton in [window_mode_option_button, resolution_option_button]:
			button.disabled = true
			button.tooltip_text = "Unavailable while running embedded in the editor (disable Embed Game On Next Play)"
		window_mode_option_button.select(w_ind)
		GlobalSettings.resolution = res
	else:
		GlobalSettings.resolution = res
		GlobalSettings.set_window_mode(w_ind) # also applies the resolution when windowed
		_refresh_window_options()

	# Init controls HUD toggle
	GlobalSettings.show_controls_hud = ConfigFileHandler.load_setting("interface", "show_controls_hud", true)
	controls_hud_check_box.set_pressed_no_signal(GlobalSettings.show_controls_hud)
	controls_hud_check_box.toggled.connect(_on_controls_hud_check_box_toggled)

	# Init aim direction arrow toggle
	GlobalSettings.always_show_aim_indicator = ConfigFileHandler.load_setting("interface", "always_show_aim_indicator", false)
	aim_indicator_check_box.set_pressed_no_signal(GlobalSettings.always_show_aim_indicator)
	aim_indicator_check_box.toggled.connect(_on_aim_indicator_check_box_toggled)

	# Init input device options (auto-detect, or lock prompts/cursor to one device)
	for mode in InputManager.DEVICE_MODES:
		input_scheme_option_button.add_item(InputManager.DEVICE_MODE_NAMES[mode], mode) # item id = saved mode value
	input_scheme_option_button.select(input_scheme_option_button.get_item_index(InputManager.device_mode))

	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED


## Callback when Mute checkbox is clicked
func _on_mute_check_box_toggled(toggled_on: bool) -> void:
	AudioServer.set_bus_mute(0, toggled_on)
	master_volume.toggle_mute(toggled_on)
	music_volume.toggle_mute(toggled_on)
	sfx_volume.toggle_mute(toggled_on)
	ConfigFileHandler.save_setting("audio", "muted", toggled_on)


## Refresh selections when shown, since the window mode can also change via the fullscreen key
## and the controls HUD via the dev console
func toggle_visible(on: bool) -> void:
	if on:
		if not GlobalSettings.is_window_embedded():
			_refresh_window_options()
		controls_hud_check_box.set_pressed_no_signal(GlobalSettings.show_controls_hud)
	super(on)


## Callback when the "Show controls on screen" checkbox is clicked (saved by GlobalSettings)
func _on_controls_hud_check_box_toggled(toggled_on: bool) -> void:
	GlobalSettings.show_controls_hud = toggled_on


## Callback when the "Always show aim direction" checkbox is clicked (saved by GlobalSettings)
func _on_aim_indicator_check_box_toggled(toggled_on: bool) -> void:
	GlobalSettings.always_show_aim_indicator = toggled_on


## Show the actual window mode, and only allow picking a resolution in windowed modes
func _refresh_window_options() -> void:
	var w_ind: int = GlobalSettings.get_current_window_mode_index()
	window_mode_option_button.select(w_ind)
	var fullscreen: bool = GlobalSettings.is_fullscreen_window_mode(w_ind)
	resolution_option_button.disabled = fullscreen
	resolution_option_button.tooltip_text = "Full-screen uses the screen's resolution; switch to a windowed mode to change it" if fullscreen else ""


## Callback when a Resolution is chosen
## NOTE: in release exports, selecting any OptionButton item logs harmless "Attempt to disconnect a
## nonexistent connection ... 'focus_entered' / 'tree_exited'" errors on root. That's a Godot engine
## bug with release templates (godotengine/godot#89657, fixed for 4.8), not caused by this code.
func _on_resolution_option_button_item_selected(index: int) -> void:
	var r: Vector2i = GlobalSettings.parse_resolution(resolution_option_button.get_item_text(index))
	GlobalSettings.set_resolution(r)
	ConfigFileHandler.save_setting("video", "resolution", GlobalSettings.resolution_to_string(r))


## Callback when a Window Mode is chosen
func _on_window_mode_option_button_item_selected(index: int) -> void:
	GlobalSettings.set_window_mode(index)
	ConfigFileHandler.save_setting("video", "window_mode", index)
	_refresh_window_options()


## Callback when an Input Device mode is chosen
func _on_input_scheme_option_button_item_selected(index: int) -> void:
	InputManager.set_device_mode(input_scheme_option_button.get_item_id(index) as InputManager.DeviceMode)


## When Keybindings is pressed, go to keybindings scene
func _on_keybindings_button_pressed() -> void:
	keybindings_menu._create_action_list() # recreate the keybindings action list to show/hide the dev keys
	keybindings_menu.previous_menu = self
	active_scene_manager.switch_active_scene.emit(self, keybindings_menu)


## When Developer Mode checkbox is clicked
func _on_dev_mode_check_button_toggled(toggled_on: bool) -> void:
	GlobalSettings.DEVELOPER_MODE = toggled_on
	if not toggled_on:
		get_tree().call_group(WorldGridVisualizer.GROUP, "set_enabled", false) # hide dev-only overlay
	ConfigFileHandler.save_setting("metadata", "developer_mode", toggled_on)
