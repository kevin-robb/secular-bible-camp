class_name LootTable
extends Resource


## All possible Item/Upgrade drops with their relative weights
@export var item_rolls : Array[ItemRoll]
## Number of rolls on the table
@export var roll_times := 1

var rng := RandomNumberGenerator.new()


func roll_loot() -> Array[ItemStack]:
	var items: Array[ItemStack]
	if item_rolls.size() < 1:
		return items
	var weights: Array = item_rolls.map(func(roll: ItemRoll): return roll.weight)
	var total_weight: float = 0.0
	for w in weights:
		total_weight += w
	if total_weight <= 1:
		# remaining weight is chance for NO drop
		var weight_no_drop: float = 1.0 - total_weight
		weights.append(weight_no_drop)  # final entry will correspond to NO DROP
	else:
		# weights sum to more than 1, normalize and assume there is no chance for no drop
		# TODO is this actually necessary?
		for i in range(len(weights)):
			weights[i] /= total_weight
	
	for i in roll_times:
		var index := rng.rand_weighted(weights)
		if index == item_rolls.size():
			continue  # this roll => no drop
		var roll: ItemRoll = item_rolls[index]
		if roll.item:
			items.append(ItemStack.new(roll.item, randi_range(roll.count_min, roll.count_max)))
	return items
