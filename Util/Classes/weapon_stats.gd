class_name WeaponStats
extends Resource

@export var display_name: String

@export_group("Attack")
@export_range(0, 5) var firing_cooldown := 0.5
@export var speed := 200.0
@export var damage := 5.0
@export var max_pierce := 1
@export var knockback_force := 1.0
## Random variation, in degrees
@export var inaccuracy : float = 10.0

@export var camera_shake_amount : float = 15.0

## Flat dampening coefficient. Only takes effect when speed is very low
@export var dampening : float = 50.0
## Scaled dampening coefficient. Closer to 0 = bullet persists longer / goes farther before speed is damped to 0
@export var dampening_ratio : float = 0.05
## Max lifetime of a bullet, in seconds
@export var lifetime : float = 1.0
