class_name TrackPlayer
extends Node
## Plays the background tracks (music, ambience, weather) of the current level, for the time of day, weather, and
## biome the player is in. Each AudioTrack.Channel plays one track at a time. See LevelStats.tracks to set them up.
## Tracks for the current time of day are mixed with "anytime" ones, and a random one of them is picked.

## How often to check which tracks should be playing [s]
const CHECK_INTERVAL: float = 0.25
## How long the player must be in a different biome before changing to its tracks, so walking along the edge of
## one doesn't keep switching back and forth [s]
const BIOME_CHANGE_DELAY: float = 2.0
## Longest step for fades [s], so they continue where they were after the game freezes, e.g. while loading a level
const MAX_STEP: float = 0.1

var _channels: Dictionary[AudioTrack.Channel, TrackChannel] = { }
var _pools: Dictionary[AudioTrack.Channel, Array] = { }
var _last_ticks: int = 0
var _time_to_check: float = 0.0
var _biome: BiomeStats
var _time_in_other_biome: float = 0.0


func setup(bus: StringName, default_crossfade_time: float) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # keep playing in menus
	for channel: AudioTrack.Channel in AudioTrack.Channel.values():
		_channels[channel] = TrackChannel.new(self, bus)
		_channels[channel].default_crossfade_time = default_crossfade_time
		_pools[channel] = [] as Array[AudioTrack]


func _process(_delta: float) -> void:
	# use real time, since Engine.time_scale is 0 in menus
	var ticks: int = Time.get_ticks_usec()
	var elapsed: float = (ticks - _last_ticks) / 1000000.0 if _last_ticks else 0.0
	_last_ticks = ticks
	_time_to_check -= elapsed
	if _time_to_check <= 0.0:
		_time_to_check = CHECK_INTERVAL
		_update_pools()
	for channel in _channels:
		_channels[channel].update(_pools[channel], minf(elapsed, MAX_STEP))


## Fade out all tracks, e.g. at the end of a game
func fade_out(time: float) -> void:
	for channel in _channels:
		_pools[channel] = [] as Array[AudioTrack]
		_channels[channel].fade_out(time)
	_biome = null


## What each channel is playing, for the "tracks" console command
func get_description() -> PackedStringArray:
	var lines := PackedStringArray()
	for channel in _channels:
		var names: Array = _pools[channel].map(func(t: AudioTrack) -> String: return t.get_display_name())
		lines.append("%s: %s" % [AudioTrack.Channel.find_key(channel).capitalize(), _channels[channel].get_description()])
		lines.append("    can play: %s" % (", ".join(names) if names else "nothing"))
	return lines


func _update_pools() -> void:
	var level := get_tree().get_first_node_in_group(Level.GROUP) as Level
	var stats: LevelStats = level.stats if level else null
	if level:
		_update_biome(level)
	else:
		_biome = null
	var time: LevelTrack.TimeOfDay = TimeManager.get_time_of_day()
	var weather: LevelTrack.Weather = LevelTrack.Weather.CLEAR
	if stats and stats.outdoors and TimeManager.current_weather_state == TimeManager.WEATHER_STATE.RAIN:
		weather = LevelTrack.Weather.RAIN
	for channel in _channels:
		var pool: Array[AudioTrack] = []
		if _biome:
			pool = _get_matching(_biome.tracks, channel, time, weather)
		if pool.is_empty() and stats:
			pool = _get_matching(stats.tracks, channel, time, weather)
		_pools[channel] = pool


func _get_matching(tracks: Array[LevelTrack], channel: AudioTrack.Channel, time: LevelTrack.TimeOfDay, weather: LevelTrack.Weather) -> Array[AudioTrack]:
	var pool: Array[AudioTrack] = []
	for t in tracks:
		if t and t.matches(channel, time, weather):
			pool.append(t.track)
	return pool


func _update_biome(level: Level) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var biome: BiomeStats = level.get_biome_at(player.global_position) if player else null
	if biome == _biome or not biome: # e.g. on a dock over water
		_time_in_other_biome = 0.0
		return
	_time_in_other_biome += CHECK_INTERVAL
	if not _biome or _time_in_other_biome >= BIOME_CHANGE_DELAY:
		_biome = biome
		_time_in_other_biome = 0.0
