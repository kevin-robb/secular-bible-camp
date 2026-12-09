class_name TrailBulletStrategy
extends BaseBulletStrategy

@export var upgrade_text: String = "Trail"

## Loaded on first use (not preload()ed): upgrade resources are loaded with the Items autoload at launch
const TRAIL_SCENE_PATH: String = "res://Objects/Weapon/bullet_trail.tscn"


func apply_upgrade(bullet: Bullet) -> void:
	var spawned_particles: Node2D = (load(TRAIL_SCENE_PATH) as PackedScene).instantiate()
	spawned_particles.global_position = bullet.global_position
	bullet.add_child(spawned_particles)
