class_name EntityState
extends Node
## Base state for EntityStateMachine.

signal transitioned(state: EntityState, new_state_name: String)

@onready var entity: Entity = get_owner()
var player: Player


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	var hitbox: Hitbox = entity.find_child("Hitbox")
	if hitbox:
		hitbox.damaged.connect(on_damaged)


func enter() -> void:
	pass


func process_state(_delta: float) -> void:
	pass


func physics_process_state(_delta: float) -> void:
	pass


func exit() -> void:
	pass


## Attempts to switch to chase state if the entity moves and detects the player
func try_chase() -> bool:
	if not entity.stats.can_move or entity.stats.player_response == EntityStats.PLAYER_RESPONSE.IGNORE:
		return false
	# TODO add entity state for FLEE
	if get_distance_to_player() <= entity.stats.detection_radius:
		transitioned.emit(self, "chase")
		return true

	return false


## Attempts to switch to the attacking state if this is a hostile melee entity within attack range
func try_melee_attack(distance_to_player: float) -> bool:
	if not entity.stats.has_melee_attack or not entity.aggro or not entity.stats.melee_attack_area:
		return false
	if distance_to_player <= entity.stats.melee_attack_range:
		transitioned.emit(self, "attacking")
		return true
	return false


func get_distance_to_player() -> float:
	return player.global_position.distance_to(entity.global_position)


func get_world_grid() -> WorldGrid:
	var world_gen: Node = get_tree().get_first_node_in_group("world_generation")
	if world_gen:
		return world_gen.get("world_grid") as WorldGrid
	return null


func on_damaged(attack: Attack) -> void:
	if not entity.stats.can_move or not entity.alive:
		return
	if entity.stats.stunnable:
		transitioned.emit(self, "stun")
	else:
		if entity.stats.distance_curve:
			var distance: float = entity.global_position.distance_to(player.global_position)
			var impact_scale: float = entity.stats.distance_curve.sample(distance / entity.stats.distance_range)
			var scaled_knockback: float = -attack.knockback * impact_scale
			if abs(scaled_knockback) > 0:
				entity.current_speed = scaled_knockback


## Function triggered when entity is interacted with in TALK mode
func on_interact() -> void:
	if entity.stats.interactible and entity.stats.interact_behavior == EntityStats.INTERACT_BEHAVIOR.TALK and not entity.talking:
		transitioned.emit(self, "talking")
