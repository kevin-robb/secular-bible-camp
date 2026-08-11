class_name UpgradesDisplay
extends Control

## Scene defining a single upgrade's display slot
const UPGRADE_DISPLAY_SLOT = preload("res://UI/Scenes/upgrade_display_slot.tscn")
## Keyed list of displayed item (upgrade) name and the node displaying them
var displayed_upgrades: Dictionary[String, UpgradeDisplaySlot] = { }
## Child node to hold all UpgradeDisplaySlots
@onready var h_box_container: HBoxContainer = $HBoxContainer


func _ready() -> void:
	for child in h_box_container.get_children():
		if child is UpgradeDisplaySlot:
			displayed_upgrades[child.upgrade.item_name] = child

	UpgradeManager.add_upgrade_display.connect(add_upgrade)


## Record a new upgrade pickup, and update the display
func add_upgrade(upgrade: Item) -> void:
	if displayed_upgrades.has(upgrade.item_name):
		# increment count of existing entry
		displayed_upgrades[upgrade.item_name].count += 1
	else:
		# need to add new entry
		var upgrade_slot: UpgradeDisplaySlot = UPGRADE_DISPLAY_SLOT.instantiate()
		h_box_container.add_child(upgrade_slot)
		upgrade_slot.upgrade = upgrade
		upgrade_slot.count = 1
		displayed_upgrades[upgrade.item_name] = upgrade_slot
