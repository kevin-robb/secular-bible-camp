extends Camera2D

## How far the camera should follow the cursor
@export var sensitivity: float = 0.1
## Where the mouse cursor is currently
var aim_position: Vector2 = Vector2(1, 0)

@onready var rain: GPUParticles2D = $Rain


func _ready() -> void:
	TimeManager.weather_change.connect(on_weather_change)
	# Set initial state, which was set before signal could be connected.
	rain.emitting = TimeManager.current_weather_state == TimeManager.WEATHER_STATE.RAIN


func _physics_process(_delta: float) -> void:
	aim_position = get_global_mouse_position()
	apply_movement()
	offset = CameraShake.get_offset()


func apply_movement() -> void:
	var target_position: Vector2 = aim_position * sensitivity
	position = position.lerp(target_position, 0.25)


func on_weather_change(state: TimeManager.WEATHER_STATE) -> void:
	match state:
		TimeManager.WEATHER_STATE.CLEAR:
			rain.emitting = false
		TimeManager.WEATHER_STATE.RAIN:
			rain.emitting = true
