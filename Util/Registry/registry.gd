class_name Registry
extends Object
## Global registry of every item and entity (objects and enemies) in the game.
##
## Each one has an enum value, which is also its global ID (its position in the enum) and gives its
## name (the enum key in lower case, e.g. EntityID.CHICKEN_BABY -> "chicken_baby").
## Use the enums for @export fields so the inspector shows a dropdown, e.g.
##     @export var enemy: Registry.EntityID
##
## Resources are only loaded when asked for (get_item(), get_entity_stats()), not when the game starts.
##
## To add one: append a new enum value and its path below. Add new values at the END of the enum:
## inserting or reordering changes the IDs of the ones after it, which would change any @export
## values already saved with those IDs in scenes and resources.

enum ItemID {
	EGG,
	LOG,
	ORANGE,
	ROCK,
	STICK,
	BULLET_DAMAGE_UP,
	BULLET_PARTICLES,
	BULLET_PIERCE_UP,
	BULLET_SPEED_UP,
	BULLET_TRAIL,
	UNLOCK_DASH,
	HEALTH_UP,
	MILK,
	MILK_ROCK_SPLASH,
	MOVE_SPEED_UP,
	UNLOCK_AXE,
	UNLOCK_HOE,
	UNLOCK_WATERING_CAN,
	FLINT,
	LANTERN,
	FLASHLIGHT,
}

const ITEM_PATHS: Dictionary[ItemID, String] = {
	ItemID.EGG: "res://Resources/Items/Materials/egg.tres",
	ItemID.LOG: "res://Resources/Items/Materials/log.tres",
	ItemID.ORANGE: "res://Resources/Items/Materials/orange.tres",
	ItemID.ROCK: "res://Resources/Items/Materials/rock.tres",
	ItemID.STICK: "res://Resources/Items/Materials/stick.tres",
	ItemID.BULLET_DAMAGE_UP: "res://Resources/Items/Upgrades/bullet_damage_up.tres",
	ItemID.BULLET_PARTICLES: "res://Resources/Items/Upgrades/bullet_particles.tres",
	ItemID.BULLET_PIERCE_UP: "res://Resources/Items/Upgrades/bullet_pierce_up.tres",
	ItemID.BULLET_SPEED_UP: "res://Resources/Items/Upgrades/bullet_speed_up.tres",
	ItemID.BULLET_TRAIL: "res://Resources/Items/Upgrades/bullet_trail.tres",
	ItemID.UNLOCK_DASH: "res://Resources/Items/Upgrades/get_dash.tres",
	ItemID.HEALTH_UP: "res://Resources/Items/Upgrades/health_up.tres",
	ItemID.MILK: "res://Resources/Items/Upgrades/milk.tres",
	ItemID.MILK_ROCK_SPLASH: "res://Resources/Items/Upgrades/milk_rock_splash.tres",
	ItemID.MOVE_SPEED_UP: "res://Resources/Items/Upgrades/move_speed_up.tres",
	ItemID.UNLOCK_AXE: "res://Resources/Items/Upgrades/unlock_axe.tres",
	ItemID.UNLOCK_HOE: "res://Resources/Items/Upgrades/unlock_hoe.tres",
	ItemID.UNLOCK_WATERING_CAN: "res://Resources/Items/Upgrades/unlock_watering_can.tres",
	ItemID.FLINT: "res://Resources/Items/Materials/flint.tres",
	ItemID.LANTERN: "res://Resources/Items/Upgrades/lantern.tres",
	ItemID.FLASHLIGHT: "res://Resources/Items/Upgrades/flashlight.tres",
}

enum EntityID {
	CHICKEN,
	CHICKEN_BABY,
	COW,
	COW_BABY,
	TREE,
	ORANGE_TREE,
	SMALL_STUMP,
	ROCK_PILE,
	PEBBLE,
	CHEST_FRONT,
	CHEST_SIDE,
	WELL,
	CHICKEN_COOP,
	BOAT,
	PICNIC_BLANKET,
	PICNIC_BASKET,
	WORKBENCH,
	BALL_AND_CHAIN_BOT,
	MAGE_SAMURAI,
}

