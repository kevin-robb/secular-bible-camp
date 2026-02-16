class_name Player
extends CharacterBody2D

signal damaged

@export var inventory_ui : Control
## All player-level upgrade Strategies obtained so far
@export var upgrades : Array[BaseBulletStrategy] = []
var inventory : Inventory = Inventory.new()
@onready var crafting_menu: Control = $CanvasLayer/CraftingMenu
@onready var label_fps: Label = $CanvasLayer/FullScreenWidth/Label_FPS
@onready var stats_menu: Control = $CanvasLayer/FullScreenWidth/StatsMenuDisplay
@onready var upgrades_display: Control = $CanvasLayer/FullScreenWidth/UpgradesDisplayControl
@onready var floor_collision: CollisionShape2D = $FloorCollision
@onready var hit_collision: CollisionShape2D = $"Hitbox/Hit Collision"

# --- Stats needed for generic EntityAnimation ---
## Whether currently alive
var alive := true
## Whether currently stunned
var stunned := false
## Whether currently has a dialog box
var talking := false
## Whether currently firing toward mouse cursor (used to flip animations to walk backwards)
var using_action := false
## [Optional] Animation to play while using the currently-selected action
var current_action_anim: String
## Magnitude of velocity, saved by PlayerMovement and used to decide which animation to play
var current_speed := 0.0

var crafting :
	get():
		return crafting_menu.crafting


func _ready():
	Engine.time_scale = 0.1
	inventory_ui.display_inventory(inventory)


func _process(_delta: float) -> void:
	label_fps.text = str(int(Engine.get_frames_per_second()), " fps")
	if Input.is_action_just_pressed("ui_focus_next"):
		if crafting_menu.crafting:
			crafting_menu.hide_crafting()
		else:
			crafting_menu.show_crafting()
	if Input.is_action_just_pressed("toggle_noclip"):
			floor_collision.disabled = !floor_collision.disabled
			print("Noclip: " + str(floor_collision.disabled))
	if Input.is_action_just_pressed("toggle_godmode"):
			hit_collision.disabled = !hit_collision.disabled
			print("Godmode: " + str(hit_collision.disabled))


func on_damaged(attack: Attack) -> void:
	damaged.emit(attack)


func on_death() -> void:
	alive = false


## Signal emitted from Player to Health to indicate a max health upgrade (or downgrade)
signal change_max_health(max_health_increase: float)
## Signal emitted from Player to player_movement.gd to indicate a max speed upgrade (or downgrade)
signal change_max_speed(max_speed_increase: float)
## Signal emitted from Player to player_movement.gd to indicate a dash-related upgrade (or downgrade)
signal change_dash_stats(dash_enabled: bool)
## Signal emitted from Player to weapon_manager.gd to unlock the weapon of given display_name
signal unlock_weapon(wpn_name: String)

func obtain_upgrade(upgrade_strategy: BaseUpgradeStrategy) -> void:
	if upgrade_strategy is BaseBulletStrategy:
		# add to list of upgrades applied to each bullet when fired
		upgrades.append(upgrade_strategy)
		# update stats display
		if upgrade_strategy is DamageBulletStrategy:
			stats_menu.update_stat("Damage", upgrade_strategy.extra_damage)
		elif upgrade_strategy is PierceBulletStrategy:
			stats_menu.update_stat("Piercing", upgrade_strategy.extra_pierce)
			
	else:  # player upgrade
		if upgrade_strategy is PlayerHealthStrategy:
			change_max_health.emit(upgrade_strategy.max_health_increase)
			stats_menu.update_stat("Health", upgrade_strategy.max_health_increase)
		elif upgrade_strategy is PlayerSpeedStrategy:
			change_max_speed.emit(upgrade_strategy.speed_increase)
			stats_menu.update_stat("PlayerSpeed", upgrade_strategy.speed_increase)
		elif upgrade_strategy is PlayerDashStrategy:
			change_dash_stats.emit(true)
		elif upgrade_strategy is WeaponUnlockStrategy:
			unlock_weapon.emit(upgrade_strategy.weapon_to_unlock.display_name)

const POPUP_MESSAGE = preload("res://UI/Scenes/popup_message.tscn")

## Popup a text box describing the newly-aquired upgrade
func show_upgrade_popup(upgrade: Item) -> void:
	var popup: PopupMessage = POPUP_MESSAGE.instantiate()
	popup.init(upgrade.item_name + "\n" + upgrade.description, upgrade.sprite, global_position)
	get_tree().root.add_child(popup)
