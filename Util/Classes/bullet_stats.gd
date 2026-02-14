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



func _ready() -> void:
	assert(key and !key.is_empty())
	assert(texture)
