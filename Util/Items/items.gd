extends Node
## Registry of all items that could be collected and need to appear in the inventory
var item_registry: Dictionary[String, Item] = {}
## Comparison for whether an item is specified, or the slot is empty
var EMPTY : Item = Item.new()
## List of item resource loads that will be compiled into the item_registry
var item_resources: Array[Item] = [
	preload("res://Resources/Items/Materials/egg.tres"),
	preload("res://Resources/Items/Materials/log.tres"),
	preload("res://Resources/Items/Materials/rock.tres"),
	preload("res://Resources/Items/Materials/small_rock.tres"),
	preload("res://Resources/Items/Materials/stick.tres"),
	preload("res://Resources/Items/Materials/twig.tres"),
	preload("res://Resources/Items/Tools/stone_hoe.tres"),
	preload("res://Resources/Items/Tools/watering_can.tres"),
]

func _ready() -> void:
	Items.EMPTY.item_name = "EMPTY"
	for res in item_resources:
		assert(res.item_name)
		assert(res.item_name not in item_registry.keys(), "Duplicate item_registry key: " + res.item_name)
		item_registry[res.item_name] = res
	assert(_assert_all_files_appear(), "One or more files in Resources/Items/ do not appear in the item_registry")

const DIRPATHS_WITH_COLLECTIBLE_ITEMS: Array[String] = [
	"res://Resources/Items/Materials/",
	"res://Resources/Items/Tools/"
]
## Want to preload all resources so they are available after exporting.
## As a debugging aid, trigger an error if any files are not explicitly loaded.
## @return assertion result
func _assert_all_files_appear() -> bool:
	for dirpath in DIRPATHS_WITH_COLLECTIBLE_ITEMS:
		for filepath in DirAccess.get_files_at(dirpath):  
			var res: Resource = load(dirpath + filepath.trim_suffix(".remap"))
			if res is Item:
				if res.item_name not in item_registry.keys():
					return false
	return true

func get_item(item_name: String) -> Item:
	return item_registry.get(item_name)
