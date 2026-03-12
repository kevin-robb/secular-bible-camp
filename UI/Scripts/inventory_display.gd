extends Control
class_name InventoryDisplay

@export var slot_parent : Control

var item_slots : Array[ItemSlot] = []

var _inventory : Inventory


func _ready() -> void:
	for child: Node in slot_parent.get_children():
		if child is ItemSlot:
			item_slots.append(child)


func display_inventory(inventory: Inventory) -> void:
	if _inventory != inventory:
		if _inventory != null:
			inventory.updated.disconnect(on_inventory_update)
		inventory.updated.connect(on_inventory_update)
	_inventory = inventory
	on_inventory_update()


func on_inventory_update() -> void:
	for index: int in item_slots.size():
		var stack : ItemStack = _inventory.items[index]
		item_slots[index].stack = stack
