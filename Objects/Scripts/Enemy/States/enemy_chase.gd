extends EnemyState

var direction : Vector2

func physics_process_state(delta: float):
	if !enemy.alive:
		return
	if !player.alive:
		# TODO play some kind of celebration animation when the player is killed?
		transitioned.emit(self, "idle")
		return
	
	if !direction || enemy.current_speed >= 0:
		direction = player.global_position - enemy.global_position
	#var direction := player.global_position - enemy.global_position
	
	var distance = direction.length()
	if distance > enemy.stats.chase_radius:
		transitioned.emit(self, "wander")
		return
	
	var acceleration_step: float = enemy.chase_speed * (1.0 / enemy.acceleration_time) * delta
	if enemy.current_speed < 0:
		acceleration_step *= enemy.friction
	var target_speed: float = enemy.chase_speed
	
	enemy.current_speed = move_toward(enemy.current_speed, target_speed, acceleration_step)
	
	enemy.velocity = direction.normalized()*enemy.current_speed
	
	if distance <= enemy.stats.follow_radius:
		enemy.velocity = Vector2.ZERO
	
	enemy.move_and_slide()
