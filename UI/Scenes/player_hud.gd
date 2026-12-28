## HUD elements for the player, e.g., inventory, crafting, stats, upgrades, time, active weapon
class_name PlayerHUD
extends CanvasLayer

@onready var day_night_cycle_ui: Control = $FullScreenWidth/DayNightCycleUI
@onready var inventory_display: InventoryDisplay = $FullScreenWidth/InventoryControl/InventoryDisplay
@onready var crafting_menu: CraftingMenu = $CraftingMenu
@onready var label_fps: Label = $FullScreenWidth/Label_FPS
@onready var stats_menu_display: StatsMenuDisplay = $FullScreenWidth/StatsMenuDisplay
@onready var active_weapon_display: ActiveWeaponDisplay = $FullScreenWidth/ActiveWeaponDisplay
@onready var upgrades_display: UpgradesDisplay = $FullScreenWidth/UpgradesDisplayControl
var controls_hint: ControlsHint
## Whether HUD elements are hidden because the game is paused
var _paused: bool = false

var crafting: bool:
	get():
		return crafting_menu.crafting


func _ready() -> void:
	layer = GlobalSettings.CANVAS_LAYER_HUD # above debug overlays, below menus
	controls_hint = ControlsHint.new()
	add_child(controls_hint)
	# link display to player's inventory
	var player: Player = get_tree().get_first_node_in_group("player")
	inventory_display.display_inventory(player.inventory)
	# give required references to player's weapon controller
	var weapon_mgr: WeaponManager = player.find_child("WeaponManager")
	crafting_menu.crafting_menu_shown.connect(weapon_mgr.toggle_weapons_disabled)
	crafting_menu.crafting_menu_shown.connect(_on_crafting_menu_shown)
	weapon_mgr.init(stats_menu_display, active_weapon_display)
	# setup crafting menu to close on player death, so it doesn't get in the way of death screen
	player.player_death.connect(toggle_pause)


func _process(_delta: float) -> void:
	label_fps.visible = GlobalSettings.show_fps and not _paused
	label_fps.text = str(int(Engine.get_frames_per_second()), " fps")


## The crafting menu covers the controls hint, so only show one at a time
func _on_crafting_menu_shown(shown: bool) -> void:
	if not shown:
		await crafting_menu.animation_player.animation_finished # it's still sliding away
	controls_hint.set_crafting_menu_open(crafting_menu.crafting) # may have been reopened by now


## Toggle the crafting menu
## @param toggle: true to toggle opposite to current state,
##                false to hide it only; if already hidden, do nothing.
func toggle_crafting_menu(toggle: bool = false) -> void:
	if toggle and not crafting_menu.crafting:
		crafting_menu.show_crafting()
	elif crafting_menu.crafting:
		crafting_menu.hide_crafting()

## Flag to track the crafting status while game is paused, so it can be hidden and brought back
var crafting_but_paused: bool = false


## Called when game is paused; if crafting menu is open,
## hide it and queue it to bring back when game is unpaused
func toggle_pause(toggle_on: bool = true) -> void:
	if toggle_on and crafting:
		crafting_but_paused = true
		crafting_menu.visible = false
		#crafting_menu.hide_crafting()  # NOTE doesn't work since it uses a tween but the game itself is paused...
	elif crafting_but_paused:
		crafting_but_paused = false
		crafting_menu.visible = true
		#crafting_menu.show_crafting()
	# Also hide other HUD elements
	inventory_display.visible = not toggle_on
	stats_menu_display.visible = not toggle_on
	active_weapon_display.visible = not toggle_on
	_paused = toggle_on
	label_fps.visible = GlobalSettings.show_fps and not _paused
	day_night_cycle_ui.visible = not toggle_on
	upgrades_display.visible = not toggle_on
	controls_hint.set_hud_hidden(toggle_on)
