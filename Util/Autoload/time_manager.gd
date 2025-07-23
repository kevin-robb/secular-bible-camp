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

## Types of weather states
enum WEATHER_STATE {CLEAR, RAIN}
## Signal emitted when the weather changes
signal weather_change(state: WEATHER_STATE)
## Current weather state
var current_weather_state: WEATHER_STATE = WEATHER_STATE.CLEAR:
	set(ws):
		current_weather_state = ws
		weather_change.emit(ws)

## Hour that "night time" begins (24hr format)
@export var NIGHT_HOUR: int = 18
## Hour that "day time" begins (24hr format)
@export var DAY_HOUR: int = 5

## Every real-life second equals this many in-game minutes
@export var INGAME_SPEED = 20 # 2.0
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
	# begin the background audio track for the initial day/night state
	if is_nighttime(INITIAL_HOUR):
		on_nighttime_start()
	else:
		on_daytime_start()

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
var day_start_jingle: AudioStream
## Short jingle to play when it becomes night
var night_start_jingle: AudioStream
## Soundscape to play in the background at all times while it is day
var day_soundscape: AudioStream
## Soundscape to play in the background at all times while it is night
var night_soundscape: AudioStream
## When it's raining, a soundscape will be randomly chosen from this list.
var rain_soundscapes: Array[AudioStream] = [
	preload("res://Sound/Background/rain-01.mp3"),
	preload("res://Sound/Background/rain-02.mp3"),
	preload("res://Sound/Background/rain-03.mp3"),
	preload("res://Sound/Background/rain-06.mp3"),
	preload("res://Sound/Background/rain-07.mp3"),
]

## Chance to rain on transition between day/night
@export var chance_to_rain := 0.5

## Get whether a particular hour is considered nighttime (true) or daytime (false)
func is_nighttime(hour: int) -> bool:
	return hour <= DAY_HOUR or hour >= NIGHT_HOUR

## Check whether the weather should change. Called on transitions between night/day.
func check_weather_change(going_to_day: bool) -> WEATHER_STATE:
	SoundManager.stop_background_channel(0)
	if randf() < chance_to_rain:
		current_weather_state = WEATHER_STATE.RAIN
		if rain_soundscapes and rain_soundscapes.size() > 0:
			SoundManager.play_background_sound(0, rain_soundscapes.pick_random(), 0.1)
	else:
		current_weather_state = WEATHER_STATE.CLEAR
		if going_to_day and day_soundscape:
			SoundManager.play_background_sound(0, day_soundscape)
		elif not going_to_day and night_soundscape:
			SoundManager.play_background_sound(0, night_soundscape)
	return WEATHER_STATE.CLEAR

## Do stuff when it becomes daytime
func on_daytime_start():
	if day_start_jingle:
		SoundManager.play_sound(day_start_jingle)
	# Check if weather should change, and switch background soundscape appropriately.
	check_weather_change(true)

## Do stuff when it becomes nighttime
func on_nighttime_start():
	if night_start_jingle:
		SoundManager.play_sound(night_start_jingle)
	# Check if weather should change, and switch background soundscape appropriately.
	check_weather_change(false)


####### Bullet time stuff that doesn't seem to actually work #######
#var bullet_time_active := false
#var bullet_time_scale := 0.01
#func _process(_delta) -> void:
	#if Input.is_action_just_pressed("bullet_time"):
		#bullet_time_active = not bullet_time_active
		#Engine.time_scale = bullet_time_scale if bullet_time_active else 1.0
		#AudioServer.playback_speed_scale = 2.0 - Engine.time_scale
