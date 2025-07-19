class_name EnemyState
extends Node
#####################################
# This is the base enemy state
# Each state will inherit from this
#####################################

signal transitioned(state: EnemyState, new_state_name: String)

@onready var enemy : Enemy = get_owner()
var player : Player


func _ready():
	player = get_tree().get_first_node_in_group("player")
	enemy.damaged.connect(on_damaged)
	player.damaged.connect(on_player_damaged)

## Setup that must be done always on entering a new state
func setup_connections_on_enter() -> void:
	if enemy.stats.interactible and enemy.interaction_area:
		enemy.interaction_area.interact = Callable(self, "on_interact")

# This is called directly when transitioning to this state
# Useful for setting up the state to be used
# In Idle, we use this function to decide how long we will idle for
func enter():
	pass


# When the state is active, this is essentially the _process() function
func process_state(_delta: float):
	pass


# When the state is active, this is essentially the _physics_process() function
func physics_process_state(_delta: float):
	pass


# Useful for cleaning up the state
# For example, clearing any timers, disconnecting any signals, etc.
func exit():
	pass


###############################################
# Non FSM-specific methods. These are utility 
# methods that may be used by multiple states. 
###############################################

# Attempts to switch to chase state if it detects the player
func try_chase() -> bool:
	if enemy.stats.ignore_player:
		return false
	if get_distance_to_player() <= enemy.stats.detection_radius:
		transitioned.emit(self, "chase")
		return true
	
	return false


func get_distance_to_player() -> float:
	return player.global_position.distance_to(enemy.global_position)


# If you wanted to replace this functionality in a state you can either:
# 1. Disconnect the signal by doing enemy.damaged.disconnect(on_damaged)
# 2. Override the on_damaged() function to do nothing
# 3. Override the _ready() function
# This is the order I would recommend personally
func on_damaged(attack: Attack):
	if enemy.stats.stunnable:
		transitioned.emit(self, "stun")
	else:
		enemy.current_speed -= attack.knockback
		# TODO add knockback direction vector to Attack struct. then can apply directly as 
		#  enemy.velocity = attack.knockback_vector
		# where the vector is in the direction of player -> enemy,
		# with magnitude attack.knockback.
		# then can change the physics process in enemy_stun.gd with simply a deceleration and move_and_slide()

## Function triggered in addition to on_damaged when the damage source is the player directly.
## e.g., this is not triggered by AOE damage.
func on_player_damaged(attack: Attack):
	if enemy.stats.stunnable:
		return
	if enemy.stats.distance_curve:
		var distance = enemy.global_position.distance_to(player.global_position)
		var impact_scale = enemy.stats.distance_curve.sample(distance / enemy.stats.distance_range)
		var scaled_knockback = -attack.knockback * impact_scale
		if abs(scaled_knockback) > 0:
			enemy.current_speed = scaled_knockback

## Function triggered when enemy is interacted with
func on_interact() -> void:
	if enemy.stats.interactible and not enemy.talking:
		transitioned.emit(self, "talking")
	
