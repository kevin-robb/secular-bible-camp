## Item dropped by enemies (or otherwise placed in the world) and picked up by player
class_name Item
extends Resource
## Any new item must also be added to the Registry (Util/Registry/registry.gd),
## and can then be added to an enemy loot table.

## [DEV] Global ID of this item: its Registry.ItemID (-1 if not registered). Set automatically.
var id: int = -1:
	get:
		if id < 0 and not resource_path.is_empty():
			id = Registry.get_item_id(self)
		return id
## [DEV] Internal name of this item, e.g. "health_up" (from Registry.ItemID), used by the dev console
var name: StringName:
	get:
		return Registry.get_item_name(id)

enum TYPE {
	COLLECTIBLE, # An item that can go into the inventory, be used for crafting, etc
	UPGRADE, # An upgrade that is instantly applied to the player on collection
	AMMO, # A piece of AMMO for a weapon (must specify AMMO_TYPE)
}
## Type of "item" this is
@export var type: TYPE = TYPE.COLLECTIBLE
## In-game display name for the item
@export var item_name: String = ""
## Displayed image for the ItemDrop for this Item
@export var sprite: Texture2D = AtlasTexture.new()
## Description to show with item on hover/popup
@export_multiline var description: String = ""


## Determine popup text, which may need some text replacement to show current keybinds
func prettyDescription() -> String:
	return GlobalSettings.fill_keybind_action_text(description)

## One-time-only: once the player has gotten this, it's removed from loot tables, the crafting menu and
## the ground for the rest of the game (see UpgradeManager.is_used_up)
@export var unique: bool = false

## Sound to play when picked up by the player. Empty = the default one: "upgrade_pickup" for upgrades and
## "item_pickup" for everything else, in res://Resources/Audio/Sounds/.
@export var pickup_sound: SoundEffect

@export_group("Collectible-Only")
## Max number of this Item type that can fit in a stack
@export var max_stack_size: int = 100

@export_group("Upgrade-Only")
## Upgrade strategy to give player when collected
@export var upgrade_strategy: BaseUpgradeStrategy

@export_group("Ammo-Only")
enum AMMO_TYPE {
	NONE, # invalid value, used as default to force me to set a type when making a new AMMO item
	ROCK, # Ammo for weapon(s) that use rocks as ammo
	ORANGE, # "Ammo" for Orange food "weapon"
}
## Type of ammo this is
@export var ammo_type: AMMO_TYPE = AMMO_TYPE.NONE


func get_pickup_sound() -> SoundEffect:
	if pickup_sound:
		return pickup_sound
	return AudioRegistry.get_sound(AudioRegistry.UPGRADE_PICKUP if type == TYPE.UPGRADE else AudioRegistry.ITEM_PICKUP)


func _to_string() -> String:
	return item_name
