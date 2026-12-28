extends Node
## Autoload class to manage available upgrades for the player

## Signal emitted to Player.Health to indicate a max health upgrade (or downgrade)
signal change_max_health(max_health_increase: float)
## Signal emitted to player_movement.gd to indicate a max speed upgrade (or downgrade)
signal change_max_speed(max_speed_increase: float)
## Signal emitted to player_movement.gd to indicate a dash-related upgrade (or downgrade)
signal change_dash_stats(dash_enabled: bool)
## Signal emitted to player_light.gd to widen the circle of light around the player
signal add_lantern(radius_increase: float, light_color: Color)
## Signal emitted to player_light.gd to add a cone of light in front of the player
signal add_flashlight(arc_width_deg: float, distance: float, light_color: Color)
## Signal emitted to weapon_manager.gd to unlock the weapon of given display_name
signal unlock_weapon(wpn_name: String)
## Signal emitted to stats_menu_display.gd to add val to a stat (at left of screen)
signal update_stat_menu_entry(key: String, val: float)
## Signal emitted to upgrades_display.gd to add the upgrade to display (at top of screen)
signal add_upgrade_display(upgrade: Item)
## Signal emitted when the player gets a unique item, so it should no longer be available anywhere
signal unique_item_acquired(item: Item)

## Loaded on first use rather than preload()ed with this autoload at launch
const POPUP_MESSAGE_PATH: String = "res://UI/Scenes/popup_message.tscn"

## All player-level bullet upgrade Strategies obtained so far
var bullet_upgrades: Array[BaseBulletStrategy] = []
## IDs (Registry.ItemID) of the unique items the player has gotten so far this game
var _acquired_unique_ids: Array[int] = []
## Reference to player, set by player when ready; needed to get position to show popups.
## (Typed Node2D, not Player: a class type hint in an autoload loads that script and everything
## it preloads at launch.)
var player: Node2D


## Forget all upgrades from the previous play session (called when a game ends)
func reset() -> void:
	bullet_upgrades.clear()
	_acquired_unique_ids.clear()
	player = null


## Whether this is a one-time-only item (Item.unique) that the player has already gotten
func is_used_up(item: Item) -> bool:
	return item and item.unique and item.id in _acquired_unique_ids


## Record that the player got an item (upgrade or not), which uses it up if it's unique
func mark_acquired(item: Item) -> void:
	if item.unique and not is_used_up(item):
		_acquired_unique_ids.append(item.id)
		unique_item_acquired.emit(item)


func obtain_upgrade(upgrade_strategy: BaseUpgradeStrategy) -> void:
	if upgrade_strategy is BaseBulletStrategy:
		# add to list of upgrades applied to each bullet when fired
		bullet_upgrades.append(upgrade_strategy)
		# update stats display
		if upgrade_strategy is DamageBulletStrategy:
			update_stat_menu_entry.emit("Damage", upgrade_strategy.extra_damage)
		elif upgrade_strategy is PierceBulletStrategy:
			update_stat_menu_entry.emit("Piercing", upgrade_strategy.extra_pierce)

	else: # player upgrade
		if upgrade_strategy is PlayerHealthStrategy:
			change_max_health.emit(upgrade_strategy.max_health_increase)
			update_stat_menu_entry.emit("Health", upgrade_strategy.max_health_increase)
		elif upgrade_strategy is PlayerSpeedStrategy:
			change_max_speed.emit(upgrade_strategy.speed_increase)
			update_stat_menu_entry.emit("PlayerSpeed", upgrade_strategy.speed_increase)
		elif upgrade_strategy is PlayerDashStrategy:
			change_dash_stats.emit(true)
		elif upgrade_strategy is PlayerLanternStrategy:
			add_lantern.emit(upgrade_strategy.radius_increase, upgrade_strategy.light_color)
		elif upgrade_strategy is PlayerFlashlightStrategy:
			add_flashlight.emit(upgrade_strategy.arc_width_deg, upgrade_strategy.distance, upgrade_strategy.light_color)
		elif upgrade_strategy is WeaponUnlockStrategy:
			unlock_weapon.emit(upgrade_strategy.weapon_to_unlock.display_name)


## Popup a text box describing the newly-aquired upgrade
## @param upgrade: Upgrade to show
func show_upgrade_popup(upgrade: Item) -> void:
	if !player:
		print("WARNING: Cannot show upgrade popup, since player reference is null!")
		return
	var popup: PopupMessage = (load(POPUP_MESSAGE_PATH) as PackedScene).instantiate()
	UIStyle.ignore_lighting(popup)
	popup.init(upgrade.prettyDescription(), upgrade.sprite, player.global_position)
	get_tree().root.add_child(popup)


## External function for classes (e.g., ItemDrop, CraftingRecipe) to apply an upgrade
## Does nothing if it's a unique upgrade that the player already has.
## @param upgrade: Upgrade to apply
func acquire_upgrade(upgrade: Item) -> void:
	if is_used_up(upgrade):
		return
	mark_acquired(upgrade)
	obtain_upgrade(upgrade.upgrade_strategy)
	show_upgrade_popup(upgrade)
	add_upgrade_display.emit(upgrade)
