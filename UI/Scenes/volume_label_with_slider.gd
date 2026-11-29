class_name VolumeLabelWithSlider
extends HBoxContainer
## Volume slider (0-100%) for one audio bus. Applies to the AudioServer and saves to config.

## Default volume when nothing is saved yet (100% = unity gain, the sound files' own loudness)
const DEFAULT_VOLUME_PERCENT: float = 100.0
## Volume used for 0% (effectively silent, avoids -inf dB)
const SILENT_DB: float = -80.0
## Audio bus and label for each volume type
const BUS_NAMES: Dictionary[String, StringName] = { "master": &"Master", "music": &"Music", "sfx": &"SFX" }
const DISPLAY_NAMES: Dictionary[String, String] = {
	"master": "Master Volume",
	"music": "Music & Ambience",
	"sfx": "Sound Effects",
}

## Type of volume this controls (e.g., master)
@export_enum("master", "music", "sfx") var volume_type: String = "master"
var setting_key: String
var display_name: String
var bus_index: int = -1
var _muted: bool = false

@onready var volume_label: Label = $VolumeLabel
## Slider reference, value is a percentage from 0 to 100
@onready var volume_slider: HSlider = $VolumeSlider


func _ready() -> void:
	volume_type = volume_type.to_lower()
	assert(BUS_NAMES.has(volume_type), "Unknown volume type " + volume_type)
	setting_key = volume_type + "_volume_percent"
	display_name = DISPLAY_NAMES[volume_type]
	bus_index = AudioServer.get_bus_index(BUS_NAMES[volume_type])
	assert(bus_index != -1, "Missing audio bus %s (see default_bus_layout.tres)" % BUS_NAMES[volume_type])
	volume_slider.min_value = 0.0
	volume_slider.max_value = 100.0
	volume_slider.step = 1.0
	volume_slider.set_value_no_signal(_load_percent())
	_apply()


## Read the saved percentage, migrating the old dB-based setting (slider used to be -50..+50 dB)
func _load_percent() -> float:
	if ConfigFileHandler.setting_exists("audio", setting_key):
		return clampf(float(ConfigFileHandler.load_setting("audio", setting_key)), 0.0, 100.0)
	var percent: float = DEFAULT_VOLUME_PERCENT
	var legacy_key: String = volume_type + "_volume"
	if ConfigFileHandler.setting_exists("audio", legacy_key):
		percent = roundf(clampf(db_to_linear(float(ConfigFileHandler.load_setting("audio", legacy_key))) * 100.0, 0.0, 100.0))
		ConfigFileHandler.erase_setting("audio", legacy_key)
	ConfigFileHandler.save_setting("audio", setting_key, percent)
	return percent


## Update the label text, and assign the volume to this slider's bus
func _apply() -> void:
	var percent: float = volume_slider.value
	volume_label.text = "%s (%s)" % [display_name, "muted" if _muted else "%d%%" % int(percent)]
	var db: float = SILENT_DB if percent <= 0.0 else linear_to_db(percent / 100.0)
	AudioServer.set_bus_volume_db(bus_index, db)


## Callback when the slider is changed. Save new value to config file, and apply it
func _on_volume_slider_value_changed(_value: float) -> void:
	_apply()
	ConfigFileHandler.save_setting("audio", setting_key, volume_slider.value)


## Toggle whether high-level Mute is enabled, so this slider is disabled
## (muting itself is done on the Master bus by the options menu)
func toggle_mute(muted: bool) -> void:
	_muted = muted
	volume_slider.editable = not muted
	volume_slider.focus_mode = Control.FOCUS_NONE if muted else Control.FOCUS_ALL
	volume_slider.modulate.a = 0.3 if muted else 1.0
	_apply()
