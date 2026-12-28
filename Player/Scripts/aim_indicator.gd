class_name AimIndicator
extends Node2D
## Small arrowhead floating around the player, pointing where weapons would fire.
## Shown while the aim keys are held in keyboard-only mode, or always (on any input device)
## if GlobalSettings.always_show_aim_indicator is on.

@onready var player: Player = get_owner()


func _ready() -> void:
	visible = false
	UIStyle.ignore_lighting(self)
	DevSettings.current.changed.connect(queue_redraw)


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
	var half: Vector2 = DevSettings.current.aim_arrow_size / 2
	var distance: float = DevSettings.current.aim_arrow_distance
	var points := PackedVector2Array([
		Vector2(distance + half.x, 0),
		Vector2(distance - half.x, half.y),
		Vector2(distance - half.x * 0.4, 0), # notch in the back
		Vector2(distance - half.x, -half.y),
	])
	if half.x <= 0.0 or half.y <= 0.0:
		return # nothing to draw
	draw_colored_polygon(points, DevSettings.current.aim_arrow_color)
	points.append(points[0]) # close the outline
	draw_polyline(points, DevSettings.current.aim_arrow_outline_color, 1.0)
