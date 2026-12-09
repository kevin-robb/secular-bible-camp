class_name ParticleBulletStrategy
extends BaseBulletStrategy

@export var upgrade_text: String = "AoE Particles"
@export var aoe_stats: AoEStats = preload("res://Resources/AreaEffects/mushroom_spread.tres")

## Loaded on first use (not preload()ed): upgrade resources are loaded with the Items autoload at launch
const PARTICLES_SCENE_PATH: String = "res://Objects/Weapon/bullet_particles.tscn"


func apply_upgrade(bullet: Bullet) -> void:
	var spawned_particles: Node2D = (load(PARTICLES_SCENE_PATH) as PackedScene).instantiate()
	spawned_particles.global_position = bullet.global_position
	spawned_particles.aoe_stats = aoe_stats
	bullet.add_child(spawned_particles)
