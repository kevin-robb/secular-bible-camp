class_name AudioRegistry
extends Object
## Registry of every shared sound effect and background track. To add one, save a SoundEffect in
## res://Resources/Audio/Sounds/ or an AudioTrack in res://Resources/Audio/Tracks/. That's all:
## its name is the file name without ".tres". Subfolders are fine too, e.g. "animals/cow_moo".
##
## These resources only refer to audio files, which aren't loaded until they're played.

const SOUNDS_DIR: String = "res://Resources/Audio/Sounds/"
const TRACKS_DIR: String = "res://Resources/Audio/Tracks/"

## Sounds that code plays by name; validate() checks that they exist
const ITEM_PICKUP: StringName = &"item_pickup" ## any item without its own Item.pickup_sound
const UPGRADE_PICKUP: StringName = &"upgrade_pickup" ## any upgrade without its own Item.pickup_sound
const DIALOG_TEXT: StringName = &"dialog_text"
const PLAYER_DEATH: StringName = &"player_death"
const PLAYER_SHOOT: StringName = &"player_shoot" ## any weapon without its own WeaponStats.sound_effect
const USED_BY_CODE: Array[StringName] = [ITEM_PICKUP, UPGRADE_PICKUP, DIALOG_TEXT, PLAYER_DEATH, PLAYER_SHOOT]


## The sound with this name, or null (with an error) if there isn't one
static func get_sound(name: StringName) -> SoundEffect:
	return _get_resource(SOUNDS_DIR, name) as SoundEffect


## The track with this name, or null (with an error) if there isn't one
static func get_track(name: StringName) -> AudioTrack:
	return _get_resource(TRACKS_DIR, name) as AudioTrack


static func has_sound(name: StringName) -> bool:
	return ResourceLoader.exists(SOUNDS_DIR + name + ".tres")


static func get_sound_names() -> PackedStringArray:
	return _list_names(SOUNDS_DIR)


static func get_track_names() -> PackedStringArray:
	return _list_names(TRACKS_DIR)


## Check that everything registered refers to audio files that exist (without loading them), and that all sounds
## used by code are there. Returns the problems found (empty if none).
static func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	for name in USED_BY_CODE:
		if not has_sound(name):
			problems.append("Sound %s is used by code, but there's no %s%s.tres" % [name, SOUNDS_DIR, name])
	for name in get_sound_names():
		var sound: SoundEffect = get_sound(name)
		if not sound:
			problems.append("%s is not a SoundEffect" % name)
		elif sound.stream_paths.is_empty():
			problems.append("Sound %s has no files" % name)
		else:
			for path in sound.stream_paths:
				if not ResourceLoader.exists(path):
					problems.append("Sound %s: file not found: %s" % [name, path])
	for name in get_track_names():
		var track: AudioTrack = get_track(name)
		if not track:
			problems.append("%s is not an AudioTrack" % name)
		elif not ResourceLoader.exists(track.file):
			problems.append("Track %s: file not found: %s" % [name, track.file])
	return problems


static func _get_resource(dir: String, name: StringName) -> Resource:
	var path: String = dir + name + ".tres"
	if not ResourceLoader.exists(path):
		push_error("Not in the audio registry: %s" % path)
		return null
	return load(path)


static func _list_names(dir: String, subdir: String = "") -> PackedStringArray:
	var names := PackedStringArray()
	for file in ResourceLoader.list_directory(dir + subdir):
		if file.ends_with("/"):
			names.append_array(_list_names(dir, subdir + file))
		elif file.ends_with(".tres"):
			names.append(subdir + file.trim_suffix(".tres"))
	return names
