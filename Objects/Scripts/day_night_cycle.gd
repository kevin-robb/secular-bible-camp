extends CanvasModulate
## Gradient defining color overlay wrt time. White = let normal colors go through
@export var gradient_texture:GradientTexture1D

func _ready() -> void:
	TimeManager.time_tick.connect(update_color)

func update_color(sec_since_start: float, _day:int, _hour:int, _minute:int) -> void:
	var value = (sin(sec_since_start - PI / 2.0) + 1.0) / 2.0
	self.color = gradient_texture.gradient.sample(value)
