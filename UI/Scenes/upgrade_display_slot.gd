class_name UpgradeDisplaySlot
extends Control

@onready var sprite : Sprite2D = $ItemSprite
@onready var label : Label = $Label

## The upgrade this slot represents
## NOTE must wait until after add_child to set this, so the @onready sprite happens
var upgrade : Item:
	set(val):
		upgrade = val
		assert(upgrade.sprite)
		sprite.texture = upgrade.sprite
		# designed for 16x16 sprites; may need to recenter if this isn't the case

## Number of these upgrades acquired (>=1)
var count : int:
	set(val):
		assert(val >= 1)
		count = val
		# don't show count if it's only 1
		label.text = str(val) if val > 1 else ""
