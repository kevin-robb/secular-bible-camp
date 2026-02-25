extends MenuBase
class_name OptionsMenu

## Reference to keybindings menu
@export var keybindings_menu: KeybindingsMenu

## Supported resolutions
var SUPPORTED_RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(240, 180),
]
@onready var resolution_option_button: OptionButton = $CanvasLayer/MarginContainer/VBoxContainer/ResolutionOptionButton
@onready var master_volume: VolumeLabelWithSlider = $CanvasLayer/MarginContainer/VBoxContainer/MasterVolume
@onready var music_volume: VolumeLabelWithSlider = $CanvasLayer/MarginContainer/VBoxContainer/MusicVolume
@onready var sfx_volume: VolumeLabelWithSlider = $CanvasLayer/MarginContainer/VBoxContainer/SfxVolume
@onready var mute_check_box: CheckBox = $CanvasLayer/MarginContainer/VBoxContainer/MuteCheckBox
@onready var back_button: Button = $CanvasLayer/MarginContainer/VBoxContainer/BackButton

## Read current options from config, assign them across the codebase, then disable self until activated
func _ready() -> void:
	back_button.pressed.connect(go_to_previous_menu)
	mute_check_box.button_pressed = ConfigFileHandler.load_setting("audio", "muted")  # will trigger callback immediately
	
	# Init resolution options
	for r in SUPPORTED_RESOLUTIONS:
		resolution_option_button.add_item(str(r.x) + "x" + str(r.y))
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
	# change display/window/size/viewport_width and height, default 1280x720
	# also changed style from canvas_items to viewport
	assert(index >= 0 and index < SUPPORTED_RESOLUTIONS.size())
	var r: Vector2i = SUPPORTED_RESOLUTIONS[index]
	DisplayServer.window_set_size(r)

## When Keybindings is pressed, go to keybindings scene
func _on_keybindings_button_pressed() -> void:
	keybindings_menu.previous_menu = self
	active_scene_manager.switch_active_scene.emit(self, keybindings_menu)
