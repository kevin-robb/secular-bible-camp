class_name EnemySpawner
extends Node

## load()ed per instance (not preload()ed) so it's released along with the level
var entity_scene: PackedScene = load("res://Objects/Entity/entity.tscn")

## Enemies that spawn_random_enemy() picks from
@export var enemies: Array[Registry.EntityID] = [
	Registry.EntityID.CHICKEN,
	Registry.EntityID.CHICKEN_BABY,
	Registry.EntityID.COW,
	Registry.EntityID.COW_BABY,
]

## Enemies will be added to Main so y sort works
@onready var main_node: Node


## Init/Reset the node, by assigning the parent of all enemies, and clearing all existing enemies.
func reset(node: Node) -> void:
	assert(node)
	# clear all previously spawned enemies
	if main_node:
		for c in main_node.get_children():
			if c is Entity and c.stats and c.stats.can_move:
				c.queue_free()
	# assign the new parent node
	main_node = node

	#func _physics_process(_delta: float) -> void:
	#for i in enemies.size():
	#if Input.is_action_just_pressed("spawn_" + str(i+1)):
	#spawn_enemy(enemies[i], get_global_mouse_position())
	#
	#if Input.is_action_just_pressed("spawn_enemy"):
	#spawn_enemy(enemies.pick_random(), get_global_mouse_position())


## Spawn an enemy of the given type at the given position.
## @param stats Specific enemy to spawn
## @param pos Position [px] to spawn enemy at
func spawn_enemy(stats: EntityStats, pos: Vector2) -> void:
	assert(main_node, "WorldGeneration must first call EnemySpawner.reset() and provide the main_node to attach Entity children to")
	var spawned_enemy: Entity = entity_scene.instantiate()
	spawned_enemy.stats = stats
	spawned_enemy.global_position = pos
	main_node.add_child.call_deferred(spawned_enemy)


## Randomly choose an enemy from enemies to spawn
## @param pos Position [px] to spawn the enemy at
func spawn_random_enemy(pos: Vector2) -> void:
	if not enemies.is_empty():
		spawn_enemy(Registry.get_entity_stats(enemies.pick_random()), pos)


## Test whether the given position is valid for spawning an enemy.
## Ensures two enemies are not spawned on top of each other.
func test_position(_pos: Vector2) -> bool:
	# TODO spawn a small collision area at the position, on all collision layers/masks, and check if it intersects with anything
	return false

######## DEV #######


func _ready() -> void:
	var names: PackedStringArray = Registry.names_of(Registry.EntityID)
	Console.add_command("spawn", console_spawn, ["entity", "x", "y"], 0,
			"Spawn an entity (at the player, or at x y): random, " + ", ".join(names))
	Console.add_command_autocomplete_list("spawn", names)


func console_spawn(entity_param: String, x_pos_param: String, y_pos_param: String) -> void:
	# Check help
	if entity_param in ["", "l", "list", "h", "help"]:
		Console.print_line("Usage: spawn {entity name|id} [x y]")
		Console.print_line("where (x,y) are the coords to spawn at (default: the player's position)")
		Console.print_line("and {entity name|id} can be any of the following:")
		Console.print_line("    -1    random    (random enemy)")
		for id: int in Registry.EntityID.values():
			Console.print_line("    %s    %s" % [id, Registry.get_entity_name(id)])
		return
	# Position: given, else the player's
	var pos: Vector2
	if x_pos_param or y_pos_param:
		if not x_pos_param.is_valid_float() or not y_pos_param.is_valid_float():
			Console.print_error("Invalid position %s, %s (give both x and y)" % [x_pos_param, y_pos_param])
			return
		pos = Vector2(x_pos_param.to_float(), y_pos_param.to_float())
	else:
		var player: Node2D = get_tree().get_first_node_in_group("player")
		pos = player.global_position if player else Vector2.ZERO
	# Check random
	if entity_param in ["-1", "rand", "random", "any"]:
		spawn_random_enemy(pos)
		Console.print_line("Spawned random enemy at %s" % pos)
		return
	# Find requested entity in the registry
	var id: int = Registry.find_entity(entity_param)
	if id < 0:
		Console.print_error("Unknown entity name or id %s (see \"spawn list\")" % entity_param)
		return
	spawn_enemy(Registry.get_entity_stats(id), pos)
	Console.print_line("Spawned %s at %s" % [Registry.get_entity_name(id), pos])


## Remove command on node exit to prevent crash if called after game ends
func _exit_tree() -> void:
	Console.remove_command("spawn")
