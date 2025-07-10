class_name Hitbox 
extends Area2D

############################################################
# Hitbox component - this gets hit by the bullet's hurtbox.
# Used by enemies and player; can be referenced by
# health components to receive damage
############################################################

## Flag to disable damage for friendly 'enemy'
## TODO probably better to just disconnect the signal or queue_free the whole HitBox node, idk
var disabled: bool = false

signal damaged(attack: Attack)


func damage(attack: Attack):
	if disabled:
		return
	damaged.emit(attack)
