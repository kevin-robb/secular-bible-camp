extends HBoxContainer
class_name VolumeLabelWithSlider

## Type of volume this controls (e.g., master)
@export_enum("master", "music", "sfx") var volume_type: String = "master"
var volume_key: String
var display_name: String

@onready var volume_label: Label = $VolumeLabel
## Slider reference, value goes from -50 to 50
@onready var volume_slider: HSlider = $VolumeSlider

func _ready() -> void:
	assert(volume_type, "Must specify volume type")
	volume_type = volume_type.to_lower()
	volume_key = volume_type + "_volume"
	display_name = volume_type[0].to_upper() + volume_type.substr(1) + " Volume"
	volume_slider.value = ConfigFileHandler.load_setting("audio", volume_key)  # will trigger callback immediately

## Update the label text to show new percentage, and assign volume to AudioServer
func set_volume(value: float) -> void:
	assert(volume_label)
	assert(volume_slider)
	assert(display_name)
	var range: float = volume_slider.max_value - volume_slider.min_value
	var ratio: float = (value - volume_slider.min_value) / range  # ratio in [0, 1]
	volume_label.text = display_name + " (" + str(int(ratio * 100)) + "%)"
	
	# Assign the actual value in the AudioServer
	# TODO communicate with my custom sound manager
	# TODO differentiate master vs music vs sfx volumes
	if volume_key == "master_volume":
		AudioServer.set_bus_volume_db(0, value)

## Callback when the slider is changed. Save new value to config file, and update the displayed percentage
func _on_volume_slider_value_changed(value: float) -> void:
	set_volume(value)
	ConfigFileHandler.save_setting("audio", volume_key, value)

## Toggle whether high-level Mute is enabled, so this slider is disabled
func toggle_mute(muted: bool) -> void:
	if muted:
		set_volume(volume_slider.min_value)
		volume_slider.process_mode = Node.PROCESS_MODE_DISABLED
		volume_slider.modulate.a = 0.3
	else:
		set_volume(volume_slider.value)
		volume_slider.process_mode = Node.PROCESS_MODE_INHERIT
		volume_slider.modulate.a = 1.0
