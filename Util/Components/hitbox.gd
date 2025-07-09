class_name Hitbox 
extends Area2D

############################################################
# Hitbox component - this gets hit by the bullet's hurtbox.
# Used by enemies and player; can be referenced by
# health components to receive damage
############################################################


signal damaged(attack: Attack)


func damage(attack: Attack):
	damaged.emit(attack)
