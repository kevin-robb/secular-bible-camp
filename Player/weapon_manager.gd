## Member class of the Player that owns the list of WeaponStats for all weapons,
## initializes them, switches active weapon, and handles weapon unlocks
class_name WeaponManager
extends Node

## List of all weapons. Each should be saved as a WeaponStats resource,
## and loaded into this list via the Inspector.
@export var weapon_stats_list: Array[WeaponStats]
## Reference to the Player
@onready var player: Player = get_owner()
## Stats menu in PlayerHUD, should be assigned at init
@onready var stats_menu: StatsMenuDisplay
## Weapon display in PlayerHUD, should be assigned at init
@onready var active_weapon: ActiveWeaponDisplay

## Amount of currently-held ammo of each type
var ammo_amounts: Dictionary[Item.AMMO_TYPE, int] = {
	Item.AMMO_TYPE.NONE: -1,
	Item.AMMO_TYPE.ROCK: DevSettings.current.starting_rocks,
	Item.AMMO_TYPE.ORANGE: 0,
}

var current_weapon_index: int = -1
var current_weapon: Weapon
var weapons: Array[Weapon]

## Whether the player can currently use the weapon.
## TODO This should be false while hovering over menus and such.
##      For now it is just disabled while menu is open, regardless of mouse pos.
var can_fire: bool = false


## Disable/re-enable ability to use weapons (e.g., while in menus)
func toggle_weapons_disabled(disable: bool) -> void:
	can_fire = not disable
	if can_fire:
		process_mode = Node.PROCESS_MODE_INHERIT
	else:
		process_mode = Node.PROCESS_MODE_DISABLED


func _ready() -> void:
	toggle_weapons_disabled(true)
	assert(weapon_stats_list and !weapon_stats_list.is_empty())
	var used_names: Array[String] = []
	# init all weapons, and disable them by default
	for ws: WeaponStats in weapon_stats_list:
		assert(ws.display_name not in used_names, "Multiple WeaponStats entries with identical display_name: " + ws.display_name)
		used_names.append(ws.display_name)
		if ws.unlocked and current_weapon_index < 0:
			current_weapon_index = weapons.size()
		var wp: Weapon = Weapon.new(ws)
		wp.process_mode = Node.PROCESS_MODE_DISABLED
		wp.visible = false
		add_child(wp)
		weapons.append(wp)
	assert(current_weapon_index >= 0, "No initially unlocked weapon was found")
	assert(player)
	UpgradeManager.unlock_weapon.connect(_unlock_weapon)
	player.acquire_ammo.connect(_acquire_ammo)


## Initialize by activating the starting weapon.
## Must wait on stats_menu and active_weapon_display or the HUD will not be setup correctly.
func init(stats_menu_display: StatsMenuDisplay, active_weapon_display: ActiveWeaponDisplay) -> void:
	assert(stats_menu_display)
	assert(active_weapon_display)
	stats_menu = stats_menu_display
	active_weapon = active_weapon_display
	set_current_weapon()
	toggle_weapons_disabled(false)


## Check for new keypresses to possibly change the active weapon
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("next_weapon"):
		change_current_weapon(+1)
	elif event.is_action_pressed("previous_weapon"):
		change_current_weapon(-1)


## In response to a scroll, change the active weapon
## @param scroll_dir: 1 for next, -1 for previous
func change_current_weapon(scroll_dir: int) -> void:
	assert(scroll_dir == 1 or scroll_dir == -1)
	var max_iters: int = weapons.size() # prevents infinite loop
	while max_iters > 0:
		max_iters -= 1
		current_weapon_index = (current_weapon_index + scroll_dir) % weapons.size()
		if weapons[current_weapon_index].stats.usable():
			set_current_weapon()
			return
	assert(false, "Failed to change_current_weapon(" + str(scroll_dir) + ") after looping over all weapons")


## Change the active weapon to weapons[current_weapon_index]
func set_current_weapon() -> void:
	var previous_stats: WeaponStats
	if current_weapon:
		previous_stats = current_weapon.stats
		current_weapon.process_mode = Node.PROCESS_MODE_DISABLED
		current_weapon.visible = false
	current_weapon = weapons[current_weapon_index]
	current_weapon.process_mode = Node.PROCESS_MODE_INHERIT
	current_weapon.visible = true
	# update displayed weapon
	active_weapon.stats = current_weapon.stats
	active_weapon.ammo = ammo_amounts[current_weapon.stats.ammo_type]
	# compute change to stats given previous and current stats
	stats_menu.update_stat("Damage", current_weapon.stats.damage - (previous_stats.damage if previous_stats else 0.0))
	stats_menu.update_stat("BulletSpeed", current_weapon.stats.speed - (previous_stats.speed if previous_stats else 0.0))
	stats_menu.update_stat("Piercing", current_weapon.stats.max_pierce - (previous_stats.max_pierce if previous_stats else 0))

	player.current_action_anim = current_weapon.stats.player_use_animation


## Signal handler when unlocking a new weapon: unlock it and make it the active weapon
func _unlock_weapon(wpn_name: String) -> void:
	for i in weapons.size():
		var wp: Weapon = weapons[i]
		if wp.stats.display_name == wpn_name:
			wp.stats.unlocked = true
			if wp.stats.usable() and i != current_weapon_index:
				current_weapon_index = i
				set_current_weapon()
			return
	assert(false, "Failed to unlock weapon of name: " + wpn_name)


## Signal handler when picking up ammo
func _acquire_ammo(type: Item.AMMO_TYPE, amount: int) -> void:
	assert(type != Item.AMMO_TYPE.NONE)
	ammo_amounts[type] += amount
	# if this is the active ammo type, update the display
	if type == current_weapon.stats.ammo_type:
		active_weapon.ammo = ammo_amounts[type]


## Spend ammo of the given type, and return whether successful
## @param type Ammo type; NONE for infinite-ammo weapons
## @param amount (default 1) amount of ammo to deduct
## @return false if not enough ammo of requested type, otherwise true
func spend_ammo(type: Item.AMMO_TYPE, amount: int = 1) -> bool:
	if type == Item.AMMO_TYPE.NONE:
		return true # weapon does not need ammo, always pass
	elif ammo_amounts[type] < amount:
		return false # not enough ammo
	else:
		ammo_amounts[type] -= amount
		assert(ammo_amounts[type] >= 0)
		# this must be the active ammo type, so update the display
		active_weapon.ammo = ammo_amounts[type]
		return true
