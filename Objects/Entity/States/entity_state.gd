class_name EntityState
extends Node
## Base state for EntityStateMachine.

signal transitioned(state: EntityState, new_state_name: String)

@onready var entity: Entity = get_owner()
var player: Player
var _player_hit_shape: CollisionShape2D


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


## Whether this is a hostile melee entity that can attack the player
func can_melee() -> bool:
	return entity.stats.has_melee_attack and entity.aggro and entity.stats.melee_attack_area != null


## Attempts to switch to the attacking state if this melee entity is in position to hit the player
func try_melee_attack(distance_to_player: float) -> bool:
	if not can_melee():
		return false
	var in_position: bool
	if entity.stats.melee_attack_targeting == EntityStats.MELEE_TARGETING.DISTANCE:
		in_position = distance_to_player <= entity.stats.melee_attack_range
	else:
		in_position = entity.melee_area_overlaps(get_player_hit_shape())
	if in_position:
		transitioned.emit(self, "attacking")
	return in_position


## The player's hitbox shape (what melee attacks need to cover)
func get_player_hit_shape() -> CollisionShape2D:
	if not is_instance_valid(_player_hit_shape):
		var player_hitbox: Node = player.find_child("Hitbox", false)
		if player_hitbox:
			for c in player_hitbox.get_children():
				if c is CollisionShape2D:
					_player_hit_shape = c
					break
	return _player_hit_shape


## The best of the spots where this melee entity's attack would cover the player (preferring walkable
## spots, then the closest), or the player's position if there's no hitbox to aim for
func get_melee_attack_spot() -> Vector2:
	var hit_shape: CollisionShape2D = get_player_hit_shape()
	if not hit_shape:
		return player.global_position
	var world_grid: WorldGrid = get_world_grid()
	var best: Vector2 = player.global_position
	var best_score: float = INF
	for spot: Vector2 in entity.get_melee_attack_spots(hit_shape.global_position):
		var score: float = entity.global_position.distance_to(spot)
		if world_grid and not world_grid.is_walkable(world_grid.world_to_cell(spot)):
			score += 100000.0 # only if neither side is walkable
		if score < best_score:
			best_score = score
			best = spot
	return best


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
