extends Camera2D
## Follows the player, leaning toward the mouse. Always lands exactly on a pixel of the screen, or things in the world would
## each be rounded to the pixels differently, and seem to wobble as the camera moves.
##
## It isn't moved along with the player (top_level), so that it can do this rounding every frame, after the physics
## interpolation.

## Distance from the player to where the camera looks
var _lean: Vector2 = Vector2.ZERO
## Player position in the last two physics steps, to work out where they're drawn in between those
var _previous_position: Vector2
var _current_position: Vector2

@onready var player: Player = get_owner()
@onready var rain: GPUParticles2D = $Rain


func _ready() -> void:
	TimeManager.weather_change.connect(on_weather_change)
	# rain only shows in outdoor levels, so re-check when the level changes
	var main_game: MainGame = get_tree().get_first_node_in_group(MainGame.GROUP)
	if main_game:
		main_game.level_changed.connect(_on_level_changed)
	# Set initial state, which was set before signal could be connected.
	on_weather_change(TimeManager.current_weather_state)
	snap_to_player()


## Runs after the player has moved, since it's a child
func _physics_process(_delta: float) -> void:
	_previous_position = _current_position
	_current_position = player.global_position


func _process(delta: float) -> void:
	var from_center: Vector2 = (get_viewport().get_mouse_position() - get_viewport_rect().size / 2.0) / zoom
	# the setting is how far to move in 1/240 s
	var weight: float = 1.0 - pow(1.0 - DevSettings.current.camera_follow_speed, delta * 240.0)
	_lean = _lean.lerp(from_center * DevSettings.current.camera_follow_mouse, weight)
	_update_position()


## Go straight to the player, e.g. after they were moved somewhere else
func snap_to_player() -> void:
	_previous_position = player.global_position
	_current_position = player.global_position
	_update_position()


func _update_position() -> void:
	var player_position: Vector2 = _previous_position.lerp(_current_position, Engine.get_physics_interpolation_fraction())
	# round these separately, so the player also stays on the same pixel of the screen while walking
	var pixel: Vector2 = Vector2.ONE / zoom
	global_position = player_position.snapped(pixel) + (_lean + CameraShake.get_offset()).snapped(pixel)


func on_weather_change(state: TimeManager.WEATHER_STATE) -> void:
	rain.emitting = state == TimeManager.WEATHER_STATE.RAIN and Level.is_outdoors(get_tree())


func _on_level_changed(_level: Level) -> void:
	on_weather_change(TimeManager.current_weather_state)
