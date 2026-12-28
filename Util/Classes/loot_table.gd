class_name LootTable
extends Resource

## All possible Item/Upgrade drops with their relative weights
@export var item_rolls: Array[ItemRoll]
## Number of rolls on the table
@export var roll_times: int = 1

var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var ITEM_DROP: PackedScene = preload("res://Util/Items/item_drop.tscn")


func roll_loot() -> Array[ItemStack]:
	var items: Array[ItemStack]
	if item_rolls.size() < 1:
		return items
	# unique items the player already has can't drop again
	var rolls: Array[ItemRoll] = item_rolls.filter(func(roll: ItemRoll) -> bool: return not UpgradeManager.is_used_up(roll.item))
	var weights: Array = rolls.map(func(roll: ItemRoll) -> float: return roll.weight)
	var total_weight: float = 0.0
	for w: float in weights:
		total_weight += w
	if total_weight <= 1:
		# remaining weight is chance for NO drop
		var weight_no_drop: float = 1.0 - total_weight
		weights.append(weight_no_drop) # final entry will correspond to NO DROP

	for i: int in roll_times:
		var index: int = rng.rand_weighted(weights)
		if index == rolls.size():
			continue # this roll => no drop
		var roll: ItemRoll = rolls[index]
		if roll.item:
			items.append(ItemStack.new(roll.item, randi_range(roll.count_min, roll.count_max)))
	return items


## Roll loot, and spawn drops at the given position.
## Parent node must be provided, e.g., Level.get_object_parent(get_tree()) so drops are freed with the level
func roll_and_spawn_loot(position: Vector2, parent_scene: Node) -> void:
	for stack: ItemStack in self.roll_loot():
		var spawned_item: ItemDrop = ITEM_DROP.instantiate()
		spawned_item.stack = stack
		spawned_item.global_position = position
		parent_scene.add_child.call_deferred(spawned_item)
