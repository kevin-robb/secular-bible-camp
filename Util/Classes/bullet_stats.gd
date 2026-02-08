## Stats for an individual bullet
class_name BulletStats
extends Resource

## Unique name to refer to this BulletStats type
@export var key: String
## Atlas texture of the bullet
@export var texture: Texture2D
## CCW degrees to rotate the sprite so that "forwards" points to the right
@export_range(0.0, 360.0, 15.0) var sprite_rotation_offset: float

## TODO add actual stats
## TODO Choose bullet variant based on upgrades, not randomly.
## TODO add more vegetable bullet types, disable the default one
## TODO make an invisible bullet to fake melee attacks? or just actually implement melee weapons
