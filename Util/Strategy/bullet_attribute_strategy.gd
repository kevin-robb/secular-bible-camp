class_name BulletAttributeStrategy
extends BaseBulletStrategy

const upgrade_text: String = "Attribute"
## Attribute to apply to the bullet
@export var attribute: WeaponStats.BULLET_ATTRIBUTE = WeaponStats.BULLET_ATTRIBUTE.NONE


func apply_upgrade(bullet: Bullet) -> void:
	assert(attribute != WeaponStats.BULLET_ATTRIBUTE.NONE, "Must specify the attribute to apply")
	bullet.stats.attributes.append(attribute)
