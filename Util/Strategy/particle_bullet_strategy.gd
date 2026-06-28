class_name ParticleBulletStrategy
extends BaseBulletStrategy

@export var upgrade_text : String = "AoE Particles"
@export var aoe_stats: AoEStats = preload("res://Resources/AreaEffects/mushroom_spread.tres")

const PARTICLES_SCENE : PackedScene = preload("res://Objects/Weapon/bullet_particles.tscn")

func apply_upgrade(bullet: Bullet) -> void:
	var spawned_particles : Node2D = PARTICLES_SCENE.instantiate()
	spawned_particles.global_position = bullet.global_position
	spawned_particles.aoe_stats = aoe_stats
	bullet.add_child(spawned_particles)
