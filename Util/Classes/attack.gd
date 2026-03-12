class_name Attack

# Strictly a data class, used for passing attack information
# between hurtboxes and hitboxes

var damage: float = 10.0
var knockback : float = 0.0
## Whether this is a critical hit
var is_critical : bool = false

## Whether this weapon (e.g., bullet) should break on applying the attack
var weapon_breaks : bool = false

func roll_crit(crit_chance: float, crit_damage_mult: float) -> void:
	is_critical = randf() < crit_chance
	if is_critical:
		damage *= crit_damage_mult

## Initialize from owner.stats, where stats can be of several possible types
func _init(stats: Resource) -> void:
	if not stats or stats == null:
		damage = 1.0  # default
	elif stats is EnemyStats or stats is WeaponStats:
		damage = stats.damage
		knockback = stats.knockback
		roll_crit(stats.crit_chance, stats.crit_damage_mult)
	elif stats is ObjectStats or stats is AoEStats:
		damage = stats.damage
		knockback = stats.knockback
	else:
		assert(false, "Unknown stats type in Attack._init()")
