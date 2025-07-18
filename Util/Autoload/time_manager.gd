## Autoload class to manage game time, day-night cycle, UI, and sounds
extends Node

## Time intervals to send signals & update things
enum TIME_PRECISION {MINUTE, TEN_MINUTE, HOUR}
@export var precision: TIME_PRECISION = TIME_PRECISION.MINUTE

const MINUTES_PER_DAY: int = 1440
const MINUTES_PER_HOUR: int = 60
const INGAME_TO_REAL_MINUTE_DURATION: float = (2 * PI) / MINUTES_PER_DAY

## Signal that will be emitted when there is a new time
signal time_tick(sec_since_start:float, day:int, hour:int, minute:int)
## Signal emitted when it becomes daytime
signal day_start()
## Signal emitted when it becomes nighttime
signal night_start()

## Hour that "night time" begins (24hr format)
@export var NIGHT_HOUR: int = 18
## Hour that "day time" begins (24hr format)
@export var DAY_HOUR: int = 5

## Every real-life second equals this many in-game minutes
@export var INGAME_SPEED = 2.0
## Hour the game starts at (24hr format)
@export var INITIAL_HOUR = 12:
	set(h):
		INITIAL_HOUR = h
		time = INGAME_TO_REAL_MINUTE_DURATION * MINUTES_PER_HOUR * INITIAL_HOUR

var time: float = 0.0
## Tracks last minute/tens/hour (depending on precision) to control emission rate
var last_time_interval: int = -1

func _ready() -> void:
	time = INGAME_TO_REAL_MINUTE_DURATION * MINUTES_PER_HOUR * INITIAL_HOUR
	day_start.connect(on_daytime_start)
	night_start.connect(on_nighttime_start)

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
	if hour == DAY_HOUR and minute == 0:
		day_start.emit()
	elif hour == NIGHT_HOUR and minute == 0:
		night_start.emit()


## Short jingle to play when it becomes day
@export var day_start_jingle: AudioStream
## Short jingle to play when it becomes night
@export var night_start_jingle: AudioStream
## Soundscape to play in the background at all times while it is day
@export var day_soundscape: AudioStream
## Soundscape to play in the background at all times while it is night
@export var night_soundscape: AudioStream

## Get whether a particular hour is considered nighttime (true) or daytime (false)
func is_nighttime(hour: int) -> bool:
	return hour <= DAY_HOUR or hour >= NIGHT_HOUR

## Do stuff when it becomes daytime
func on_daytime_start():
	if day_start_jingle:
		SoundManager.play_sound(day_start_jingle)
	# TODO start looping day soundscape, stopping night soundscape
	if day_soundscape:
		SoundManager.play_sound(day_soundscape)

## Do stuff when it becomes nighttime
func on_nighttime_start():
	if night_start_jingle:
		SoundManager.play_sound(night_start_jingle)
	# TODO start looping night soundscape, stopping day soundscape
	if night_soundscape:
		SoundManager.play_sound(night_soundscape)
