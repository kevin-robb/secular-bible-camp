## Singleton to globally manage all audio.
## - Sound effects: play() and play_at() a SoundEffect, or play_name() a registered one (see AudioRegistry).
##   Too many at once are skipped, so any of these can return null.
## - Background tracks (music, ambience, weather) play by themselves, as set up in LevelStats.tracks and
##   BiomeStats.tracks (see TrackPlayer).
## Limits and fade times are in DevSettings.
extends Node

## Audio buses (see default_bus_layout.tres); volumes are set per bus in the options menu
const SFX_BUS: StringName = &"SFX"
const MUSIC_BUS: StringName = &"Music"
## Groups of sounds that share a limit (see _get_group_limit)
const GROUP_PICKUP: StringName = &"pickup"
const GROUP_ENTITY: StringName = &"entity"


## A player for sound effects, which is reused
class Voice:
	var player: Node ## AudioStreamPlayer, or AudioStreamPlayer2D for sounds in the world
	var key: String
	var group: StringName
	var important: bool
	var started: int


	func is_playing() -> bool:
		return player.get(&"playing")

var _voices: Array[Voice] = []
## When each sound last started [ms], by SoundEffect.get_key()
var _last_started: Dictionary[String, int] = { }
var _track_player: TrackPlayer


func _ready() -> void:
	_track_player = TrackPlayer.new()
	_track_player.setup(MUSIC_BUS)
	add_child(_track_player)
	# Debugging aid: catch missing audio files
	if OS.is_debug_build():
		for problem in AudioRegistry.validate():
			push_error("AudioRegistry: " + problem)
	Console.add_command("play", console_play_sound, ["sound"], 0, "Play a sound")
	Console.add_command("tracks", console_tracks, [], 0, "Show which music, ambience, and weather tracks are playing")


## Stop all sound effects, and quickly fade out the background tracks (e.g. when leaving the game for the main menu)
func stop_all() -> void:
	for voice in _voices:
		voice.player.queue_free()
	_voices.clear()
	_last_started.clear()
	_track_player.fade_out(DevSettings.current.quit_fade_time)


## Play a sound effect everywhere. Does nothing if it's null or has no files.
## @param group Which group's limit it counts towards, if any
## @return Its player, or null if it was skipped because too many are playing
func play(sound: SoundEffect, group: StringName = &"") -> AudioStreamPlayer:
	return _play(sound, group, AudioStreamPlayer) as AudioStreamPlayer


## Play a sound effect at a place in the world, so it's quieter farther away
func play_at(sound: SoundEffect, position: Vector2, group: StringName = &"") -> AudioStreamPlayer2D:
	if position.distance_to(_get_listener_position()) > DevSettings.current.hearing_distance:
		return null # don't load it just to not hear it
	var player := _play(sound, group, AudioStreamPlayer2D, position) as AudioStreamPlayer2D
	return player


## Play a registered sound effect (see AudioRegistry)
func play_name(sound_name: StringName, group: StringName = &"") -> AudioStreamPlayer:
	return play(AudioRegistry.get_sound(sound_name), group)


func _play(sound: SoundEffect, group: StringName, player_type: Variant, position: Vector2 = Vector2.ZERO) -> Node:
	if not sound or sound.stream_paths.is_empty():
		return null
	var key: String = sound.get_key()
	var ticks: int = Time.get_ticks_msec()
	if _last_started.has(key) and ticks - _last_started[key] < sound.min_interval * 1000.0:
		return null
	var voice: Voice = _get_voice(sound, key, group, player_type)
	if not voice:
		return null
	# load() reuses the file if it's still in memory, e.g. because a voice still has it
	var path: String = sound.pick_path()
	var stream := load(path) as AudioStream
	if not stream:
		push_error("Could not load sound %s" % path)
		return null
	voice.key = key
	voice.group = group
	voice.important = sound.important
	voice.started = ticks
	_last_started[key] = ticks
	if voice.player is AudioStreamPlayer2D:
		var player_2d := voice.player as AudioStreamPlayer2D
		player_2d.max_distance = DevSettings.current.hearing_distance
		player_2d.global_position = position
	voice.player.set(&"stream", stream)
	voice.player.set(&"volume_linear", sound.volume_linear)
	voice.player.set(&"pitch_scale", sound.pick_pitch())
	voice.player.call(&"play")
	return voice.player


## Find or make a free voice for this sound, or return null if too many are playing already
func _get_voice(sound: SoundEffect, key: String, group: StringName, player_type: Variant) -> Voice:
	var same_sound: int = 0
	var same_group: int = 0
	var total: int = 0
	var free_voice: Voice = null
	var oldest_unimportant: Voice = null
	for voice in _voices:
		if not voice.is_playing():
			# the one unused for longest, so sounds played a lot stay loaded
			if is_instance_of(voice.player, player_type) and (not free_voice or voice.started < free_voice.started):
				free_voice = voice
			continue
		total += 1
		same_sound += int(voice.key == key)
		same_group += int(voice.group == group)
		if not voice.important and (not oldest_unimportant or voice.started < oldest_unimportant.started):
			oldest_unimportant = voice
	if same_sound >= sound.max_simultaneous:
		return null
	if not sound.important and group and same_group >= _get_group_limit(group):
		return null
	if total >= DevSettings.current.max_sounds:
		if not sound.important or not oldest_unimportant:
			return null
		oldest_unimportant.player.call(&"stop")
		if is_instance_of(oldest_unimportant.player, player_type):
			return oldest_unimportant
	if free_voice:
		return free_voice
	var new_voice := Voice.new()
	new_voice.player = player_type.new()
	new_voice.player.set(&"bus", SFX_BUS)
	add_child(new_voice.player)
	_voices.append(new_voice)
	return new_voice


## Most sounds of this group that can play at the same time, so there's always room for others
func _get_group_limit(group: StringName) -> int:
	match group:
		GROUP_PICKUP:
			return DevSettings.current.max_pickup_sounds
		GROUP_ENTITY:
			return DevSettings.current.max_entity_sounds
	return DevSettings.current.max_sounds


## Sounds in the world are heard from the center of the screen
func _get_listener_position() -> Vector2:
	var viewport: Viewport = get_viewport()
	return viewport.get_canvas_transform().affine_inverse() * (viewport.get_visible_rect().size / 2.0)


## DEV function to play a specific sound
func console_play_sound(sound_param: String) -> void:
	if sound_param in ["", "l", "list", "h", "help"]:
		Console.print_line("Usage: play {sound}")
		Console.print_line("where {sound} is in the audio registry (%s):" % AudioRegistry.SOUNDS_DIR)
		for sound_name in AudioRegistry.get_sound_names():
			Console.print_line("    " + sound_name)
		return
	if not AudioRegistry.has_sound(sound_param):
		Console.print_error("Invalid {sound} argument %s" % [sound_param])
		return
	play_name(sound_param)
	Console.print_line("Played sound: %s" % sound_param)


## DEV function to show the background tracks
func console_tracks() -> void:
	Console.print_line("Time of day: %s" % LevelTrack.TimeOfDay.find_key(TimeManager.get_time_of_day()).to_lower())
	for line in _track_player.get_description():
		Console.print_line(line)
