extends Resource

class_name SoundEffectSettings

## Audio stream(s) associated with this sound effect. If multiple, a random one will be selected on use, and all settings are shared.
@export var streams: Array[AudioStream]

@export_range(0.0, 1.0, 0.1) var volume_linear: float = 1.0
@export_range(0.0, 4.0, 0.5) var pitch_scale: float = 1.0
@export_range(0.0, 1.0, 0.01) var pitch_range: float = 0.0 # was 0.1 for pitched


## Optional init with a stream
func _init(stream: AudioStream = null) -> void:
	if stream == null:
		return
	self.streams = [stream]


## Apply these settings to a given audio stream player
## @param player AudioStreamPlayer or AudioStreamPlayer2D
## NOTE cannot specify player type since the options have no common parent
## @return true if successful, false if not (i.e., no streams)
func apply_settings(player: Node) -> bool:
	assert(player is AudioStreamPlayer or player is AudioStreamPlayer2D)
	if not streams or streams.is_empty():
		return false
	assert(streams and not streams.is_empty(), "no stream(s) defined")
	@warning_ignore("unsafe_property_access")
	player.stream = streams.pick_random()
	@warning_ignore("unsafe_property_access")
	player.volume_db = linear_to_db(volume_linear)
	@warning_ignore("unsafe_property_access")
	player.pitch_scale = maxf(1 + randf_range(-pitch_range, pitch_range), 0.01)
	return true
