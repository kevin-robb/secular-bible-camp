class_name Attack

# Strictly a data class, used for passing attack information
# between hurtboxes and hitboxes

var damage := 10.0
var knockback := 0.0
## Whether this is a critical hit
var is_critical := false

func roll_crit(crit_chance: float, crit_damage_mult: float) -> void:
	is_critical = randf() < crit_chance
	if is_critical:
		damage *= crit_damage_mult
