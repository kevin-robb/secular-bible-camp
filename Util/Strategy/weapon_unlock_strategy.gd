class_name WeaponUnlockStrategy
extends BaseUpgradeStrategy

const upgrade_text : String = "Weapon Unlock"
## The weapon to unlock; this must match the display_name of a valid WeaponStats
@export var weapon_to_unlock: String

func _ready() -> void:
	assert(weapon_to_unlock)
