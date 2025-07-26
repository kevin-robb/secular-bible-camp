class_name DamageBulletStrategy
extends BaseBulletStrategy

const upgrade_text : String = "Damage"

func apply_upgrade(bullet: Bullet):
	bullet.stats.damage += 5.0
