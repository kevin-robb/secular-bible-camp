extends Node
## Database of all item resources that can be included in loot tables
## Process for adding an item:
## 1. if it will be an upgrade, create a new strategy script/class/resource
##    -> see Util/Strategy for .gd and Resources/Strategies for .tres
## 2. Resources/Items/Materials -> create a new Resource: Item
## 3. drag in strategy (if upgrade) or sprite (if collectible)
## 4. Resources/LootTables -> create a new Resource: LootTable
##     -> in inspector, create new ItemRoll
##     -> drag in new Item .tres file
## 5. Resources/Enemy -> create or choose one, drag in the new LootTable .tres
## 6. In item database: Util/Items/items.gd  (this file!) 
##     -> add const preload of item resource
##     -> add to all_items array
## Done! add the enemy to enemy_spawner and kill it in game to see the new items

var EMPTY : Item = Item.new()
const STICK : Item = preload("res://Resources/Items/Materials/stick.tres")
const ROCK : Item = preload("res://Resources/Items/Materials/rock.tres")
const BONE : Item = preload("res://Resources/Items/Materials/bone.tres")
const FISH : Item = preload("res://Resources/Items/Materials/fish.tres")
const EGG : Item = preload("res://Resources/Items/Materials/egg.tres")
const CARROT : Item = preload("res://Resources/Items/Materials/carrot.tres")
const FLASK : Item = preload("res://Resources/Items/Materials/flask.tres")
const FIREWORK : Item = preload("res://Resources/Items/Materials/firework.tres")

var all_items = [
	EMPTY,
	STICK,
	ROCK,
	BONE,
	FISH,
	EGG,
	CARROT,
	FLASK,
	FIREWORK,
]

var item_registry := {}


func _ready() -> void:
	_register_items()
	Items.EMPTY.item_name = "EMPTY"


func _register_items() -> void:
	for item in all_items:
		item_registry[item.item_name] = item


func get_item(item_name: String) -> Item:
	return item_registry.get(item_name)
