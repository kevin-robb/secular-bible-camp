## Autoload class to manage game time, day-night cycle, weather, UI, and sounds
extends Node

## Signal that will be emitted when there is a new time
signal time_tick(sec_since_start: float, day: int, hour: int, minute: int)
## Signal emitted when it becomes daytime
signal day_start()
## Signal emitted when it becomes nighttime
signal night_start()

## Possible time intervals to use for emission frequency (see DevSettings.clock_precision)
enum TIME_PRECISION { MINUTE, TEN_MINUTE, HOUR }

## Constant time conversion values for convenience
const SECONDS_PER_MINUTE: int = 60
const MINUTES_PER_HOUR: int = 60
const HOURS_PER_DAY: int = 24
const MINUTES_PER_DAY: int = MINUTES_PER_HOUR * HOURS_PER_DAY
const SECONDS_PER_HOUR: int = SECONDS_PER_MINUTE * MINUTES_PER_HOUR
const SECONDS_PER_DAY: int = SECONDS_PER_MINUTE * MINUTES_PER_HOUR * HOURS_PER_DAY
const DAY_PER_SECONDS: float = 1.0 / SECONDS_PER_DAY
const MINUTES_PER_SECOND: float = 1.0 / SECONDS_PER_MINUTE

## Ingame-real timescale, reconfigured to an easier-to-use form
var INGAME_SECONDS_PER_REAL_SECOND: float = 0
## DevSettings.day_length that was applied last
var _day_length: int

## Types of weather states
enum WEATHER_STATE { CLEAR, RAIN }
## Signal emitted when the weather changes
signal weather_change(state: WEATHER_STATE)
## Current weather state
var current_weather_state: WEATHER_STATE = WEATHER_STATE.CLEAR:
	set(ws):
		current_weather_state = ws
		weather_change.emit(ws)

## Time since game start, in real seconds
var real_seconds_since_game_start: float = 0.0
## Current ingame time, expressed as ingame seconds since 00:00:00 on day 1
var ingame_time_seconds: float
## Tracks last minute/tens/hour (depending on clock_precision) to control emission rate
var last_time_interval: int = -1

## NOTE to get time since game start, can do this:
#var start_time = Time.get_ticks_msec()
## Later in your code:
#var elapsed_seconds = (Time.get_ticks_msec() - start_time) / 1000.0


## Set initial time and connect required signals
func _ready() -> void:
	day_start.connect(on_daytime_start)
	night_start.connect(on_nighttime_start)
	_day_length = DevSettings.current.day_length
	DevSettings.current.changed.connect(_on_dev_settings_changed)


## Apply a new day length right away. (Only if that's what changed, to keep a speed set with the console.)
func _on_dev_settings_changed() -> void:
	if DevSettings.current.day_length != _day_length:
		_day_length = DevSettings.current.day_length
		set_game_timescale(float(SECONDS_PER_DAY) / float(_day_length))


## Set the game time to a specific HH:MM:SS
func set_game_time(hour: int, minute: int = 0, second: int = 0) -> void:
	ingame_time_seconds = hour * SECONDS_PER_HOUR + minute * SECONDS_PER_MINUTE + second
	last_time_interval = -1 # always tick, even if it's the same minute of another hour
	# begin the background audio track for the initial day/night state
	if is_nighttime(DevSettings.current.start_hour):
		on_nighttime_start()
	else:
		on_daytime_start()
	Console.print_line("Game time set to %s:%s:%s" % [hour, minute, second])


## Set the timescale for the ingame day-night cycle
func set_game_timescale(timescale: float) -> void:
	INGAME_SECONDS_PER_REAL_SECOND = timescale
	Console.print_line("Set game speed to %s" % INGAME_SECONDS_PER_REAL_SECOND)


## Function called when game starts
func start_game_time() -> void:
	real_seconds_since_game_start = 0.0
	set_game_time(DevSettings.current.start_hour)
	set_game_timescale(float(SECONDS_PER_DAY) / float(DevSettings.current.day_length))


## Advance time, called regularly
## @param delta - Time since last call, in real-life seconds
func _process(delta: float) -> void:
	real_seconds_since_game_start += delta
	ingame_time_seconds += delta * INGAME_SECONDS_PER_REAL_SECOND
	_recalculate_time()


## Call a time_tick listener with the current time, so it doesn't have to wait for the next tick
func emit_time_to(listener: Callable) -> void:
	@warning_ignore("integer_division")
	var minutes: int = int(ingame_time_seconds) / SECONDS_PER_MINUTE
	@warning_ignore("integer_division")
	listener.call(ingame_time_seconds, minutes / MINUTES_PER_DAY, minutes % MINUTES_PER_DAY / MINUTES_PER_HOUR, minutes % MINUTES_PER_HOUR)


