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
## TODO make the spiral attack the one that spreads mushroom spores?
## TODO axe attack fells trees, sends them flying or just does big aoe damage when they fall? make all other weapons do like no damage to trees
## TODO axe can break fences and allow leaving main map area?
## TODO add way to unlock weapons instead of having all available from the start
## TODO seed packet upgrades add more and more vegetables to the machine gun attack
## New weapon ideas:
## - mushroom spore one to spread spores, maybe use the spiral moving one
## - milk jar, throw the jars, do a smash open animation with a lingering effect
## - hoe should actually change the ground to dirt that makes enemy move slow or something
## - axe should be the only one that can hurt trees; should leave stumps
## - watering can melee weapon
## - swing stick as basic weapon

## TODO disable crafting system (and inventory?) until I actually have a need for it.
## just make the objective to collect milk, eggs, other farm products?


func _ready() -> void:
	assert(key and !key.is_empty())
	assert(texture)
