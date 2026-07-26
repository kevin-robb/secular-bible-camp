extends MenuBase

class_name OptionsMenu

## Reference to keybindings menu
@export var keybindings_menu: KeybindingsMenu

@onready var master_volume: VolumeLabelWithSlider = $CanvasLayer/MarginContainer/VBoxContainer/MasterVolume
@onready var music_volume: VolumeLabelWithSlider = $CanvasLayer/MarginContainer/VBoxContainer/MusicVolume
@onready var sfx_volume: VolumeLabelWithSlider = $CanvasLayer/MarginContainer/VBoxContainer/SfxVolume
@onready var mute_check_box: CheckBox = $CanvasLayer/MarginContainer/VBoxContainer/MuteCheckBox
@onready var window_mode_option_button: OptionButton = $CanvasLayer/MarginContainer/VBoxContainer/HBoxContainer2/WindowModeOptionButton
@onready var resolution_option_button: OptionButton = $CanvasLayer/MarginContainer/VBoxContainer/HBoxContainer/ResolutionOptionButton
@onready var dev_mode_check_button: CheckButton = $CanvasLayer/MarginContainer/VBoxContainer/DevModeCheckButton
@onready var input_scheme_option_button: OptionButton = $CanvasLayer/MarginContainer/VBoxContainer/HBoxContainer3/InputSchemeOptionButton
@onready var back_button: Button = $CanvasLayer/MarginContainer/VBoxContainer/BackButton


## Read current options from config, assign them across the codebase, then disable self until activated
func _ready() -> void:
	back_button.pressed.connect(go_to_previous_menu)
	mute_check_box.button_pressed = ConfigFileHandler.load_setting("audio", "muted") # will trigger callback immediately

	if OS.is_debug_build():
		# in a debug build, load developer_mode from settings.
		dev_mode_check_button.button_pressed = ConfigFileHandler.load_setting("metadata", "developer_mode")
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

	# Init window mode options
	for m in GlobalSettings.SUPPORTED_WINDOW_MODES:
		window_mode_option_button.add_item(m)
	# Init selection to current window mode
	var w_ind: int
	if ConfigFileHandler.setting_exists("video", "window_mode"):
		w_ind = ConfigFileHandler.load_setting("video", "window_mode")
		GlobalSettings.set_window_mode(w_ind)
	else:
		w_ind = GlobalSettings.get_current_window_mode_index()
	window_mode_option_button.select(w_ind)

	# Init resolution options
	for r in GlobalSettings.SUPPORTED_RESOLUTIONS:
		resolution_option_button.add_item(str(r.x) + "x" + str(r.y))
	# Init selection to current resolution
	var r_ind: int
	if ConfigFileHandler.setting_exists("video", "resolution"):
		r_ind = ConfigFileHandler.load_setting("video", "resolution")
		GlobalSettings.set_resolution(r_ind)
	else:
		r_ind = 0
		# TODO load current res if I care about having default be the one in the godot settings instead of just the first in list
		#r_ind = GlobalSettings.get_current_resolution_index()
	resolution_option_button.select(r_ind)

	# Init input scheme options
	for s in GlobalSettings.INPUT_SCHEMES:
		input_scheme_option_button.add_item(GlobalSettings.sanitize_action_name(GlobalSettings.INPUT_SCHEMES.keys()[s]))
	# Init input scheme selection
	var input_scheme_ind: int = 0
	if ConfigFileHandler.setting_exists("input", "input_scheme"):
		input_scheme_ind = ConfigFileHandler.load_setting("input", "input_scheme")
	GlobalSettings.INPUT_SCHEME = input_scheme_ind as GlobalSettings.INPUT_SCHEMES
	input_scheme_option_button.select(input_scheme_ind)

	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED


## Callback when Mute checkbox is clicked
func _on_mute_check_box_toggled(toggled_on: bool) -> void:
	AudioServer.set_bus_mute(0, toggled_on)
	master_volume.toggle_mute(toggled_on)
	music_volume.toggle_mute(toggled_on)
	sfx_volume.toggle_mute(toggled_on)
	ConfigFileHandler.save_setting("audio", "muted", toggled_on)


## Callback when a Resolution is chosen
func _on_resolution_option_button_item_selected(index: int) -> void:
	GlobalSettings.set_resolution(index)
	ConfigFileHandler.save_setting("video", "resolution", index)


## Callback when a Window Mode is chosen
func _on_window_mode_option_button_item_selected(index: int) -> void:
	GlobalSettings.set_window_mode(index)
	ConfigFileHandler.save_setting("video", "window_mode", index)


## Callback when an Input Scheme is chosen
func _on_input_scheme_option_button_item_selected(index: int) -> void:
	GlobalSettings.INPUT_SCHEME = index as GlobalSettings.INPUT_SCHEMES
	ConfigFileHandler.save_setting("input", "input_scheme", index)


## When Keybindings is pressed, go to keybindings scene
func _on_keybindings_button_pressed() -> void:
	keybindings_menu._create_action_list() # recreate the keybindings action list to show/hide the dev keys
	keybindings_menu.previous_menu = self
	active_scene_manager.switch_active_scene.emit(self, keybindings_menu)


## When Developer Mode checkbox is clicked
func _on_dev_mode_check_button_toggled(toggled_on: bool) -> void:
	GlobalSettings.DEVELOPER_MODE = toggled_on
	ConfigFileHandler.save_setting("metadata", "developer_mode", toggled_on)
