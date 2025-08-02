class_name ParticleBulletStrategy
extends BaseBulletStrategy

const upgrade_text : String = "AOE Particles"

const PARTICLES_SCENE : PackedScene = preload("res://Objects/Weapon/bullet_particles.tscn")

func apply_upgrade(bullet: Bullet):
	var spawned_particles : Node2D = PARTICLES_SCENE.instantiate()
	bullet.add_child(spawned_particles)
	spawned_particles.global_position = bullet.global_position
