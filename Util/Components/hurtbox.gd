class_name Hurtbox
extends Area2D

signal hit_enemy

## flag to allow disabling this node for friendly enemies to not hurt the player
var disabled := false :
	set(val):
		disabled = val
		for c in get_children():
			c.set_deferred("disabled", val)

func _ready() -> void:
	area_entered.connect(on_area_entered)

func on_area_entered(area: Area2D):
	if disabled:
		return
	var valid := true
	if owner && owner is Bullet && owner.is_queued_for_deletion():
		valid = false
	
	if area is Hitbox && valid:
		var attack := Attack.new(owner.stats if "stats" in owner else null)
		#
		#if "stats" in owner:  # e.g., owner is Enemy, Bullet, etc
			#attack.damage = owner.stats.damage
			#attack.knockback = owner.stats.knockback
			#attack.roll_crit(owner.stats.crit_chance, owner.stats.crit_damage_mult)
		#else:
			#attack.damage = 1
		
		area.damage(attack)
		hit_enemy.emit()
