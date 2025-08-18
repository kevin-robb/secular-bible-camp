extends Node2D

################################################
# This is an autoloaded node that allows you
# to spawn an enemy at mouse pos on pressing "T"
# or num keys for specific entries in list
################################################
const ENEMY_SCENE : PackedScene = preload("res://Objects/Enemy/enemy.tscn")

var enemy_stats: Array[EnemyStats] = [
	preload("res://Resources/Enemy/yellow_dino.tres"),
	preload("res://Resources/Enemy/red_dino.tres"),
	preload("res://Resources/Enemy/blue_dino.tres"),
	preload("res://Resources/Enemy/green_dino.tres"),
	preload("res://Resources/Enemy/chicken.tres"),
	preload("res://Resources/Enemy/cow.tres"),
]

## Enemies will be added to Main so y sort works
var main_node: Node2D

func _ready() -> void:
	main_node = get_tree().root.get_child(-1)

func _physics_process(_delta: float) -> void:
	for i in enemy_stats.size():
		if Input.is_action_just_pressed("spawn_" + str(i+1)):
			spawn_enemy(enemy_stats[i])
	
	if Input.is_action_just_pressed("spawn_enemy"):
		spawn_enemy(enemy_stats.pick_random())


func spawn_enemy(stats: EnemyStats, pos = null):
	var spawned_enemy : Enemy = ENEMY_SCENE.instantiate()
	spawned_enemy.stats = stats
	if pos == null:
		spawned_enemy.global_position = get_global_mouse_position()
	else:
		spawned_enemy.global_position = pos
	main_node.add_child.call_deferred(spawned_enemy)  
