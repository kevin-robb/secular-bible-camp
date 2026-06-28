class_name SpeedBulletStrategy
extends BaseBulletStrategy

const upgrade_text : String = "Speed"

@export var speed_increase : float = 50.0


func apply_upgrade(bullet: Bullet) -> void:
	bullet.stats.speed += speed_increase
