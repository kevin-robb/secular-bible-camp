extends EntityState

var direction: Vector2


func physics_process_state(delta: float) -> void:
	if !entity.alive:
		return
	if !player.alive:
		transitioned.emit(self, "idle")
		return

	if !direction || entity.current_speed >= 0:
		direction = player.global_position - entity.global_position

	var distance: float = direction.length()
	if distance > entity.stats.chase_radius:
		transitioned.emit(self, "wander")
		return

	var accel_time: float = entity.stats.acceleration_time if entity.current_speed >= 0 else entity.stats.knockback_recovery_time
	var acceleration_step: float = entity.stats.chase_speed * (1.0 / accel_time) * delta
	if entity.current_speed < 0:
		acceleration_step *= entity.stats.friction
	var target_speed: float = entity.stats.chase_speed

	entity.current_speed = move_toward(entity.current_speed, target_speed, acceleration_step)

	entity.velocity = direction.normalized() * entity.current_speed

	if distance <= entity.stats.follow_radius:
		entity.velocity = Vector2.ZERO

	entity.move_and_slide()
