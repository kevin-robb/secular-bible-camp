class_name PierceBulletStrategy
extends BaseBulletStrategy

const upgrade_text : String = "Piercing"

func apply_upgrade(bullet: Bullet):
	bullet.stats.max_pierce += 1
