@tool
class_name AudioTrack
extends Resource
## A long background track: music, ambience, or weather. Which ones play is set up in LevelStats.tracks and
## BiomeStats.tracks. Tracks fade into each other, and into themselves to loop (see TrackPlayer).
##
## Save it in res://Resources/Audio/Tracks/ to register it by name and share it (see AudioRegistry).
## Only the path of the file is stored, so loading this doesn't load any audio.

## One track of each of these can play at the same time
enum Channel { MUSIC, AMBIENCE, WEATHER }

@export_file("*.mp3", "*.wav", "*.ogg") var file: String
@export var channel: Channel = Channel.MUSIC
@export_range(0.0, 1.0, 0.05) var volume_linear: float = 1.0
## How long it takes to fade into this track, including into itself when it loops [s];
## negative = SoundManager's default_crossfade_time
@export_range(-1.0, 30.0, 0.5) var crossfade_time: float = -1.0


## Name for debug output
func get_display_name() -> String:
	if resource_path and "::" not in resource_path:
		return resource_path.get_file().get_basename()
	return ResourceUID.ensure_path(file).get_file().get_basename()
