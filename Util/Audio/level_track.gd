@tool
class_name LevelTrack
extends Resource
## An entry in LevelStats.tracks or BiomeStats.tracks: a track that can play there, and when

enum TimeOfDay { ANYTIME, DAWN, DAY, DUSK, NIGHT }
enum Weather { ANY, CLEAR, RAIN }

@export var track: AudioTrack
## When this can play (see TimeManager.get_time_of_day for the hours)
@export var time: TimeOfDay = TimeOfDay.ANYTIME
## Which weather this can play in. Levels that aren't outdoors always count as clear.
@export var weather: Weather = Weather.ANY


func matches(channel: AudioTrack.Channel, now: TimeOfDay, current_weather: Weather) -> bool:
	return (
		track != null and not track.file.is_empty() and track.channel == channel
		and time in [TimeOfDay.ANYTIME, now]
		and weather in [Weather.ANY, current_weather]
	)
