## Wrapper for an Item and its count
class_name ItemStack
signal item_changed(item: Item)
var max_count: int = 100
var count: int

var item : Item:
	set(val):
		item = val
		max_count = item.max_stack_size
		item_changed.emit(val)


@warning_ignore("shadowed_variable")
func _init(item: Item, count: int = 0) -> void:
	self.item = item
	self.count = count


func is_empty() -> bool:
	return item == Items.EMPTY


func _to_string() -> String:
	return "Item: " + str(item) + " - " + str(count)
