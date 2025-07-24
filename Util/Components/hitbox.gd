class_name Hitbox 
extends Area2D
############################################################
# Hitbox component - used by entities to receive damage
# (e.g., from bullet, enemy contact)
############################################################

signal damaged(attack: Attack)

func _ready() -> void:
	damaged.connect(owner.on_damaged)

func damage(attack: Attack):
	damaged.emit(attack)