## Based on current in-game time, check for transitions and emit signals if needed
func _recalculate_time() -> void:
	var total_minutes: int = int(ingame_time_seconds * MINUTES_PER_SECOND)
	@warning_ignore("integer_division")
	var day: int = int(total_minutes / MINUTES_PER_DAY)
	var current_day_minutes: int = total_minutes % MINUTES_PER_DAY
	@warning_ignore("integer_division")
	var hour: int = int(current_day_minutes / MINUTES_PER_HOUR)
	var minute: int = int(current_day_minutes % MINUTES_PER_HOUR)
	# Only emit a signal if the new time is more than the specified clock_precision
	match DevSettings.current.clock_precision:
		TIME_PRECISION.MINUTE:
			if last_time_interval == minute:
				return
			last_time_interval = minute
		TIME_PRECISION.TEN_MINUTE:
			minute -= (minute % 10)
			if last_time_interval == minute:
				return
			last_time_interval = minute
		TIME_PRECISION.HOUR:
			minute = 0
			if last_time_interval == hour:
				return
			last_time_interval = hour

	time_tick.emit(ingame_time_seconds, day, hour, minute)
	if hour == DevSettings.current.day_hour and minute == 0:
		day_start.emit()
	elif hour == DevSettings.current.night_hour and minute == 0:
		night_start.emit()


## Get whether a particular hour is considered nighttime (true) or daytime (false)
## @param hour - Hour to check, in 24hr format
func is_nighttime(hour: int) -> bool:
	assert(hour >= 0 and hour < HOURS_PER_DAY)
	return hour <= DevSettings.current.day_hour or hour >= DevSettings.current.night_hour


## Check whether the weather should change. Called on transitions between night/day.
func check_weather_change(_going_to_day: bool) -> WEATHER_STATE:
	current_weather_state = WEATHER_STATE.RAIN if randf() < DevSettings.current.rain_chance else WEATHER_STATE.CLEAR
	return current_weather_state


## Current in-game hour (24hr format)
func get_current_hour() -> int:
	@warning_ignore("integer_division")
	return (int(ingame_time_seconds) % SECONDS_PER_DAY) / SECONDS_PER_HOUR


## Which part of the day it is. Dawn starts at DevSettings.day_hour and dusk at night_hour.
func get_time_of_day() -> LevelTrack.TimeOfDay:
	var hour: int = get_current_hour()
	if hour < DevSettings.current.day_hour or hour >= DevSettings.current.night_hour + DevSettings.current.dusk_length:
		return LevelTrack.TimeOfDay.NIGHT
	if hour >= DevSettings.current.night_hour:
		return LevelTrack.TimeOfDay.DUSK
	return LevelTrack.TimeOfDay.DAWN if hour < DevSettings.current.day_hour + DevSettings.current.dawn_length else LevelTrack.TimeOfDay.DAY


## Do stuff when it becomes daytime
func on_daytime_start() -> void:
	check_weather_change(true)


## Do stuff when it becomes nighttime
func on_nighttime_start() -> void:
	check_weather_change(false)

####### Bullet time stuff that doesn't seem to actually work #######
#var bullet_time_active : bool = false
#var bullet_time_scale : float = 0.01
#func _process(_delta) -> void:
#if Input.is_action_just_pressed("bullet_time"):
#bullet_time_active = not bullet_time_active
#Engine.time_scale = bullet_time_scale if bullet_time_active else 1.0
#AudioServer.playback_speed_scale = 2.0 - Engine.time_scale


## DEV function to set a specific time
func console_set_time(hour_param: String, minute_param: String, second_param: String) -> void:
	# Check help
	if hour_param in ["", "l", "list", "h", "help"]:
		Console.print_line("Usage: time {hour} [minute] [second]")
		Console.print_line("where {hour} ∈ [0,24], [minute] ∈ [0,60], and [second] ∈ [0,60]")
		# TODO support semantic inputs like day, dawn, dusk, night, midnight
		return
	if not minute_param:
		minute_param = "0"
	if not second_param:
		second_param = "0"
	if not hour_param.is_valid_int() or hour_param.to_int() < 0 or hour_param.to_int() > 24:
		Console.print_error("Invalid {hour} argument %s" % [hour_param])
		return
	if not minute_param.is_valid_int() or minute_param.to_int() < 0 or minute_param.to_int() > 60:
		Console.print_error("Invalid [minute] argument %s" % [minute_param])
		return
	if not second_param.is_valid_int() or second_param.to_int() < 0 or second_param.to_int() > 60:
		Console.print_error("Invalid [second] argument %s" % [second_param])
		return
	TimeManager.set_game_time(hour_param.to_int(), minute_param.to_int(), second_param.to_int())


## DEV function to set speed of ingame day-night cycle
func console_set_timescale(timescale_param: String) -> void:
	# Check help
	if timescale_param in ["", "l", "list", "h", "help"]:
		Console.print_line("Usage: timescale {scale}")
		Console.print_line("where {scale} ≥ 0 is how much faster the game's day-night cycle progresses")
		Console.print_line("  than realtime (Current scale = %s)" % INGAME_SECONDS_PER_REAL_SECOND)
		return
	if not timescale_param.is_valid_float() or timescale_param.to_float() < 0:
		Console.print_error("Invalid {scale} argument %s" % [timescale_param])
		return
	TimeManager.set_game_timescale(timescale_param.to_float())


## DEV function to set the weather
func console_set_weather(weather_param: String) -> void:
	match weather_param.to_lower():
		"clear":
			current_weather_state = WEATHER_STATE.CLEAR
		"rain":
			current_weather_state = WEATHER_STATE.RAIN
		_:
			Console.print_line("Usage: weather {clear|rain}")
			return
	Console.print_line("Weather set to %s" % weather_param)
