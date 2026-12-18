class_name Attack

# Strictly a data class, used for passing attack information
# between hurtboxes and hitboxes

var damage: float = 10.0
var knockback: float = 0.0
## Whether this is a critical hit
var is_critical: bool = false

## Whether this weapon (e.g., bullet) should break on applying the attack
var weapon_breaks: bool = false
## Whether this hit lands even during the target's invincibility (e.g. the second hit of an enemy's
## double-hit melee swing, which would otherwise be blocked by the i-frames from the first)
var ignores_invincibility: bool = false


func roll_crit(crit_chance: float, crit_damage_mult: float) -> void:
	is_critical = randf() < crit_chance
	if is_critical:
		damage *= crit_damage_mult


## Initialize from owner.stats, where stats can be of several possible types
func _init(stats: Resource) -> void:
	if not stats or stats == null:
		damage = 1.0 # default
	elif stats is EntityStats or stats is WeaponStats:
		damage = stats.damage
		knockback = stats.knockback
		roll_crit(stats.crit_chance, stats.crit_damage_mult)
	elif stats is AoEStats:
		damage = stats.damage
		knockback = stats.knockback
	else:
		assert(false, "Unknown stats type in Attack._init()")
