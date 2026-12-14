extends Node
## Item helpers. All items are listed in the Registry (Util/Registry/registry.gd) and loaded on demand.

## Comparison for whether an item is specified, or the slot is empty
var EMPTY: Item = Item.new()


func _ready() -> void:
	EMPTY.item_name = "EMPTY"
	# Debugging aid: catch resources missing from the registry (or registry entries with no file)
	if OS.is_debug_build():
		for problem in Registry.validate():
			push_error("Registry: " + problem)


## All registered items of the given type (loads them)
func get_items_of_type(type: Item.TYPE) -> Array[Item]:
	var out: Array[Item] = []
	for id: int in Registry.ItemID.values():
		var item: Item = Registry.get_item(id)
		if item and item.type == type:
			out.append(item)
	return out
