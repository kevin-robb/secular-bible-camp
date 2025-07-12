class_name Hurtbox
extends Area2D

signal hit_enemy

var bullet : Bullet  # if this hurtbox belongs to a bullet, that bullet is here
var enemy : Enemy  # if this hurtbox belongs to an enemy, that enemy is here

## flag to allow disabling this node for friendly enemies to not hurt the player
var disabled := false :
	set(val):
		disabled = val
		for c in get_children():
			c.set_deferred("disabled", val)

func _ready() -> void:
	if owner is Bullet:
		bullet = owner
	elif owner is Enemy:
		enemy = owner
	
	area_entered.connect(on_area_entered)


func on_area_entered(area: Area2D):
	if disabled:
		return
	var valid := true
	if bullet && bullet.is_queued_for_deletion():
		valid = false
	
	if area is Hitbox && valid:
		var attack := Attack.new()
		
		if bullet:
			attack.damage = bullet.damage
			attack.knockback = bullet.knockback_force
		elif enemy:
			attack.damage = enemy.stats.contact_damage
			attack.knockback = enemy.stats.knockback
		else:
			attack.damage = 1
		
		area.damage(attack)
		
		hit_enemy.emit()
