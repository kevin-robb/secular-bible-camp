class_name DayNightCycle
extends CanvasModulate

## Group containing the active level's overlay
const GROUP: StringName = &"day_night_cycle"

## Gradient defining color overlay wrt time. White = let normal colors go through
@export var gradient_texture: GradientTexture1D
## Always use the darkest (midnight) color instead of following the time of day, e.g. underground
@export var always_night: bool = false
## Pitch black at all times (see LevelStats.darkness); takes priority over always_night
@export var darkness: bool = false
## Whether to update the color following day/night gradient as time progresses;
## disable to instead set the color manually or externally
var update_color_with_time: bool = true


func _ready() -> void:
	add_to_group(GROUP)
	TimeManager.time_tick.connect(update_color)
	# We want the overlay to change to red when the Player aggroes enemies;
	# this can be accomplished by adding this node to each desired aggro group,
	# so its functions will be called when the group is aggroed.
	add_to_group("Chickens")


## Reset the node to its default state
func reset() -> void:
	visible = true
	if darkness:
		set_overlay_color(Color.BLACK)
	elif always_night:
		set_overlay_color(gradient_texture.gradient.sample(0.0))
	else:
		update_color_with_time = true
		_update_to_current_time() # rather than waiting for the clock to change


func _update_to_current_time() -> void:
	TimeManager.emit_time_to(update_color)


## Update the overlay color to reflect the current time of day
func update_color(_sec_since_start: float, _day: int, hour: int, minute: int) -> void:
	if not update_color_with_time:
		return
	# Color will be chosen by sampling a gradient in range [0, 1].
	# The darkest color is value 0, and lightest is value 1.
	# We want darkest at 0% and 100% through day, and 1 at 50% through day.
	# To do this, we use hour+minute to find percent value of current day,
	# and convert this to range [0, PI], allowing us to use sine, which gives
	# the desired behavior at the endpoints and midpoint.
	var total_minutes_today: int = hour * TimeManager.MINUTES_PER_HOUR + minute
	var pct_through_day: float = float(total_minutes_today) / float(TimeManager.MINUTES_PER_DAY)
	var value: float = sin(pct_through_day * PI)
	self.color = gradient_texture.gradient.sample(value)


## Overwrite the color with a specific one, and disable the auto day/night cycle coloring
func set_overlay_color(col: Color) -> void:
	update_color_with_time = false # disable auto-color-updates
	self.color = col


## On enemy group(s) aggro, tint red
func enable_aggro(_aggressor_position: Vector2) -> void:
	Console.print_line("Day/Night Cycle node received enable_aggro call")
	if darkness:
		return # a red tint would light the level up
	set_overlay_color(Color.FIREBRICK)
	## TODO show a message like "shouldnt have done that..." or "rip and tear"
