## Item dropped by enemies (or otherwise placed in the world) and picked up by player
class_name Item
extends Resource
## Any new item must also be added to the all_items
## list in items.gd, and can then be added to an
## enemy loot table.

enum TYPE {
	COLLECTIBLE, # An item that can go into the inventory, be used for crafting, etc
	UPGRADE,     # An upgrade that is instantly applied to the player on collection
}

## Type of "item" this is
@export var type : TYPE = TYPE.COLLECTIBLE
## In-game name for the item. Also used as dict key, so must be unique
@export var item_name : String = ""
## Displayed image for the ItemDrop for this Item
@export var sprite : Texture2D = AtlasTexture.new()

@export_group("Collectible-Only")
## Max number of this Item type that can fit in a stack
@export var max_stack_size: int = 100

@export_group("Upgrade-Only")
## Upgrade strategy to give player when collected
@export var bullet_strategy : BaseBulletStrategy

@export_group("Sound")
## Optional sound to play when picked up by the player
@export var pickup_sound : AudioStream = preload("res://Sound/hover.wav")
## Volume of pickup sound (normalized)
@export_range(0.0, 1.0, 0.1) var pickup_volume := 1.0


func _to_string() -> String:
	return item_name
