extends CanvasLayer
## HUD elements for the player, e.g., inventory, crafting, stats, upgrades, time, active weapon
class_name PlayerHUD

@onready var inventory_display: Control = $FullScreenWidth/InventoryControl/InventoryDisplay
@onready var crafting_menu: Control = $CraftingMenu
@onready var label_fps: Label = $FullScreenWidth/Label_FPS
@onready var stats_menu_display: Control = $FullScreenWidth/StatsMenuDisplay
@onready var active_weapon_display: ActiveWeaponDisplay = $FullScreenWidth/ActiveWeaponDisplay

var crafting :
	get():
		return crafting_menu.crafting

func _ready():
	# link display to player's inventory
	var player: Player = get_tree().get_first_node_in_group("player")
	inventory_display.display_inventory(player.inventory)
	# give required references to player's weapon controller
	var weapon_mgr: WeaponManager = player.find_child("WeaponManager")
	crafting_menu.crafting_menu_shown.connect(weapon_mgr.toggle_weapons_disabled)
	weapon_mgr.init(stats_menu_display, active_weapon_display)

func _process(_delta: float) -> void:
	label_fps.text = str(int(Engine.get_frames_per_second()), " fps")

## Toggle the crafting menu
## @param toggle: true to toggle opposite to current state,
##                false to hide it only; if already hidden, do nothing.
func toggle_crafting_menu(toggle: bool = false) -> void:
	if toggle and not crafting_menu.crafting:
		crafting_menu.show_crafting()
	elif crafting_menu.crafting:
		crafting_menu.hide_crafting()
