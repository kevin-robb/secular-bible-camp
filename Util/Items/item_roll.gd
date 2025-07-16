## One entry in a LootTable.
## Weights for all entries in a loot table must be <= 1,
## and any remaining proportion will be the chance for no drop.
class_name ItemRoll
extends Resource

## Item/Upgrade to drop
@export var item : Item
## Quantity of items in dropped stack (Collectible-only)
@export var count : int = 1
## Chance for this item to be chosen vs other ItemRolls in the LootTable
@export_range(0, 1) var weight : float = 0.5
