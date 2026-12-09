## Singleton to globally manage all audio
extends Node

## Database of all sound effects with their settings. Entries only reference sound files;
## each file is loaded when first played (see SoundEffectSettings.apply_settings).
@export var db: Dictionary[String, SoundEffectSettings]


## Small wrapper class to manage channels for a single audio player type
class AudioChannelMultiplexer:
	var num_channels: int = 10
	var audio_players: Array = []
	var current_channel: int = 0


	## Init the set of players for the specified type
	## @param type Type of audio players, either AudioStreamPlayer or AudioStreamPlayer2D
	## @param channels Number of channels to support
	func setup(type: Variant, channels: int) -> void:
		num_channels = channels
		for i: int in range(num_channels):
			@warning_ignore("unsafe_method_access")
			audio_players.append(type.new())
			#add_child(new_player)  # TODO figure out how to add child nodes within this class


	## Generic caller to get the next available audio player.
	## Optionally request a specific channel.
	func get_audio_player(channel: int = -1) -> Variant:
		if channel != -1:
			return audio_players[channel]
		var player: Variant = audio_players[current_channel]
		current_channel += 1
		current_channel %= num_channels
		return player

## Managers for each set of audio channels
var NORMAL_AUDIO: AudioChannelMultiplexer
var SPATIAL_AUDIO: AudioChannelMultiplexer
var BACKGROUND_AUDIO: AudioChannelMultiplexer

## Audio buses (see default_bus_layout.tres); volumes are set per bus in the options menu
const SFX_BUS: StringName = &"SFX"
const MUSIC_BUS: StringName = &"Music"

## db key currently playing on each background channel
var _background_keys: Dictionary[int, String] = { }

## Whether to fade background channel changes in/out
const FADE_BACKGROUND_TRANSITIONS: bool = false
## Seconds to fade in/out background audio
const BACKGROUND_AUDIO_FADE_DURATION: float = 5


func _ready() -> void:
	NORMAL_AUDIO = AudioChannelMultiplexer.new()
	NORMAL_AUDIO.setup(AudioStreamPlayer, 10)
	for p: Node in NORMAL_AUDIO.audio_players:
		p.set("bus", SFX_BUS)
		add_child(p)

	SPATIAL_AUDIO = AudioChannelMultiplexer.new()
	SPATIAL_AUDIO.setup(AudioStreamPlayer2D, 10)
	for p: Node in SPATIAL_AUDIO.audio_players:
		p.set("bus", SFX_BUS)
		add_child(p)

	BACKGROUND_AUDIO = AudioChannelMultiplexer.new()
	BACKGROUND_AUDIO.setup(AudioStreamPlayer, 3)
	for p: Node in BACKGROUND_AUDIO.audio_players:
		p.set("bus", MUSIC_BUS) # background soundscapes/weather (and future music)
		add_child(p)


## Stop every sound immediately (e.g. when leaving the game for the main menu)
## and release the loaded sound files
func stop_all() -> void:
	for mux: AudioChannelMultiplexer in [NORMAL_AUDIO, SPATIAL_AUDIO, BACKGROUND_AUDIO]:
		for p: Node in mux.audio_players:
			p.call("stop")
			p.set("stream", null)
	_background_keys.clear()


## Stop the track playing in specified background channel.
## Background tracks are large, so the stream is released once stopped (it's re-loaded if played again).
func stop_background_channel(channel: int) -> void:
	_background_keys.erase(channel)
	var player: AudioStreamPlayer = BACKGROUND_AUDIO.get_audio_player(channel)
	if not player.is_playing():
		player.stream = null
		return
	if not FADE_BACKGROUND_TRANSITIONS:
		player.stop()
		player.stream = null
		return
	# use a tween to fade the audio out, then stop it
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(player, "volume_db", linear_to_db(0.001), BACKGROUND_AUDIO_FADE_DURATION).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tween.tween_callback(player.stop)
	tween.tween_callback(player.set.bind(&"stream", null))
	tween.play()
	await tween.finished


## Play a sound on the specified background channel.
## If something is already playing on this channel, fade it out and fade in the new track.
## If the same sound is already playing on that channel, it just keeps playing.
func play_background_sound(channel: int, sound_key: String) -> AudioStreamPlayer:
	assert(sound_key in db.keys(), "Unknown key " + sound_key + " not found in sounds database")
	var settings: SoundEffectSettings = db[sound_key]
	var player: AudioStreamPlayer = BACKGROUND_AUDIO.get_audio_player(channel)
	if _background_keys.get(channel, "") == sound_key and player.is_playing():
		return player
	await stop_background_channel(channel)
	if not settings.apply_settings(player):
		return
	_background_keys[channel] = sound_key
	if not FADE_BACKGROUND_TRANSITIONS:
		player.play()
		return player
	# start playing silenced, then fade in
	var desired_vol: float = player.volume_db
	player.volume_db = linear_to_db(0.001)
	player.play()
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(player, "volume_db", desired_vol, BACKGROUND_AUDIO_FADE_DURATION).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_EXPO)
	tween.play()
	await tween.finished
	return player


## Play a sound specified in database.
## AudioStreamPlayer is returned, so consumer can do some things with it, e.g.,
##   play_sound(snd).finished.connect(callback)
##   await play_sound(snd).finished
func play_sound(sound_key: String) -> AudioStreamPlayer:
	assert(sound_key in db.keys(), "Unknown key " + sound_key + " not found in sounds database")
	var settings: SoundEffectSettings = db[sound_key]
	var player: AudioStreamPlayer = NORMAL_AUDIO.get_audio_player()
	if not settings.apply_settings(player):
		return
	player.play()
	return player


## Play a 2D sound specified in settings struct
func play_sound_2d(pos: Vector2, sound_key: String) -> AudioStreamPlayer2D:
	assert(sound_key in db.keys(), "Unknown key " + sound_key + " not found in sounds database")
	var settings: SoundEffectSettings = db[sound_key]
	var player: AudioStreamPlayer2D = SPATIAL_AUDIO.get_audio_player()
	if not settings.apply_settings(player):
		return
	player.global_position = pos
	player.play()
	return player


## DEV function to play a specific sound
func console_play_sound(sound_param: String) -> void:
	# Check help
	if sound_param in ["", "l", "list", "h", "help"]:
		Console.print_line("Usage: play {sound}")
		Console.print_line("where {sound} is a key in the SoundManager database:")
		for k: String in db.keys():
			Console.print_line("    %s" % k)
		# Console.print_line("    %s" % str(db.keys()))
		return
	if sound_param not in db.keys():
		Console.print_error("Invalid {sound} argument %s" % [sound_param])
		return
	SoundManager.play_sound(sound_param)
	Console.print_line("Played sound: %s" % sound_param)
