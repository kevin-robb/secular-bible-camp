class_name PierceBulletStrategy
extends BaseBulletStrategy


func apply_upgrade(bullet: Bullet):
	bullet.stats.max_pierce += 1