const ENTITY_PATHS: Dictionary[EntityID, String] = {
	EntityID.CHICKEN: "res://Resources/EntityStats/chicken.tres",
	EntityID.CHICKEN_BABY: "res://Resources/EntityStats/chicken_baby.tres",
	EntityID.COW: "res://Resources/EntityStats/cow.tres",
	EntityID.COW_BABY: "res://Resources/EntityStats/cow_baby.tres",
	EntityID.TREE: "res://Resources/EntityStats/tree.tres",
	EntityID.ORANGE_TREE: "res://Resources/EntityStats/orange_tree.tres",
	EntityID.SMALL_STUMP: "res://Resources/EntityStats/small_stump.tres",
	EntityID.ROCK_PILE: "res://Resources/EntityStats/rock_pile.tres",
	EntityID.PEBBLE: "res://Resources/EntityStats/pebble.tres",
	EntityID.CHEST_FRONT: "res://Resources/EntityStats/chest_front.tres",
	EntityID.CHEST_SIDE: "res://Resources/EntityStats/chest_side.tres",
	EntityID.WELL: "res://Resources/EntityStats/well.tres",
	EntityID.CHICKEN_COOP: "res://Resources/EntityStats/chicken_coop.tres",
	EntityID.BOAT: "res://Resources/EntityStats/boat.tres",
	EntityID.PICNIC_BLANKET: "res://Resources/EntityStats/picnic_blanket.tres",
	EntityID.PICNIC_BASKET: "res://Resources/EntityStats/picnic_basket.tres",
	EntityID.WORKBENCH: "res://Resources/EntityStats/workbench.tres",
	EntityID.BALL_AND_CHAIN_BOT: "res://Resources/EntityStats/ball_and_chain_bot.tres",
	EntityID.MAGE_SAMURAI: "res://Resources/EntityStats/mage_samurai.tres",
}

## Folders whose resources must all be registered (checked by validate())
const ITEM_DIRS: Array[String] = ["res://Resources/Items/"]
const ENTITY_DIRS: Array[String] = ["res://Resources/EntityStats/"]

## Resource path -> ID, built on first use
static var _item_ids_by_path: Dictionary[String, int] = { }
static var _entity_ids_by_path: Dictionary[String, int] = { }

##### ITEMS #####


static func get_item(id: ItemID) -> Item:
	return load(ITEM_PATHS[id]) as Item


## Name of an item, e.g. "health_up"
static func get_item_name(id: int) -> StringName:
	return StringName(ItemID.find_key(id).to_lower()) if ItemID.find_key(id) != null else &""


## ID of an item resource, or -1 if it isn't registered
static func get_item_id(item: Item) -> int:
	if _item_ids_by_path.is_empty():
		for id in ITEM_PATHS:
			_item_ids_by_path[ITEM_PATHS[id]] = id
	return _item_ids_by_path.get(item.resource_path, -1)


## Find an item by name (e.g. "health_up", any case) or ID number; -1 if there's none
static func find_item(name_or_id: String) -> int:
	return _find(ItemID, name_or_id)

##### ENTITIES #####


static func get_entity_stats(id: EntityID) -> EntityStats:
	return load(ENTITY_PATHS[id]) as EntityStats


## Name of an entity, e.g. "chicken_baby"
static func get_entity_name(id: int) -> StringName:
	return StringName(EntityID.find_key(id).to_lower()) if EntityID.find_key(id) != null else &""


## ID of an EntityStats resource, or -1 if it isn't registered
static func get_entity_id(stats: EntityStats) -> int:
	if _entity_ids_by_path.is_empty():
		for id in ENTITY_PATHS:
			_entity_ids_by_path[ENTITY_PATHS[id]] = id
	return _entity_ids_by_path.get(stats.resource_path, -1)


## Find an entity by name (e.g. "chicken_baby", any case) or ID number; -1 if there's none
static func find_entity(name_or_id: String) -> int:
	return _find(EntityID, name_or_id)

##### HELPERS #####


## All names in an ID enum, e.g. names_of(Registry.EntityID) -> ["chicken", "chicken_baby", ...]
static func names_of(id_enum: Dictionary) -> PackedStringArray:
	var names := PackedStringArray()
	for key: String in id_enum.keys():
		names.append(key.to_lower())
	return names


static func _find(id_enum: Dictionary, name_or_id: String) -> int:
	if name_or_id.is_valid_int():
		var id: int = name_or_id.to_int()
		return id if id in id_enum.values() else -1
	return id_enum.get(name_or_id.to_upper(), -1)


## Check that every enum value has a path, every path exists, and every resource in the registered
## folders is in the registry. Returns the problems found (empty if none).
static func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	problems.append_array(_validate(ItemID, ITEM_PATHS, ITEM_DIRS, "Item"))
	problems.append_array(_validate(EntityID, ENTITY_PATHS, ENTITY_DIRS, "Entity"))
	return problems


static func _validate(id_enum: Dictionary, paths: Dictionary, dirs: Array[String], kind: String) -> PackedStringArray:
	var problems := PackedStringArray()
	for key: String in id_enum:
		if not paths.has(id_enum[key]):
			problems.append("%s %s has no path in the registry" % [kind, key])
		elif not ResourceLoader.exists(paths[id_enum[key]]):
			problems.append("%s %s: file not found: %s" % [kind, key, paths[id_enum[key]]])
	var registered: Array = paths.values()
	for dir in dirs:
		for file in _list_resources(dir):
			if file not in registered:
				problems.append("%s file is not in the registry (see registry.gd): %s" % [kind, file])
	return problems


## .tres files in a folder and its subfolders
static func _list_resources(dir: String) -> PackedStringArray:
	var files := PackedStringArray()
	for f in ResourceLoader.list_directory(dir):
		if f.ends_with("/"):
			files.append_array(_list_resources(dir + f))
		elif f.ends_with(".tres"):
			files.append(dir + f)
	return files
