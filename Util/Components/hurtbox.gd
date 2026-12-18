class_name Hurtbox
extends Area2D

signal hit_enemy

## flag to allow disabling this node for friendly enemies to not hurt the player
var disabled: bool = false:
	set(val):
		disabled = val
		for c in get_children():
			c.set_deferred("disabled", val)
## If >= 0, replaces the damage / knockback taken from owner.stats (e.g. an entity's melee attack
## hurtbox uses EntityStats.melee_attack_damage instead of its contact damage)
var damage_override: float = -1.0
var knockback_override: float = -1.0
## Whether hits from this hurtbox ignore the target's invincibility (see Attack.ignores_invincibility)
var ignores_invincibility: bool = false


func _ready() -> void:
	area_entered.connect(on_area_entered)


## When this Hurtbox enters a Hitbox, this is called and triggers the attack (or whatever)
func on_area_entered(area: Area2D) -> void:
	if disabled:
		return
	var valid: bool = true
	if owner && owner is Bullet && owner.is_queued_for_deletion():
		valid = false

	if area is Hitbox && valid:
		# check if this is a bullet hitting something and it doesn't have the right attribute
		var attack: Attack = Attack.new(owner.stats if "stats" in owner else null)
		if damage_override >= 0.0:
			attack.damage = damage_override * (owner.stats.crit_damage_mult if attack.is_critical else 1.0)
		if knockback_override >= 0.0:
			attack.knockback = knockback_override
		attack.ignores_invincibility = ignores_invincibility
		if area.owner is Entity and owner is Bullet:
			if area.owner.stats.category == EntityStats.CATEGORY.INDESTRUCTABLE:
				attack.weapon_breaks = true
			elif area.owner.stats.category == EntityStats.CATEGORY.TREE and WeaponStats.BULLET_ATTRIBUTE.CAN_BREAK_TREES not in owner.stats.attributes:
				# TODO only make specifically the axe weapon work, instead of all weapons if player has the attribute upgrade
				attack.weapon_breaks = true
				attack.damage = 1
		area.damage(attack)
		hit_enemy.emit(attack)
