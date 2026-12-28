@tool
extends Object
## Shared helpers for the audio inspector controls

const EXTENSIONS: Array[String] = ["mp3", "wav", "ogg"]


## The audio files in what's being dragged from the FileSystem dock, if it's only audio files
static func get_audio_files(data: Variant) -> PackedStringArray:
	if data is not Dictionary or data.get("type") != "files":
		return []
	for file: String in data["files"]:
		if file.get_extension().to_lower() not in EXTENSIONS:
			return []
	return PackedStringArray(data["files"])


## As stored by @export_file: these stay valid if a file is moved
static func to_uids(files: PackedStringArray) -> Array[String]:
	var out: Array[String] = []
	for file in files:
		out.append(ResourceUID.path_to_uid(file))
	return out


static func make_track(file: String) -> AudioTrack:
	var track := AudioTrack.new()
	track.file = ResourceUID.path_to_uid(file)
	# guess the channel from the folder
	if file.containsn("weather") or file.containsn("rain"):
		track.channel = AudioTrack.Channel.WEATHER
	elif file.containsn("ambien"):
		track.channel = AudioTrack.Channel.AMBIENCE
	return track


## All audio files used by a SoundEffect, AudioTrack, LevelTrack, or AnimationSound, or a list of them
static func get_paths(value: Variant) -> PackedStringArray:
	var paths := PackedStringArray()
	if value is Array:
		for element: Variant in value:
			paths.append_array(get_paths(element))
	elif value is SoundEffect:
		for path: String in value.stream_paths:
			if path:
				paths.append(path)
	elif value is AudioTrack:
		if value.file:
			paths.append(value.file)
	elif value is LevelTrack:
		paths = get_paths(value.track)
	elif value is AnimationSound:
		paths = get_paths(value.sound)
	return paths


static func get_display_name(path: String) -> String:
	return ResourceUID.ensure_path(path).get_file()


## Play one of the resource's files (a random one if none is given), with its volume and pitch
static func play(player: AudioStreamPlayer, value: Variant, path: String = "") -> void:
	if value is LevelTrack:
		value = value.track
	elif value is AnimationSound:
		value = value.sound
	if not path:
		path = Array(get_paths(value)).pick_random()
	var stream := load(path) as AudioStream
	if not stream:
		push_error("Could not load %s" % path)
		return
	player.stream = stream
	player.volume_linear = value.volume_linear
	player.pitch_scale = value.pick_pitch() if value is SoundEffect else 1.0
	player.play()


static func stop(player: AudioStreamPlayer) -> void:
	player.stop()
	player.stream = null
