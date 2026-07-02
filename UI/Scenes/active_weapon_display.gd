class_name ActiveWeaponDisplay
extends Control

@onready var sprite: Sprite2D = $Sprite2D
@onready var small_label: Label = $SmallLabel
@onready var name_label: Label = $NameLabel


## Update the visible display label text to reflect the latest ammo total
func update_display() -> void:
	name_label.text = stats.get_display_label()

## The weapon being displayed
## NOTE must wait until after add_child to set this, so the @onready sprite happens
var stats: WeaponStats:
	set(val):
		if stats != null:
			stats.ammo_modified.disconnect(update_display)
		stats = val
		assert(stats.texture)
		assert(!stats.display_name.is_empty())
		sprite.texture = stats.texture
		# name_label.text = stats.display_name
		update_display()
		stats.ammo_modified.connect(update_display)
		# designed for 16x16 sprites; may need to recenter if this isn't the case

## Number for small corner label [UNUSED -- TODO maybe for seed packets gun?]
var ammo: int:
	set(val):
		assert(val >= 0)
		ammo = val
		# don't show ammo count if it's only 1
		small_label.text = str(val) if val > 1 else ""
