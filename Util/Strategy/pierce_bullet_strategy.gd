class_name PierceBulletStrategy
extends BaseBulletStrategy

const upgrade_text : String = "Piercing"
@export var extra_pierce := 1

func apply_upgrade(bullet: Bullet):
	bullet.stats.max_pierce += extra_pierce
