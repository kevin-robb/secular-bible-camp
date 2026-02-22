extends Control
class_name OptionsMenu

## Reference to keybindings menu
@export var keybindings_menu: KeybindingsMenu
## Reference to previous scene to go Back to
@export var previous_menu: Control

@onready var active_scene_manager: MenuScenesManager = $"../.."

## Supported resolutions
var resolutions: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(240, 180),
]
@onready var resolution_option_button: OptionButton = $MarginContainer/VBoxContainer/ResolutionOptionButton
@onready var volume_label: Label = $MarginContainer/VBoxContainer/VolumeLabel
@onready var volume_slider: HSlider = $MarginContainer/VBoxContainer/VolumeSlider

func set_volume_label(value: float) -> void:
	assert(volume_slider)
	assert(volume_label)
	volume_label.text = "Volume (" + str(int(value - volume_slider.min_value)) + "%)"
	

func _ready() -> void:
	#resolution_option_button.items = []
	for r in resolutions:
		resolution_option_button.add_item(str(r.x) + "x" + str(r.y))
	set_volume_label(volume_slider.value)
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED

func _on_volume_slider_value_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(0, value)
	set_volume_label(value)

func _on_mute_check_box_toggled(toggled_on: bool) -> void:
	AudioServer.set_bus_mute(0, toggled_on)
	if toggled_on:
		set_volume_label(volume_slider.min_value)
		volume_slider.process_mode = Node.PROCESS_MODE_DISABLED
		volume_slider.modulate.a = 0.3
	else:
		set_volume_label(volume_slider.value)
		volume_slider.process_mode = Node.PROCESS_MODE_INHERIT
		volume_slider.modulate.a = 1.0

func _on_resolution_option_button_item_selected(index: int) -> void:
	# change display/window/size/viewport_width and height, default 1280x720
	# also changed style from canvas_items to viewport
	assert(index >= 0 and index < resolutions.size())
	var r: Vector2i = resolutions[index]
	DisplayServer.window_set_size(r)

func _on_back_button_pressed() -> void:
	active_scene_manager.switch_active_scene.emit(self, previous_menu)

func _on_keybindings_button_pressed() -> void:
	active_scene_manager.switch_active_scene.emit(self, keybindings_menu)
