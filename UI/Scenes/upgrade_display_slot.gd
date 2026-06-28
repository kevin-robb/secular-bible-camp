class_name UpgradeDisplaySlot
extends Control

@onready var sprite : Sprite2D = $ItemSprite
@onready var count_label: Label = $CountLabel
@onready var hover_label: Label = $HoverLabel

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
		count_label.text = str(val) if val > 1 else ""


func _on_mouse_entered() -> void:
	assert(upgrade)
	assert(hover_label)
	hover_label.text = upgrade.item_name + "\n" + upgrade.prettyDescription()


func _on_mouse_exited() -> void:
	assert(hover_label)
	hover_label.text = ""
