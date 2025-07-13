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
@onready var label : Label = $"../CanvasLayer/FullScreenWidth/Control/CurrentWeaponLabel"

var current_weapon_index: int = 0
var current_weapon: WeaponGun
var weapons: Array[WeaponGun]

func _ready() -> void:
	assert(weapon_stats_list.size() > 0)
	# init all weapons, and disable them by default
	for ws in weapon_stats_list:
		var wp = WeaponGun.new(ws)
		wp.process_mode = Node.PROCESS_MODE_DISABLED
		wp.visible = false
		add_child(wp)
		weapons.append(wp)
	set_current_weapon()

func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("scroll_up"):
		current_weapon_index = (current_weapon_index + 1) % weapons.size()
		set_current_weapon()
	elif Input.is_action_just_pressed("scroll_down"):
		current_weapon_index = (current_weapon_index - 1) % weapons.size()
		set_current_weapon()

func set_current_weapon() -> void:
	if current_weapon:
		current_weapon.process_mode = Node.PROCESS_MODE_DISABLED
		current_weapon.visible = false
	current_weapon = weapons[current_weapon_index]
	current_weapon.process_mode = Node.PROCESS_MODE_INHERIT
	current_weapon.visible = true
	if label:
		label.text = current_weapon.stats.display_name
