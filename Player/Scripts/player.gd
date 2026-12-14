class_name Player
extends CharacterBody2D

## Signal emitted on player death; used by high-level scene manager to open the DeathScreen
signal player_death()
## Signal emitted when acquiring ammo
@warning_ignore("unused_signal")
signal acquire_ammo(type: Item.AMMO_TYPE, amount: int)
## Signal emitted when using food to gain health
@warning_ignore("unused_signal")
signal gain_hp_from_food(type: Item.AMMO_TYPE, amount: int)

## The player's inventory
var inventory: Inventory = Inventory.new()
# --- Stats needed for generic EntityAnimation ---
## Whether currently alive
var alive := true
## Whether currently stunned [not yet implemented for Player]
var stunned := false
## Whether currently has a dialog box [not yet implemented for Player]
var talking := false
## Whether fire button is currently held (used to slow movement speed)
var fire_button_held := false
## Whether currently firing toward mouse cursor (button held AND including cooldown)
## (used to flip animations to walk backwards)
var using_action := false
## [Optional] Animation to play while using the currently-selected action
var current_action_anim: String
## Magnitude of velocity, saved by PlayerMovement and used to decide which animation to play
var current_speed: float = 0.0

@onready var floor_collision: CollisionShape2D = $FloorCollision
@onready var hit_collision: CollisionShape2D = $"Hitbox/Hit Collision"
@onready var player_movement: PlayerMovement = $PlayerMovement


func _ready() -> void:
	Engine.time_scale = 0.1
	UpgradeManager.player = self
	InteractionManager.player = self
	# Setup console commands
	Console.add_command("give", console_give, ["item", "num"], 0,
			"Give an item/upgrade to the player: " + ", ".join(Registry.names_of(Registry.ItemID)))
	Console.add_command_autocomplete_list("give", Registry.names_of(Registry.ItemID))
	Console.add_command("noclip", toggle_noclip, [], 0, "Toggle player noclip")
	Console.add_command("godmode", toggle_godmode, [], 0, "Toggle player godmode")
	Console.add_command("speed", console_set_speed_mult, ["speed"], 0, "Set scale of player speed (default 1.0)")


## Remove commands on node exit to prevent crash if called after game ends
func _exit_tree() -> void:
	Console.remove_command("give")
	Console.remove_command("noclip")
	Console.remove_command("godmode")
	Console.remove_command("speed")


## Capture dev key inputs
func _input(event: InputEvent) -> void:
	if GlobalSettings.DEVELOPER_MODE and event.is_action_pressed("dev_toggle_noclip"):
		toggle_noclip()
	if GlobalSettings.DEVELOPER_MODE and event.is_action_pressed("dev_toggle_godmode"):
		toggle_godmode()
	if GlobalSettings.DEVELOPER_MODE and event.is_action_pressed("dev_toggle_super_speed"):
		if player_movement.max_speed_mult == 1.0:
			player_movement.max_speed_mult = 10.0
			Console.print_line("Set player speed to %sx" % player_movement.max_speed_mult)
		else:
			player_movement.max_speed_mult = 1.0
			Console.print_line("Reset player speed to 1.0x")


## Called by HealthComponent when hp reaches 0
func on_death() -> void:
	alive = false
	player_death.emit()
	SoundManager.play_sound("PlayerDeath")


## DEV function to toggle noclip
func toggle_noclip() -> void:
	floor_collision.disabled = !floor_collision.disabled
	Console.print_line("Noclip: " + str(floor_collision.disabled))


## DEV function to toggle godmode
func toggle_godmode() -> void:
	hit_collision.disabled = !hit_collision.disabled
	Console.print_line("Godmode: " + str(hit_collision.disabled))


## DEV function to set the player's speed multiplier
func console_set_speed_mult(speed_param: String) -> void:
	# Check help
	if speed_param in ["", "l", "list", "h", "help"]:
		Console.print_line("Usage: speed {mult}")
		Console.print_line("where {mult} is the player speed multiplier to set (default 1.0)")
		return
	if not speed_param.is_valid_float() or speed_param.to_float() <= 0:
		Console.print_error("Invalid [speed] argument %s" % [speed_param])
		return
	player_movement.max_speed_mult = speed_param.to_float()
	Console.print_line("Set player speed to %sx" % player_movement.max_speed_mult)


## Usage/list of valid items for the "give" console command, generated from the Registry
func _give_help_lines() -> PackedStringArray:
	var lines := PackedStringArray([
		"Usage: give {item name|id} [num]",
		"where [num] is the number to give (default 1)",
		"and {item name|id} can be any of the following:",
		"    -1    random    (random upgrade)",
	])
	for id: int in Registry.ItemID.values():
		var item: Item = Registry.get_item(id)
		var kind: String = "(upgrade)" if item and item.type == Item.TYPE.UPGRADE else ""
		lines.append("    %s    %s    %s" % [id, Registry.get_item_name(id), kind])
	return lines


## DEV function to give items/upgrades to the player via console
func console_give(item_id_param: String, num_param: String) -> void:
	# Check help
	if item_id_param in ["", "l", "list", "h", "help"]:
		for line in _give_help_lines():
			Console.print_line(line)
		return
	# Apply defaults
	if not num_param:
		num_param = "1"
	# Set number
	if not num_param.is_valid_int() or num_param.to_int() <= 0:
		Console.print_error("Invalid [num] argument %s" % [num_param])
		return
	var num: int = num_param.to_int()
	# Check random
	if item_id_param in ["-1", "rand", "random", "any"]:
		var upgrades: Array[Item] = Items.get_items_of_type(Item.TYPE.UPGRADE)
		if upgrades.is_empty():
			Console.print_error("No available upgrades to give")
			return
		var upgrade: Item = upgrades.pick_random()
		UpgradeManager.acquire_upgrade(upgrade)
		Console.print_line("Gave random upgrade %s to player" % upgrade.name)
		return
	# Find requested item in the registry
	var id: int = Registry.find_item(item_id_param)
	if id < 0:
		Console.print_error("Unknown item name or id %s (see \"give list\")" % item_id_param)
		return
	var item: Item = Registry.get_item(id)
	if item.type == Item.TYPE.UPGRADE:
		# Apply the upgrade to the player
		UpgradeManager.acquire_upgrade(item)
		Console.print_line("Gave upgrade %s to player" % item.name)
	else:
		# Give the item quantity to the player
		inventory.add_item(ItemStack.new(item, num))
		Console.print_line("Gave %s x%s to player" % [item.name, num])
