class_name AimIndicator
extends Node2D
## Small arrowhead floating around the player, pointing where weapons would fire.
## Shown while the aim keys are held in keyboard-only mode, or always (on any input device)
## if GlobalSettings.always_show_aim_indicator is on.

## Distance from the player's center to the middle of the arrowhead
@export var distance: float = 22.0
## Length and width of the arrowhead
@export var size: Vector2 = Vector2(6, 7)
@export var color: Color = Color(1, 1, 1, 0.85)
@export var outline_color: Color = Color(0, 0, 0, 0.6)

@onready var player: Player = get_owner()


func _ready() -> void:
	visible = false
	UIStyle.ignore_lighting(self)


## In step with the player's aim, which updates just before this
func _physics_process(_delta: float) -> void:
	visible = _should_show()
	if visible:
		var to_mouse: bool = InputManager.active_device == InputManager.Device.KEYBOARD_AND_MOUSE
		rotation = player.get_aim_angle(to_mouse)


func _should_show() -> bool:
	if not player.alive:
		return false
	if GlobalSettings.always_show_aim_indicator:
		return true
	return InputManager.active_device == InputManager.Device.KEYBOARD_ONLY and Player.get_aim_input() != Vector2.ZERO


## Drawn pointing right; the node's rotation does the aiming
func _draw() -> void:
	var half: Vector2 = size / 2
	var points := PackedVector2Array([
		Vector2(distance + half.x, 0),
		Vector2(distance - half.x, half.y),
		Vector2(distance - half.x * 0.4, 0), # notch in the back
		Vector2(distance - half.x, -half.y),
	])
	draw_colored_polygon(points, color)
	points.append(points[0]) # close the outline
	draw_polyline(points, outline_color, 1.0)
