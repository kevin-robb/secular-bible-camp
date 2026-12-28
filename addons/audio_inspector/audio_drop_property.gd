@tool
extends EditorProperty
## Row for one property holding sounds or tracks: drop audio files here to set it, and play/stop buttons.

const Files = preload("audio_files.gd")

## Class of the property's value, or of its elements if it's a list
var value_type: String
var _player: AudioStreamPlayer
var _play_button := Button.new()
var _label := Label.new()


func setup(p_value_type: String, player: AudioStreamPlayer) -> void:
	value_type = p_value_type
	_player = player
	draw_label = false # use the full width, to have room for the file names
	var row := HBoxContainer.new()
	_play_button.text = "▶"
	_play_button.tooltip_text = "Play one of these, the way the game does"
	_play_button.pressed.connect(_on_play_pressed)
	row.add_child(_play_button)
	var stop_button := Button.new()
	stop_button.text = "■"
	stop_button.tooltip_text = "Stop"
	stop_button.pressed.connect(func() -> void: Files.stop(_player))
	row.add_child(stop_button)
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.clip_text = true
	_label.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(_label)
	add_child(row)
	# drops land on whichever child is under the mouse, so pass them all on to us
	for control: Control in [row, _play_button, stop_button, _label]:
		control.set_drag_forwarding(Callable(), _can_drop_on_child, _drop_on_child)


func _update_property() -> void:
	var paths: PackedStringArray = _get_paths()
	_play_button.disabled = paths.is_empty()
	if paths.is_empty():
		_label.text = "Drop audio files here"
	else:
		_label.text = ", ".join(Array(paths).map(Files.get_display_name))
	_label.tooltip_text = "\n".join(Array(paths).map(Files.get_display_name)) + "\n\nDrop audio files here to add them"


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return not Files.get_audio_files(data).is_empty()


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	add_files(Files.get_audio_files(data))


func _can_drop_on_child(at_position: Vector2, data: Variant) -> bool:
	return _can_drop_data(at_position, data)


func _drop_on_child(at_position: Vector2, data: Variant) -> void:
	_drop_data(at_position, data)


## Add audio files to the property's value (or make one). A SoundEffect or AudioTrack that's saved in its own file is
## replaced rather than changed, since other things may use it too.
func add_files(files: PackedStringArray) -> void:
	var value: Variant = get_edited_object().get(get_edited_property())
	match value_type:
		"SoundEffect":
			var old := value as SoundEffect
			var is_own: bool = old and (old.resource_path.is_empty() or "::" in old.resource_path)
			var sound: SoundEffect = old.duplicate() if is_own else SoundEffect.new()
			sound.stream_paths = sound.stream_paths + Files.to_uids(files)
			emit_changed(get_edited_property(), sound)
		"AudioTrack":
			emit_changed(get_edited_property(), Files.make_track(files[0]))
		"LevelTrack":
			var tracks: Array[LevelTrack] = []
			tracks.assign(value)
			for file in files:
				var track := LevelTrack.new()
				track.track = Files.make_track(file)
				if track.track.channel == AudioTrack.Channel.WEATHER:
					track.weather = LevelTrack.Weather.RAIN
				tracks.append(track)
			emit_changed(get_edited_property(), tracks)
		"AnimationSound":
			var sounds: Array[AnimationSound] = []
			sounds.assign(value)
			var animation_sound := AnimationSound.new()
			animation_sound.sound = SoundEffect.new()
			animation_sound.sound.stream_paths = Files.to_uids(files)
			sounds.append(animation_sound)
			emit_changed(get_edited_property(), sounds)


func _on_play_pressed() -> void:
	var value: Variant = get_edited_object().get(get_edited_property())
	var options: Array = value if value is Array else [value]
	options = options.filter(func(o: Variant) -> bool: return not Files.get_paths(o).is_empty())
	if options:
		Files.play(_player, options.pick_random())


func _get_paths() -> PackedStringArray:
	return Files.get_paths(get_edited_object().get(get_edited_property()))
