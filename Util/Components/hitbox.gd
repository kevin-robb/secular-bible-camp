extends Area2D

## Hitbox component - used by entities to receive damage
## (e.g., from bullet, enemy contact)
class_name Hitbox

## Emitted to forward the damage() from Hurtbox -> this Hitbox -> owner's HealthComponent
signal damaged(attack: Attack)


func _ready() -> void:
	if "on_damaged" in owner:
		damaged.connect(owner.on_damaged)


## Called by Hurtbox when it collides with this Hitbox
func damage(attack: Attack) -> void:
	damaged.emit(attack)
