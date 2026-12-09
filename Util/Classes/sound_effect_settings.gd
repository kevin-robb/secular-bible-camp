extends Resource

class_name SoundEffectSettings

## Sound file(s) for this effect. If multiple, a random one is picked each time it plays; all settings are shared.
## Stored as file references (not loaded streams), so a sound is only loaded when it's played
## and is released again once nothing is playing it.
@export_file("*.mp3", "*.wav", "*.ogg") var stream_paths: Array[String]

@export_range(0.0, 1.0, 0.1) var volume_linear: float = 1.0
@export_range(0.0, 4.0, 0.5) var pitch_scale: float = 1.0
@export_range(0.0, 1.0, 0.01) var pitch_range: float = 0.0 # was 0.1 for pitched


## Optional init with a sound file path
func _init(stream_path: String = "") -> void:
	if stream_path:
		stream_paths = [stream_path]


## Apply these settings to a given audio stream player
## @param player AudioStreamPlayer or AudioStreamPlayer2D
## NOTE cannot specify player type since the options have no common parent
## @return true if successful, false if not (i.e., no streams)
func apply_settings(player: Node) -> bool:
	assert(player is AudioStreamPlayer or player is AudioStreamPlayer2D)
	if stream_paths.is_empty():
		return false
	var path: String = stream_paths.pick_random()
	# load() reuses the cached stream if it's still in memory (e.g. still held by another player)
	var stream := load(path) as AudioStream
	if not stream:
		push_error("Could not load sound %s" % path)
		return false
	@warning_ignore("unsafe_property_access")
	player.stream = stream
	@warning_ignore("unsafe_property_access")
	player.volume_db = linear_to_db(volume_linear)
	@warning_ignore("unsafe_property_access")
	player.pitch_scale = maxf(1 + randf_range(-pitch_range, pitch_range), 0.01)
	return true
