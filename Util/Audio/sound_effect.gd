@tool
class_name SoundEffect
extends Resource
## One sound effect: a file (or several to pick from at random) and how to play it. Play it with SoundManager.
##
## Save it in res://Resources/Audio/Sounds/ to register it by name and share it (see AudioRegistry), or make it
## directly in the stats that use it, by dropping audio files onto the property in the inspector.
##
## Only the paths of the files are stored, so loading this (or the stats using it) doesn't load any audio.
## A file is loaded when it's played, and released once the player that played it is needed for something else.

## Sound file(s) for this effect. If there are several, a random one is picked each time it plays.
@export_file("*.mp3", "*.wav", "*.ogg") var stream_paths: Array[String]

@export_range(0.0, 1.0, 0.05) var volume_linear: float = 1.0
@export_range(0.05, 4.0, 0.05) var pitch_scale: float = 1.0
## Random variation of the pitch each time it plays (0.1 = up to 10% higher or lower)
@export_range(0.0, 1.0, 0.01) var pitch_range: float = 0.0

@export_group("Limits")
## How many of this sound can play at the same time; any more are skipped
@export_range(1, 16, 1) var max_simultaneous: int = 3
## Skip this sound if it already started less than this long ago [s]. The same sound playing several times
## at (almost) the same moment is just louder, not richer.
@export_range(0.0, 1.0, 0.01) var min_interval: float = 0.04
## Always play this one, cutting off another sound if there are too many already (e.g. the player being hurt)
@export var important: bool = false

## Index of the file picked last, to not pick the same one twice in a row
var _last_index: int = -1


## Path of the file to play this time ("" if there are none)
func pick_path() -> String:
	if stream_paths.is_empty():
		return ""
	var index: int = randi() % stream_paths.size()
	if index == _last_index:
		index = (index + 1) % stream_paths.size()
	_last_index = index
	return stream_paths[index]


func pick_pitch() -> float:
	return maxf(pitch_scale * (1.0 + randf_range(-pitch_range, pitch_range)), 0.01)


## What identifies this sound for its limits. Not the resource itself, since every entity has its own copy.
func get_key() -> String:
	return "|".join(stream_paths)
