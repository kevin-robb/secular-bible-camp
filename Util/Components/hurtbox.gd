class_name Hurtbox
extends Area2D

signal hit_enemy

## flag to allow disabling this node for friendly enemies to not hurt the player
var disabled : bool = false :
	set(val):
		disabled = val
		for c in get_children():
			c.set_deferred("disabled", val)

func _ready() -> void:
	area_entered.connect(on_area_entered)

## When this Hurtbox enters a Hitbox, this is called and triggers the attack (or whatever)
func on_area_entered(area: Area2D) -> void:
	if disabled:
		return
	var valid : bool = true
	if owner && owner is Bullet && owner.is_queued_for_deletion():
		valid = false
	
	if area is Hitbox && valid:
		# check if this is a bullet hitting something and it doesn't have the right attribute
		var attack : Attack = Attack.new(owner.stats if "stats" in owner else null)
		if area.owner is BreakableObject and owner is Bullet:
			if area.owner.stats.category == ObjectStats.OBJECT_CATEGORY.INDESTRUCTABLE:
				attack.weapon_breaks = true
			elif area.owner.stats.category == ObjectStats.OBJECT_CATEGORY.TREE and WeaponStats.BULLET_ATTRIBUTE.CAN_BREAK_TREES not in owner.stats.attributes:
				# TODO only make specifically the axe weapon work, instead of all weapons if player has the attribute upgrade
				attack.weapon_breaks = true
				attack.damage = 1
		area.damage(attack)
		hit_enemy.emit(attack)
