extends Node

## Registry of all items that could be collected and need to appear in the inventory
var item_registry: Dictionary[String, Item] = { }
## Comparison for whether an item is specified, or the slot is empty
var EMPTY: Item = Item.new()
## List of item resource loads that will be compiled into the item_registry
var ITEM_RESOURCES: Array[Item] = [
	load("res://Resources/Items/Materials/egg.tres"),
	load("res://Resources/Items/Materials/log.tres"),
	load("res://Resources/Items/Materials/rock.tres"),
	load("res://Resources/Items/Materials/stick.tres"),
	load("res://Resources/Items/Materials/orange.tres"),
	load("res://Resources/Items/Materials/flint.tres"),
]
## Registry of all possible upgrades
var UPGRADE_RESOURCES: Array[Item] = [
	load("res://Resources/Items/Upgrades/bullet_damage_up.tres"),
	load("res://Resources/Items/Upgrades/bullet_particles.tres"),
	load("res://Resources/Items/Upgrades/bullet_pierce_up.tres"),
	load("res://Resources/Items/Upgrades/bullet_speed_up.tres"),
	load("res://Resources/Items/Upgrades/bullet_trail.tres"),
	load("res://Resources/Items/Upgrades/get_dash.tres"),
	load("res://Resources/Items/Upgrades/health_up.tres"),
	load("res://Resources/Items/Upgrades/milk_rock_splash.tres"),
	load("res://Resources/Items/Upgrades/milk.tres"),
	load("res://Resources/Items/Upgrades/move_speed_up.tres"),
	load("res://Resources/Items/Upgrades/unlock_axe.tres"),
	load("res://Resources/Items/Upgrades/unlock_hoe.tres"),
	load("res://Resources/Items/Upgrades/unlock_watering_can.tres"),
]


func _ready() -> void:
	Items.EMPTY.item_name = "EMPTY"
	for res: Item in ITEM_RESOURCES:
		assert(res.item_name)
		assert(res.item_name not in item_registry.keys(), "Duplicate item_registry key: " + res.item_name)
		item_registry[res.item_name] = res
	assert(_assert_all_files_appear(), "One or more files in Resources/Items/ do not appear in the item_registry")


const DIRPATHS_WITH_COLLECTIBLE_ITEMS: Array[StringName] = [
	"res://Resources/Items/Materials/",
]


## Want to preload all resources so they are available after exporting.
## As a debugging aid, trigger an error if any files are not explicitly loaded.
## @return assertion result
func _assert_all_files_appear() -> bool:
	for dirpath: StringName in DIRPATHS_WITH_COLLECTIBLE_ITEMS:
		for filepath: String in DirAccess.get_files_at(dirpath):
			var res: Resource = load(dirpath + filepath.trim_suffix(".remap"))
			if res is Item:
				@warning_ignore("unsafe_property_access")
				if res.item_name not in item_registry.keys():
					return false
	return true


func get_item(item_name: String) -> Item:
	return item_registry.get(item_name)
