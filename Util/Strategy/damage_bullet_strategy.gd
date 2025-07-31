class_name DamageBulletStrategy
extends BaseBulletStrategy

const upgrade_text : String = "Damage"
@export var extra_damage: float = 5.0

func apply_upgrade(bullet: Bullet):
	bullet.stats.damage += extra_damage
