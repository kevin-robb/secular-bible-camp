class_name Player
extends CharacterBody2D

@export var DEV_CONTROLS_ENABLED := true

@export var inventory_ui : Control
var inventory : Inventory = Inventory.new()
@onready var crafting_menu: Control = $CanvasLayer/CraftingMenu
@onready var label_fps: Label = $CanvasLayer/FullScreenWidth/Label_FPS
@onready var floor_collision: CollisionShape2D = $FloorCollision
@onready var hit_collision: CollisionShape2D = $"Hitbox/Hit Collision"

# --- Stats needed for generic EntityAnimation ---
## Whether currently alive
var alive := true
## Whether currently stunned [not yet implemented for Player]
var stunned := false
## Whether currently has a dialog box [not yet implemented for Player]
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
	UpgradeManager.player = self
	InteractionManager.player = self


func _process(_delta: float) -> void:
	label_fps.text = str(int(Engine.get_frames_per_second()), " fps")
	if DEV_CONTROLS_ENABLED and Input.is_action_just_pressed("ui_focus_next"):
		toggle_crafting_menu(true)
	if DEV_CONTROLS_ENABLED and Input.is_action_just_pressed("toggle_noclip"):
			floor_collision.disabled = !floor_collision.disabled
			print("Noclip: " + str(floor_collision.disabled))
	if DEV_CONTROLS_ENABLED and Input.is_action_just_pressed("toggle_godmode"):
			hit_collision.disabled = !hit_collision.disabled
			print("Godmode: " + str(hit_collision.disabled))

## Toggle the crafting menu
## @param toggle: true to toggle opposite to current state,
##				false to hide it only; if already hidden, do nothing.
func toggle_crafting_menu(toggle: bool = false) -> void:
	if toggle and not crafting_menu.crafting:
		crafting_menu.show_crafting()
	elif crafting_menu.crafting:
		crafting_menu.hide_crafting()


## Called by HealthComponent when hp reaches 0
func on_death() -> void:
	alive = false
