extends EntityState

const PATH_RECALC_INTERVAL: float = 0.2
const WAYPOINT_REACHED_DIST: float = 6.0

var direction: Vector2
var _path: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0
var _recalc_timer: float = 0.0


func enter() -> void:
	_path = PackedVector2Array()
	_path_index = 0
	_recalc_timer = 0.0
	add_to_group(WorldGridVisualizer.PATH_SOURCE_GROUP)


func exit() -> void:
	_path = PackedVector2Array()
	remove_from_group(WorldGridVisualizer.PATH_SOURCE_GROUP)


## Remaining planned path (entity position -> next waypoint -> ... -> goal), for WorldGridVisualizer.
func get_debug_path() -> PackedVector2Array:
	if not entity.alive or _path.is_empty():
		return PackedVector2Array()
	var out := PackedVector2Array([entity.global_position])
	out.append_array(_path.slice(_path_index))
	return out


func physics_process_state(delta: float) -> void:
	if !entity.alive:
		return
	if !player.alive:
		transitioned.emit(self, "idle")
		return

	var to_player: Vector2 = player.global_position - entity.global_position
	var distance_to_player: float = to_player.length()
	if distance_to_player > entity.stats.chase_radius:
		transitioned.emit(self, "wander")
		return
	if entity.current_speed >= 0 and try_melee_attack(distance_to_player):
		return

	# melee attackers that only reach one way head for a spot where their attack covers the player
	var goal: Vector2 = player.global_position
	if can_melee() and entity.stats.melee_attack_targeting == EntityStats.MELEE_TARGETING.OVERLAP:
		goal = get_melee_attack_spot()
	var distance_to_goal: float = entity.global_position.distance_to(goal)

	if !direction or entity.current_speed >= 0:
		var target_pos: Vector2 = goal
		_recalc_timer -= delta
		if _recalc_timer <= 0.0:
			_recalc_timer = PATH_RECALC_INTERVAL
			var world_grid: WorldGrid = get_world_grid()
			if world_grid:
				_path = world_grid.get_path_world(entity.global_position, goal)
				_path_index = 1 if _path.size() > 1 else 0

		if not _path.is_empty() and distance_to_goal > 20.0:
			while _path_index < _path.size() - 1 and entity.global_position.distance_to(_path[_path_index]) <= WAYPOINT_REACHED_DIST:
				_path_index += 1
			if _path_index < _path.size() - 1:
				target_pos = _path[_path_index]

		direction = target_pos - entity.global_position

	var accel_time: float = entity.stats.acceleration_time if entity.current_speed >= 0 else entity.stats.knockback_recovery_time
	var acceleration_step: float = entity.stats.chase_speed * (1.0 / accel_time) * delta
	if entity.current_speed < 0:
		acceleration_step *= entity.stats.friction
	var target_speed: float = entity.stats.chase_speed

	entity.current_speed = move_toward(entity.current_speed, target_speed, acceleration_step)

	if direction.length_squared() > 0.0001:
		entity.velocity = direction.normalized() * entity.current_speed
	else:
		entity.velocity = Vector2.ZERO

	if distance_to_player <= entity.stats.follow_radius:
		entity.velocity = Vector2.ZERO
	# slow down on arrival so it doesn't overshoot the attack spot
	if goal != player.global_position and entity.current_speed > 0.0:
		var max_speed: float = distance_to_goal / maxf(delta, 0.0001)
		if entity.velocity.length() > max_speed:
			entity.velocity = entity.velocity.limit_length(max_speed)

	entity.move_and_slide()
