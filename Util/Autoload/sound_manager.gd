extends Node
## Singleton class to globally manage all audio

## TODO find the wizards and the wastes sound files and add them here.
## TODO make a way to play one background music track at a time, looping it, 
## and able to switch at any time. should fade out/in to the next track

var channel_count : int = 10

var audio_players : Array[AudioStreamPlayer] = []
var spatial_audio_players : Array[AudioStreamPlayer2D] = []

var background_channel_count : int = 3
var background_audio_players : Array[AudioStreamPlayer] = []

var current_channel : int = 0
var current_spatial_channel : int = 0

func _ready():
	for i in channel_count:
		var new_player = AudioStreamPlayer.new()
		audio_players.append(new_player)
		add_child(new_player)
		var new_spatial_player = AudioStreamPlayer2D.new()
		spatial_audio_players.append(new_spatial_player)
		add_child(new_spatial_player)
	for i in background_channel_count:
		var new_player = AudioStreamPlayer.new()
		background_audio_players.append(new_player)
		add_child(new_player)


## Stop the track playing in specified background channel.
func stop_background_channel(channel:int) -> void:
	assert(channel < background_channel_count)
	var player : AudioStreamPlayer = background_audio_players[channel]
	if player.is_playing():
		player.stop()  # TODO fade it out
	

## Play a sound on the specified background channel.
## If something is already playing on this channel, fade it out and fade in the new track.
func play_background_sound(channel:int, stream: AudioStream, vol: float = 1.0) -> AudioStreamPlayer:
	assert(channel < background_channel_count)
	var player : AudioStreamPlayer = background_audio_players[channel]
	if player.is_playing():
		player.stop()  # TODO fade it out
	player.volume_db = linear_to_db(vol)
	player.stream = stream
	player.play()  # TODO fade it in
	return player


## Play a sound, and call the given callback function when done
func play_sound_with_callback(stream: AudioStream, callback: Callable, vol: float = 1.0) -> AudioStreamPlayer:
	var player : AudioStreamPlayer = get_audio_player(audio_players)
	player.volume_db = linear_to_db(vol)
	player.stream = stream
	player.finished.connect(callback)
	player.play()
	return player


func play_sound(stream: AudioStream, vol: float = 1.0) -> AudioStreamPlayer:
	var player : AudioStreamPlayer = get_audio_player(audio_players)
	player.volume_db = linear_to_db(vol)
	player.stream = stream
	player.play()
	return player


func play_sound_pitched(stream: AudioStream, pitch_range: float = 0.1, vol: float = 1.0) -> AudioStreamPlayer:
	var player : AudioStreamPlayer = get_audio_player(audio_players)
	player.volume_db = linear_to_db(vol)
	player.stream = stream
	player.pitch_scale = maxf(1 + randf_range(-pitch_range, pitch_range), 0.01)
	player.play()
	return player


func play_spatial_sound(stream: AudioStream, pos: Vector2, vol: float = 1.0) -> AudioStreamPlayer2D:
	var player : AudioStreamPlayer2D = get_audio_player(spatial_audio_players)
	player.volume_db = linear_to_db(vol)
	player.stream = stream
	player.global_position = pos
	player.play()
	return player


func play_spatial_sound_pitched(stream: AudioStream, pos: Vector2, pitch_range: float = 0.1, vol: float = 1.0) -> AudioStreamPlayer2D:
	var player : AudioStreamPlayer2D = get_audio_player(spatial_audio_players)
	player.volume_db = linear_to_db(vol)
	player.stream = stream
	player.global_position = pos
	player.pitch_scale *= randf_range(-pitch_range, pitch_range)
	player.play()
	return player


func get_audio_player(players: Array):
	var player = players[current_channel]
	current_channel += 1
	current_channel %= channel_count
	
	return player
