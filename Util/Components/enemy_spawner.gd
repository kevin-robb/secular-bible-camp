class_name EnemySpawner
extends Node

## load()ed per instance (not preload()ed) so they are released along with the level
var entity_scene: PackedScene = load("res://Objects/Entity/entity.tscn")

var enemy_stats: Array[EntityStats] = [
	load("res://Resources/EntityStats/chicken.tres"),
	load("res://Resources/EntityStats/chicken_baby.tres"),
	load("res://Resources/EntityStats/cow.tres"),
	load("res://Resources/EntityStats/cow_baby.tres"),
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
	#for i in enemy_stats.size():
	#if Input.is_action_just_pressed("spawn_" + str(i+1)):
	#spawn_enemy(enemy_stats[i], get_global_mouse_position())
	#
	#if Input.is_action_just_pressed("spawn_enemy"):
	#spawn_enemy(enemy_stats.pick_random(), get_global_mouse_position())


## Spawn an enemy of the given type at the given position.
## @param stats Specific enemy to spawn
## @param pos Position [px] to spawn enemy at
func spawn_enemy(stats: EntityStats, pos: Vector2i) -> void:
	assert(main_node, "WorldGeneration must first call EnemySpawner.reset() and provide the main_node to attach Entity children to")
	var spawned_enemy: Entity = entity_scene.instantiate()
	spawned_enemy.stats = stats
	spawned_enemy.global_position = pos
	main_node.add_child.call_deferred(spawned_enemy)


## Randomly choose an enemy from enemy_stats to spawn
## @param pos Position [px] to spawn the enemy at
func spawn_random_enemy(pos: Vector2) -> void:
	spawn_enemy(enemy_stats.pick_random(), pos)


## Test whether the given position is valid for spawning an enemy.
## Ensures two enemies are not spawned on top of each other.
func test_position(_pos: Vector2) -> bool:
	# TODO spawn a small collision area at the position, on all collision layers/masks, and check if it intersects with anything
	return false

######## DEV #######


func _ready() -> void:
	Console.add_command("spawn", console_spawn, ["enemyID", "x", "y"], 0, "Spawn an enemy")


func console_spawn(enemy_id_param: String, x_pos_param: String, y_pos_param: String) -> void:
	# Check help
	if enemy_id_param in ["", "l", "list", "h", "help"]:
		Console.print_line("Usage: spawn {enemy name|id} [x] [y]")
		Console.print_line("where (x,y) are the coords to spawn at (default 0,0)")
		Console.print_line("and {enemy name|id} can be any of the following:")
		Console.print_line("    -1    random")
		for e in enemy_stats:
			Console.print_line("    %s    %s" % [e.id, e.name])
		return
	# Apply defaults
	if not x_pos_param:
		x_pos_param = "0"
	if not y_pos_param:
		y_pos_param = "0"
	# Set position
	if not x_pos_param.is_valid_int() or not y_pos_param.is_valid_int():
		Console.print_error("Invalid position %s, %s" % [x_pos_param, y_pos_param])
		return
	var pos: Vector2 = Vector2(x_pos_param.to_float(), y_pos_param.to_float())
	# Check random
	if enemy_id_param in ["-1", "rand", "random", "any"]:
		spawn_random_enemy(pos)
		Console.print_line("Spawned random enemy at %s" % pos)
		return
	# Find requested enemy
	for e in enemy_stats:
		if (enemy_id_param.is_valid_int() and enemy_id_param.to_int() == e.id) or \
				(not enemy_id_param.is_valid_int() and enemy_id_param == e.name):
			spawn_enemy(e, pos)
			Console.print_line("Spawned %s at %s" % [e.name, pos])
			return
	# Search failed
	Console.print_error("Unknown enemy or id %s" % enemy_id_param)


## Remove command on node exit to prevent crash if called after game ends
func _exit_tree() -> void:
	Console.remove_command("spawn")
