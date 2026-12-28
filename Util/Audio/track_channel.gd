class_name TrackChannel
extends RefCounted
## Plays one background track at a time out of a pool of them, fading from one to the next.
## Shortly before a track ends, it fades into another one from the pool, or into the start of the same one if
## it's the only one, so there's never a gap. When the pool changes, a track that's still in it keeps playing.
##
## Files are loaded on a background thread when they're about to play, and released once they've faded out.

## One playing file. There are several during a fade.
class Voice:
	var player: AudioStreamPlayer
	var track: AudioTrack
	var length: float
	## Position in the fade: 0 = silent, 1 = full volume
	var fade: float = 0.0
	var fade_time: float
	var fading_out: bool = false


	func remaining() -> float:
		return length - player.get_playback_position() if player.playing else 0.0

## Fade time used for tracks that don't have their own [s]
var default_crossfade_time: float = 4.0

var _parent: Node
var _bus: StringName
## The track that's playing or fading in, if any
var _current: Voice
## Tracks that are fading out
var _old: Array[Voice] = []
## Track being loaded, to play next
var _loading: AudioTrack
var _last_file: String = ""


func _init(parent: Node, bus: StringName) -> void:
	_parent = parent
	_bus = bus


## Call this every frame with the tracks that may play now.
## @param delta Real time since the last call [s] (the game may be paused with Engine.time_scale = 0)
func update(pool: Array[AudioTrack], delta: float) -> void:
	if _current and not _current.player.playing:
		_free_voice(_current) # ended without being replaced in time, e.g. the game froze for a while
		_current = null

	if pool.is_empty():
		_loading = null
		if _current:
			_fade_out_current(_get_fade_time(_current.track))
	elif not _loading:
		if not _current or not _contains(pool, _current.track):
			_request(_pick(pool))
		elif _current.remaining() <= _get_fade_time(_current.track, _current.length):
			_request(_pick(pool))
	elif not _contains(pool, _loading):
		_request(_pick(pool))

	if _loading:
		_try_start_loaded()
	if _current:
		_update_fade(_current, delta)
	for voice: Voice in _old.duplicate():
		_update_fade(voice, delta)
		if voice.fade <= 0.0 or not voice.player.playing:
			_free_voice(voice)
			_old.erase(voice)


## Fade out everything within this time [s]; nothing new plays until update() is called with a pool again
func fade_out(time: float) -> void:
	_loading = null
	if _current:
		_fade_out_current(time)
	for voice in _old:
		voice.fade_time = minf(voice.fade_time, time)


## Name and position of the current track, for debugging
func get_description() -> String:
	if not _current:
		return "-"
	return "%s (%d/%d s, %d%%)%s" % [
		_current.track.get_display_name(), _current.player.get_playback_position(), _current.length,
		roundi(_current.fade * 100.0), " + %d fading out" % _old.size() if _old else "",
	]


## Any other track than the last one, if possible
func _pick(pool: Array[AudioTrack]) -> AudioTrack:
	var others: Array[AudioTrack] = pool.filter(func(t: AudioTrack) -> bool: return t.file != _last_file)
	return others.pick_random() if others else pool[0]


## Start loading a track to play it next, or go back to it if it's still fading out
func _request(track: AudioTrack) -> void:
	_loading = null
	for voice in _old:
		if voice.track.file == track.file and voice.remaining() > 2.0 * _get_fade_time(track, voice.length):
			if _current:
				_fade_out_current(_get_fade_time(track))
			_old.erase(voice)
			_current = voice
			_current.fading_out = false
			_last_file = track.file
			return
	if ResourceLoader.load_threaded_request(track.file) == OK:
		_loading = track
	else:
		_last_file = track.file # try another one next time


func _try_start_loaded() -> void:
	var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(_loading.file)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	var track: AudioTrack = _loading
	_loading = null
	_last_file = track.file
	var stream := ResourceLoader.load_threaded_get(track.file) as AudioStream
	if not stream:
		push_error("Could not load track %s" % track.file)
		return
	# we loop by crossfading, so ignore the file's own loop setting
	if stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
	elif "loop" in stream:
		stream.set(&"loop", false)

	var voice := Voice.new()
	voice.track = track
	voice.length = stream.get_length()
	voice.fade_time = _get_fade_time(track, voice.length)
	voice.player = AudioStreamPlayer.new()
	voice.player.stream = stream
	voice.player.bus = _bus
	voice.player.volume_linear = 0.0
	_parent.add_child(voice.player)
	voice.player.play()
	if _current:
		_fade_out_current(voice.fade_time)
	_current = voice


func _fade_out_current(time: float) -> void:
	_current.fading_out = true
	_current.fade_time = time
	_old.append(_current)
	_current = null


func _update_fade(voice: Voice, delta: float) -> void:
	var step: float = delta / voice.fade_time if voice.fade_time > 0.0 else 1.0
	voice.fade = clampf(voice.fade + (-step if voice.fading_out else step), 0.0, 1.0)
	# equal power, so the total loudness stays about the same during a crossfade
	voice.player.volume_linear = sin(voice.fade * PI / 2.0) * voice.track.volume_linear


## @param length Length of the track, if known, to not spend most of a short one fading [s]
func _get_fade_time(track: AudioTrack, length: float = INF) -> float:
	var time: float = track.crossfade_time if track.crossfade_time >= 0.0 else default_crossfade_time
	return minf(time, length / 3.0)


## By file, since a level's tracks are loaded anew each time it's entered
func _contains(pool: Array[AudioTrack], track: AudioTrack) -> bool:
	return pool.any(func(t: AudioTrack) -> bool: return t.file == track.file)


func _free_voice(voice: Voice) -> void:
	voice.player.stop()
	voice.player.stream = null
	voice.player.queue_free()
