class_name PierceBulletStrategy
extends BaseBulletStrategy

const upgrade_text : String = "Piercing"
@export var extra_pierce : int = 1
@export var color: Color

func apply_upgrade(bullet: Bullet) -> void:
	bullet.stats.max_pierce += extra_pierce
	# make bullets orange
	if color:
		bullet.overlay_color = color
