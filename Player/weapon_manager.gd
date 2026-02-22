extends Node
class_name WeaponManager
##########################################################
# This is the player's weapon manager.
# It will own the list of WeaponStats for all weapons,
# init all weapons, and switch which is active based
# on key inputs from player.
##########################################################

## List of all weapons. Each should be saved as a WeaponStats resource,
## and loaded into this list via the Inspector.
@export var weapon_stats_list: Array[WeaponStats]

@onready var player : Player = get_owner()
@onready var label: Label # = $"../CanvasLayer/FullScreenWidth/InventoryControl/CurrentWeaponLabel"
@onready var stats_menu: Control = $"../CanvasLayer/FullScreenWidth/StatsMenuDisplay"
@onready var active_weapon_display: ActiveWeaponDisplay = $"../CanvasLayer/FullScreenWidth/ActiveWeaponDisplay"

var current_weapon_index: int = -1
var current_weapon: Weapon
var weapons: Array[Weapon]

func _ready() -> void:
	assert(weapon_stats_list and !weapon_stats_list.is_empty())
	var used_names: Array[String] = []
	# init all weapons, and disable them by default
	for ws in weapon_stats_list:
		assert(ws.display_name not in used_names, "Multiple WeaponStats entries with identical display_name: " + ws.display_name)
		used_names.append(ws.display_name)
		if ws.unlocked and current_weapon_index < 0:
			current_weapon_index = weapons.size()
		var wp = Weapon.new(ws)
		wp.process_mode = Node.PROCESS_MODE_DISABLED
		wp.visible = false
		add_child(wp)
		weapons.append(wp)
	assert(current_weapon_index >= 0, "No initially unlocked weapon was found")
	if stats_menu: await stats_menu.ready
	if active_weapon_display: await active_weapon_display.ready
	set_current_weapon()

	assert(player)
	UpgradeManager.unlock_weapon.connect(_unlock_weapon)

## Check for new keypresses to possibly change the active weapon
func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("next_weapon"):
		change_current_weapon(+1)
	elif Input.is_action_just_pressed("previous_weapon"):
		change_current_weapon(-1)

## In response to a scroll, change the active weapon
## @param scroll_dir: 1 for next, -1 for previous
func change_current_weapon(scroll_dir: int) -> void:
	assert(scroll_dir == 1 or scroll_dir == -1)
	var max_iters := weapons.size()  # prevents infinite loop
	while max_iters > 0:
		max_iters -= 1
		current_weapon_index = (current_weapon_index + scroll_dir) % weapons.size()
		if weapons[current_weapon_index].stats.unlocked:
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
	#if label:
		#label.text = current_weapon.stats.display_name
	if active_weapon_display:
		active_weapon_display.stats = current_weapon.stats
	if stats_menu:
		# compute change to stats given previous and current stats
		stats_menu.update_stat("Damage", current_weapon.stats.damage - (previous_stats.damage if previous_stats else 0.0))
		stats_menu.update_stat("BulletSpeed", current_weapon.stats.speed - (previous_stats.speed if previous_stats else 0.0))
		stats_menu.update_stat("Piercing", current_weapon.stats.max_pierce - (previous_stats.max_pierce if previous_stats else 0))
	
	player.current_action_anim = current_weapon.stats.player_use_animation

func _unlock_weapon(wpn_name: String) -> void:
	for wp in weapons:
		if wp.stats.display_name == wpn_name:
			wp.stats.unlocked = true
			return
	assert(false, "Failed to unlock weapon of name: " + wpn_name)
