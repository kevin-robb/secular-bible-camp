@tool
extends EditorInspectorPlugin
## Adds a row above every SoundEffect and AudioTrack property, and every list of LevelTracks or AnimationSounds,
## to drop audio files on and to listen to them. Also lists the files of a SoundEffect or AudioTrack itself, each
## with a play button.
## Only paths are stored in the resources, so none of this makes the game load any audio early.

const AudioDropProperty = preload("audio_drop_property.gd")
const AudioFileList = preload("audio_file_list.gd")

## Plays the previews
var player: AudioStreamPlayer


func _can_handle(_object: Object) -> bool:
	return true


func _parse_begin(object: Object) -> void:
	if object is SoundEffect or object is AudioTrack:
		var list := AudioFileList.new()
		list.setup(object as Resource, player)
		add_custom_control(list)


func _parse_property(_object: Object, type: Variant.Type, name: String, _hint_type: PropertyHint, hint_string: String, _usage_flags: int, _wide: bool) -> bool:
	var value_type: String = ""
	if type == TYPE_OBJECT and hint_string in ["SoundEffect", "AudioTrack"]:
		value_type = hint_string
	elif type == TYPE_ARRAY: # typed array hints look like "24/17:LevelTrack"
		var element_type: String = hint_string.get_slice(":", hint_string.get_slice_count(":") - 1)
		if element_type in ["LevelTrack", "AnimationSound"]:
			value_type = element_type
	if value_type:
		var editor := AudioDropProperty.new()
		editor.setup(value_type, player)
		add_property_editor(name, editor, false, " ")
	return false # keep the normal editor for the property too
