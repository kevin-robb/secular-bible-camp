class_name CraftingRegistry

static var recipes: Array[CraftingRecipe] = [
	preload("res://Resources/Recipes/log_to_stick_recipe.tres"),
	preload("res://Resources/Recipes/stone_axe_recipe.tres"),
	preload("res://Resources/Recipes/stone_hoe_recipe.tres"),
	preload("res://Resources/Recipes/watering_can_recipe.tres"),
	preload("res://Resources/Recipes/clock_recipe.tres"),
]


static func _static_init() -> void:
	assert(_assert_all_files_appear("res://Resources/Recipes"), "One or more files in Resources/Recipes/ do not appear in the item_registry")


static func _assert_all_files_appear(path: String) -> bool:
	if !path.ends_with("/"):
		path += "/"

	var dir := DirAccess.open(path)
	if dir:
		dir.list_dir_begin()
		var file_name := dir.get_next()
		while file_name != "":
			var recipe: Resource = load(path + file_name.trim_suffix(".remap"))
			if recipe is CraftingRecipe:
				if recipe not in recipes:
					return false
			file_name = dir.get_next()
	return true


static func get_craftable(inventory: Inventory) -> Array[CraftingRecipe]:
	var valid_recipes: Array[CraftingRecipe]

	for r: CraftingRecipe in recipes:
		if r.can_craft(inventory):
			valid_recipes.append(r)

	return valid_recipes
