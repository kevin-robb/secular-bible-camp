class_name Player
extends CharacterBody2D

signal damaged

@export var inventory_ui : Control
## All player-level upgrade Strategies obtained so far
var upgrades : Array[BaseBulletStrategy] = []
var alive := true
var inventory : Inventory = Inventory.new()
@onready var player_sprite: Sprite2D = $PlayerSprite
@onready var crafting_menu: Control = $CanvasLayer/CraftingMenu
@onready var label_fps: Label = $CanvasLayer/FullScreenWidth/Label_FPS
@onready var stats_menu: Control = $CanvasLayer/FullScreenWidth/StatsMenuDisplay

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


func on_damaged(attack: Attack) -> void:
	damaged.emit(attack)


func on_death() -> void:
	alive = false


## Signal emitted from Player to Health to indicate a max health upgrade (or downgrade)
signal change_max_health(max_health_increase: float)

# TODO kind of need to have all the main stats controlled in one 
# place to make handling upgrades and updating the stats display less annoying
var total_piercing: int = 1
var total_extra_damage: float = 0.0

func obtain_upgrade(upgrade_strategy: BaseUpgradeStrategy) -> void:
	if upgrade_strategy is BaseBulletStrategy:
		upgrades.append(upgrade_strategy)
		# update stats display
		if upgrade_strategy is DamageBulletStrategy:
			total_extra_damage += upgrade_strategy.extra_damage
			stats_menu.update_stat("Damage", total_extra_damage)
		elif upgrade_strategy is PierceBulletStrategy:
			total_piercing += 1
			stats_menu.update_stat("Piercing", total_piercing)
			
	else:  # player upgrade
		if upgrade_strategy is PlayerHealthStrategy:
			change_max_health.emit(upgrade_strategy.max_health_increase)
			#stats_menu.update_stat("Health", max_health)
		elif upgrade_strategy is PlayerSpeedStrategy:
			pass
