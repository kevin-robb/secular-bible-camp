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


func on_hitbox_damaged(attack: Attack) -> void:
	damaged.emit(attack)


func on_death() -> void:
	alive = false
