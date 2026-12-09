extends Camera2D

## How far the camera should follow the cursor
@export var sensitivity: float = 0.1
## Where the mouse cursor is currently
var aim_position: Vector2 = Vector2(1, 0)

@onready var rain: GPUParticles2D = $Rain


func _ready() -> void:
	TimeManager.weather_change.connect(on_weather_change)
	# rain only shows in outdoor levels, so re-check when the level changes
	var main_game: MainGame = get_tree().get_first_node_in_group(MainGame.GROUP)
	if main_game:
		main_game.level_changed.connect(_on_level_changed)
	# Set initial state, which was set before signal could be connected.
	on_weather_change(TimeManager.current_weather_state)


func _physics_process(_delta: float) -> void:
	aim_position = get_global_mouse_position()
	apply_movement()
	offset = CameraShake.get_offset()


func apply_movement() -> void:
	var target_position: Vector2 = aim_position * sensitivity
	position = position.lerp(target_position, 0.25)


func on_weather_change(state: TimeManager.WEATHER_STATE) -> void:
	rain.emitting = state == TimeManager.WEATHER_STATE.RAIN and Level.is_outdoors(get_tree())


func _on_level_changed(_level: Level) -> void:
	on_weather_change(TimeManager.current_weather_state)
