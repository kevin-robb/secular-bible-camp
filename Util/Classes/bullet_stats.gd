## Stats for an individual bullet
class_name BulletStats
extends Resource

## Unique name to refer to this BulletStats type
@export var key: String
## Atlas texture of the bullet
@export var texture: Texture2D
## CCW degrees to rotate the sprite so that "forwards" points to the right
@export_range(0.0, 360.0, 15.0) var sprite_rotation_offset: float
## Additional damage this bullet deals (added to WeaponStats.damage)
@export_range(0.0, 10.0, 1.0) var extra_damage: float = 0.0


## TODO Choose bullet variant based on upgrades, not randomly.
## TODO add more vegetable bullet types, disable the default one
## TODO make an invisible bullet to fake melee attacks? or just actually implement melee weapons
## TODO make it possible to specify damage here, so ie the machine gun can shoot lots of plants with different damage, crit, knockback, other stats
## TODO make the spiral attack the one that spreads mushroom spores?
## TODO seed packet upgrades add more and more vegetables to the machine gun attack
## TODO hoe attack tills the ground setting traps
## TODO axe attack fells trees, sends them flying or just does big aoe damage when they fall?
## TODO axe can break fences and allow leaving main map area?


func _ready() -> void:
	assert(key and !key.is_empty())
	assert(texture)
