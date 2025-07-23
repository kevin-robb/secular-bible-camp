## One entry in a LootTable.
## Weights for all entries in a loot table must be <= 1,
## and any remaining proportion will be the chance for no drop.
class_name ItemRoll
extends Resource

## Item/Upgrade to drop
@export var item : Item
## Quantity of items in dropped stack is random in range [count_min, count_max] (Collectible-only)
@export var count_min : int = 1
## Inclusive max for number of items dropped in a stack. Set equal to count_min to guarantee single outcome.
@export var count_max : int = 1
## Chance for this item to be chosen vs other ItemRolls in the LootTable
@export_range(0, 1, 0.1) var weight : float = 0.5
