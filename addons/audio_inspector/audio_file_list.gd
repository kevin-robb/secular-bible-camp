@tool
extends VBoxContainer
## Lists the files of a SoundEffect or AudioTrack, each with a play button, using the resource's volume and pitch

const Files = preload("audio_files.gd")

var _resource: Resource
var _player: AudioStreamPlayer
var _shown_paths: PackedStringArray


func setup(resource: Resource, player: AudioStreamPlayer) -> void:
	_resource = resource
	_player = player
	_refresh()


## The inspector doesn't tell us about changes to the files, so check
func _process(_delta: float) -> void:
	if Files.get_paths(_resource) != _shown_paths:
		_refresh()


func _refresh() -> void:
	_shown_paths = Files.get_paths(_resource)
	for child in get_children():
		child.queue_free()
	for path in _shown_paths:
		var row := HBoxContainer.new()
		var button := Button.new()
		button.text = "▶"
		button.pressed.connect(func() -> void: Files.play(_player, _resource, path))
		row.add_child(button)
		var stop_button := Button.new()
		stop_button.text = "■"
		stop_button.pressed.connect(func() -> void: Files.stop(_player))
		row.add_child(stop_button)
		var label := Label.new()
		label.text = Files.get_display_name(path)
		label.clip_text = true
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		add_child(row)
