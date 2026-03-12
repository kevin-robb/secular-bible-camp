class_name Player
extends CharacterBody2D

## Signal emitted on player death; used by high-level scene manager to open the DeathScreen
signal player_death()

@onready var floor_collision: CollisionShape2D = $FloorCollision
@onready var hit_collision: CollisionShape2D = $"Hitbox/Hit Collision"
@onready var player_movement: PlayerMovement = $PlayerMovement

## The player's inventory
var inventory : Inventory = Inventory.new()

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
var current_speed : float = 0.0


func _ready() -> void:
	Engine.time_scale = 0.1
	UpgradeManager.player = self
	InteractionManager.player = self


func _input(event: InputEvent) -> void:
	if GlobalSettings.DEVELOPER_MODE and event.is_action_pressed("dev_toggle_noclip"):
		floor_collision.disabled = !floor_collision.disabled
		print("Noclip: " + str(floor_collision.disabled))
	if GlobalSettings.DEVELOPER_MODE and event.is_action_pressed("dev_toggle_godmode"):
		hit_collision.disabled = !hit_collision.disabled
		print("Godmode: " + str(hit_collision.disabled))
	if GlobalSettings.DEVELOPER_MODE and event.is_action_pressed("dev_toggle_super_speed"):
		if player_movement.max_speed_mult == 1.0:
			player_movement.max_speed_mult = 10.0;
			print("Super speed: " + str(int(player_movement.max_speed_mult)) + "x")
		else:
			player_movement.max_speed_mult = 1.0
			print("Super speed disabled")


## Called by HealthComponent when hp reaches 0
func on_death() -> void:
	alive = false
	player_death.emit()
