## Autoload class to manage game time, day-night cycle, UI, and sounds
extends Node

## Time intervals to send signals & update things
enum TIME_PRECISION {MINUTE, TEN_MINUTE, HOUR}
@export var precision: TIME_PRECISION = TIME_PRECISION.TEN_MINUTE

const MINUTES_PER_DAY: int = 1440
const MINUTES_PER_HOUR: int = 60
const INGAME_TO_REAL_MINUTE_DURATION: float = (2 * PI) / MINUTES_PER_DAY

## Signal that will be emitted when there is a new time
signal time_tick(sec_since_start:float, day:int, hour:int, minute:int)

@export var INGAME_SPEED = 20.0
@export var INITIAL_HOUR = 12:
	set(h):
		INITIAL_HOUR = h
		time = INGAME_TO_REAL_MINUTE_DURATION * MINUTES_PER_HOUR * INITIAL_HOUR

var time: float = 0.0
## Tracks last minute/tens/hour (depending on precision) to control emission rate
var last_time_interval: int = -1

func _ready() -> void:
	time = INGAME_TO_REAL_MINUTE_DURATION * MINUTES_PER_HOUR * INITIAL_HOUR
	## Connect/init other nodes related to day/night cycle
	#canvas_layer.visible = true
	#canvas_modulate.time_tick.connect(ui.set_daytime)
	#canvas_modulate.time_tick.connect(sound_machine.set_daytime)
	time_tick.connect(set_time_of_day_audio)

func _process(delta: float) -> void:
	time += delta * INGAME_TO_REAL_MINUTE_DURATION * INGAME_SPEED
	#var value = (sin(time - PI / 2.0) + 1.0) / 2.0
	_recalculate_time()

func _recalculate_time() -> void:
	var total_minutes = int(time / INGAME_TO_REAL_MINUTE_DURATION)
	@warning_ignore("integer_division")
	var day = int(total_minutes / MINUTES_PER_DAY)
	var current_day_minutes = total_minutes % MINUTES_PER_DAY
	@warning_ignore("integer_division")
	var hour = int(current_day_minutes / MINUTES_PER_HOUR)
	var minute = int(current_day_minutes % MINUTES_PER_HOUR)
	# Only emit a signal if the new time is more than the specified precision
	match precision:
		TIME_PRECISION.MINUTE:
			if last_time_interval == minute: return
			last_time_interval = minute
		TIME_PRECISION.TEN_MINUTE:
			minute -= (minute % 10)
			if last_time_interval == minute: return
			last_time_interval = minute
		TIME_PRECISION.HOUR:
			minute = 0
			if last_time_interval == hour: return
			last_time_interval = hour

	time_tick.emit(time, day, hour, minute)

## Audio stuff

## Hour that "night time" begins
@export var NIGHT_HOUR = 18
## Hour that "day time" begins
@export var DAY_HOUR = 5

## Short jingle to play when it becomes day
@export var day_start_jingle: AudioStream
## Short jingle to play when it becomes night
@export var night_start_jingle: AudioStream
## Soundscape to play in the background at all times while it is day
@export var day_soundscape: AudioStream
## Soundscape to play in the background at all times while it is night
@export var night_soundscape: AudioStream

func set_time_of_day_audio(_sec_since_start:float, _day: int, hour: int, minute: int) -> void:
	if night_soundscape and hour <= DAY_HOUR or hour >= NIGHT_HOUR:
		# TODO stop day soundscape
		# TODO only play sound when it's not already playing
		SoundManager.play_sound(night_soundscape)
	elif day_soundscape:
		# TODO stop night soundscape
		# TODO only play sound when it's not already playing
		SoundManager.play_sound(day_soundscape)
	if day_start_jingle and hour == DAY_HOUR and minute == 0:
		SoundManager.play_sound(day_start_jingle)
	elif night_start_jingle and hour == NIGHT_HOUR and minute == 0:
		SoundManager.play_sound(night_start_jingle)
