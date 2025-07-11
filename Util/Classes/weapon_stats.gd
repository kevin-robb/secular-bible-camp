class_name WeaponStats
extends Resource


@export_range(0, 5) var firing_cooldown := 0.5

@export_group("Attack")
@export var speed := 200.0
@export var damage := 5.0
@export var max_pierce := 1
@export var knockback_force := 1.0

## Random variation, in degrees
@export var inaccuracy : float = 10.0
