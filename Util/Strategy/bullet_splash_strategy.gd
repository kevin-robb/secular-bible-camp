class_name BulletSplashStrategy
extends BaseBulletStrategy

const PARTICLES_SCENE: PackedScene = preload("res://Objects/Weapon/bullet_splash.tscn")

@export var upgrade_text: String = "Splash"
@export var aoe_stats: AoEStats = preload("res://Resources/AreaEffects/rock_splash.tres")


## Apply the upgrade to a Bullet or MeleeWeaponArea
## (Node2D is used as their nearest common ancestor)
func apply_upgrade(bullet: Node2D) -> void:
	assert(bullet is Bullet or bullet is MeleeWeaponArea)
	var spawned_particles: Node2D = PARTICLES_SCENE.instantiate()
	spawned_particles.global_position = bullet.global_position
	spawned_particles.aoe_stats = aoe_stats
	bullet.add_child(spawned_particles)
