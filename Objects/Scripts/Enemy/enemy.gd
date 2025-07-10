class_name Enemy
extends CharacterBody2D

#########################################################
# I tend to keep the top level node's functionality 
# small. Here, this node is responsible for common state
# variables, passing the damaged signal around, and 
# picking a random texture on spawn.
#
# For the most part, other functionality that controls
# the enemy is handled by specific states.
#
# ex. Movement is handled by states setting velocity
# and calling move_and_slide()
########################################################

signal damaged(attack: Attack)

@export var stats: EnemyStats

var chase_speed : float
var wander_speed : float
var acceleration_time : float
var friction : float

@onready var sprite : Sprite2D = $Sprite2D
@onready var health: Health = $Health

var alive := true
var stunned := false

var current_speed := 0.0

var item_drop : PackedScene = preload("res://Objects/Scenes/item_drop.tscn")


func _ready():
	randomize()
	
	# Distribute stats where they need to be
	health.max_health = stats.max_health
	
	chase_speed = stats.chase_speed_mean + randf_range(-stats.chase_speed_variation, stats.chase_speed_variation)
	wander_speed = stats.wander_speed_mean + randf_range(-stats.wander_speed_variation, stats.wander_speed_variation)
	acceleration_time = stats.acceleration_time
	friction = stats.friction
	
	sprite.texture = stats.texture
	
	if stats.friendly:
		# make the health bar green if friendly
		$HealthBar.self_modulate = Color(0.0, 1.0, 0.0)
		# can't hurt the player, don't need a hurtbox
		$Hurtbox.queue_free()
		## TODO make an aggro system (friendly but attacks if provoked)
		##   --> will require doing something besides freeing the Hurtbox at the start here
	else:
		stats.follow_radius = 0.0  # no following for baddies :/


func on_damaged(attack: Attack) -> void:
	damaged.emit(attack)


func on_death() -> void:
	if stats.loot_table:
		for stack: ItemStack in stats.loot_table.roll_loot():
			var spawned_item : ItemDrop = item_drop.instantiate()
			spawned_item.stack = stack
			spawned_item.global_position = global_position
			get_tree().current_scene.add_child.call_deferred(spawned_item)
