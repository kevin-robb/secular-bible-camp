extends Node
## Registry of all items that could be collected and need to appear in the inventory
var item_registry: Dictionary[String, Item] = {}

## Comparison for whether an item is specified, or the slot is empty
var EMPTY : Item = Item.new()

func _ready() -> void:
	_register_items()
	Items.EMPTY.item_name = "EMPTY"

const DIRPATHS_WITH_COLLECTIBLE_ITEMS: Array[String] = [
	"res://Resources/Items/Materials/",
	"res://Resources/Items/Tools/"
]

func _register_items() -> void:
	for dirpath in DIRPATHS_WITH_COLLECTIBLE_ITEMS:
		for filepath in DirAccess.get_files_at(dirpath):  
			var res: Resource = load(dirpath + filepath)
			if res is Item:
				item_registry[res.item_name] = res


func get_item(item_name: String) -> Item:
	return item_registry.get(item_name)
