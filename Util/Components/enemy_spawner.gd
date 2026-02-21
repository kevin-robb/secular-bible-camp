class_name EnemySpawner
extends Node

const ENEMY_SCENE : PackedScene = preload("res://Objects/Enemy/enemy.tscn")

var enemy_stats: Array[EnemyStats] = [
	#preload("res://Resources/Enemy/yellow_dino.tres"),
	#preload("res://Resources/Enemy/red_dino.tres"),
	#preload("res://Resources/Enemy/blue_dino.tres"),
	#preload("res://Resources/Enemy/green_dino.tres"),
	preload("res://Resources/Enemy/chicken.tres"),
	preload("res://Resources/Enemy/chicken_baby.tres"),
	preload("res://Resources/Enemy/cow.tres"),
	preload("res://Resources/Enemy/cow_baby.tres"),
]

## Enemies will be added to Main so y sort works
@onready var main_node: Node

## Init/Reset the node, by assigning the parent of all enemies, and clearing all existing enemies.
func reset(node: Node) -> void:
	assert(node)
	# clear all previously spawned enemies
	if main_node:
		for c in main_node.get_children():
			if c is Enemy:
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
func spawn_enemy(stats: EnemyStats, pos: Vector2i):
	assert(main_node, "WorldGeneration must first call EnemySpawner.reset() and provide the main_node to attach Enemy children to")
	var spawned_enemy : Enemy = ENEMY_SCENE.instantiate()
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
