extends Camera2D

## How far the camera should follow the cursor
@export var sensitivity := 0.1
## Where the mouse cursor is currently
var aim_position : Vector2 = Vector2(1, 0)

func _physics_process(_delta: float) -> void:
	aim_position = get_global_mouse_position()
	apply_movement()
	offset = CameraShake.get_offset()

func apply_movement():
	var target_position = aim_position * sensitivity
	position = position.lerp(target_position, 0.25)
