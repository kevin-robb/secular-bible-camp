class_name CraftingRecipe
extends Resource

## What is needed for crafting
@export var ingredients : Array[CraftingIngredient]
## The result of crafting
@export var output : CraftingIngredient

func craft(inventory: Inventory) -> void:
	for ingredient in ingredients:
		inventory.remove_item(ingredient.item, ingredient.count)
	# if this is crafting an upgrade, apply it instead of adding to inventory
	if output.item.type == Item.TYPE.UPGRADE:
		UpgradeManager.acquire_upgrade(output.item)
	else:
		inventory.add_item(ItemStack.new(output.item, output.count))


func can_craft(inventory: Inventory) -> bool:
	var valid = true
	
	for ingredient in ingredients:
		if !inventory.has_count(ingredient.item, ingredient.count):
			valid = false
	
	return valid
