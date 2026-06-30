extends CanvasModulate

## Gradient defining color overlay wrt time. White = let normal colors go through
@export var gradient_texture: GradientTexture1D


func _ready() -> void:
	TimeManager.time_tick.connect(update_color)


## Update the overlay color to reflect the current time of day
func update_color(_sec_since_start: float, _day: int, hour: int, minute: int) -> void:
	"""
	Color will be chosen by sampling a gradient in range [0, 1].
	The darkest color is value 0, and lightest is value 1.
	We want darkest at 0% and 100% through day, and 1 at 50% through day.
	To do this, we use hour+minute to find percent value of current day,
	and convert this to range [0, PI], allowing us to use sine, which gives
	the desired behavior at the endpoints and midpoint.
	"""
	var total_minutes_today: int = hour * TimeManager.MINUTES_PER_HOUR + minute
	var pct_through_day: float = float(total_minutes_today) / float(TimeManager.MINUTES_PER_DAY)
	var value: float = sin(pct_through_day * PI)
	self.color = gradient_texture.gradient.sample(value)
