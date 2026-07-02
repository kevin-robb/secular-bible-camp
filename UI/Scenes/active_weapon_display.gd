class_name ActiveWeaponDisplay
extends Control

@onready var sprite: Sprite2D = $Sprite2D
@onready var small_label: Label = $SmallLabel
@onready var name_label: Label = $NameLabel


## Update the visible display label text to reflect the latest ammo total
func update_display(ammo_amount: int) -> void:
	name_label.text = stats.get_display_label(ammo_amount)

## The weapon being displayed
## NOTE must wait until after add_child to set this, so the @onready sprite happens
## Display text is NOT updated until ammo is set
var stats: WeaponStats:
	set(val):
		stats = val
		assert(stats.texture)
		assert(!stats.display_name.is_empty())
		sprite.texture = stats.texture
		# designed for 16x16 sprites; may need to recenter if this isn't the case

## Number for small corner label [UNUSED -- TODO maybe for seed packets gun?]
## Amount of ammo for the weapon being displayed.
## If weapon does not use ammo, set to -1.
var ammo: int:
	set(val):
		ammo = val
		update_display(ammo)
