class_name WeaponUnlockStrategy
extends BaseUpgradeStrategy

const upgrade_text : String = "Weapon Unlock"
## The weapon to unlock (should be a reference to existing WeaponStats loaded by WeaponManager)
@export var weapon_to_unlock: WeaponStats

func _ready() -> void:
	assert(weapon_to_unlock)
