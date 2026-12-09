class_name BulletSplashStrategy
extends BaseBulletStrategy

## Loaded on first use (not preload()ed): upgrade resources are loaded with the Items autoload at launch
const PARTICLES_SCENE_PATH: String = "res://Objects/Weapon/bullet_splash.tscn"

@export var upgrade_text: String = "Splash"
@export var aoe_stats: AoEStats = preload("res://Resources/AreaEffects/rock_splash.tres")


## Apply the upgrade to a Bullet or MeleeWeaponArea
## (Node2D is used as their nearest common ancestor)
func apply_upgrade(bullet: Node2D) -> void:
	assert(bullet is Bullet or bullet is MeleeWeaponArea)
	var spawned_particles: Node2D = (load(PARTICLES_SCENE_PATH) as PackedScene).instantiate()
	spawned_particles.global_position = bullet.global_position
	spawned_particles.aoe_stats = aoe_stats
	bullet.add_child(spawned_particles)
