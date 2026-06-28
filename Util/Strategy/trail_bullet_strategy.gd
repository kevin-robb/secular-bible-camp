class_name TrailBulletStrategy
extends BaseBulletStrategy

@export var upgrade_text : String = "Trail"

const TRAIL_SCENE : PackedScene = preload("res://Objects/Weapon/bullet_trail.tscn")

func apply_upgrade(bullet: Bullet) -> void:
	var spawned_particles : Node2D = TRAIL_SCENE.instantiate()
	spawned_particles.global_position = bullet.global_position
	bullet.add_child(spawned_particles)
