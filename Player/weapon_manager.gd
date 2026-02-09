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

var current_weapon_index: int = 0
var current_weapon: Weapon
var weapons: Array[Weapon]

func _ready() -> void:
	assert(weapon_stats_list and !weapon_stats_list.is_empty())
	var used_names: Array[String] = []
	# init all weapons, and disable them by default
	for ws in weapon_stats_list:
		assert(ws.display_name not in used_names, "Multiple WeaponStats entries with identical display_name: " + ws.display_name)
		used_names.append(ws.display_name)
		var wp = Weapon.new(ws)
		wp.process_mode = Node.PROCESS_MODE_DISABLED
		wp.visible = false
		add_child(wp)
		weapons.append(wp)
	if stats_menu: await stats_menu.ready
	if active_weapon_display: await active_weapon_display.ready
	set_current_weapon()

func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("scroll_up"):
		current_weapon_index = (current_weapon_index + 1) % weapons.size()
		set_current_weapon()
	elif Input.is_action_just_pressed("scroll_down"):
		current_weapon_index = (current_weapon_index - 1) % weapons.size()
		set_current_weapon()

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
