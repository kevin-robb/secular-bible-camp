class_name Item
extends Resource
## Item dropped by enemies and picked up by player. 
## Any new item must also be added to the all_items
## list in items.gd, and can then be added to an
## enemy loot table.

@export var item_name : String = ""
@export var sprite : Texture2D = AtlasTexture.new()
@export var pickup_sound : AudioStream = preload("res://Sound/hover.wav")
@export_range(0.0, 1.0) var pickup_volume := 1.0

func _to_string() -> String:
	return item_name
