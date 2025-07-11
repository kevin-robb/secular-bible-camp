extends EnemyState


var timer : Timer

## Curve that represents how much the unit should be affected by knockback when
## the player gets hit
@export var distance_curve : Curve
## Scale of distance curve, 1 in distance curve is equal to this many units
@export var distance_range := 50.0
@export var player_knockback_power := 50.0


# Upon moving to this state, initialize timer
# and stun enemy
func enter():
	timer = Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(on_timer_finished)
	add_child(timer)
	enemy.stunned = true


# Upon leaving this state, clear and free all
# state relevant stuff
func exit():
	timer.stop()
	timer.timeout.disconnect(on_timer_finished)
	timer.queue_free()
	timer = null
	enemy.stunned = false


func on_timer_finished():
	# stay in the stun state until velocity recovers to 0
	if enemy.current_speed < 0.0:
		timer.start()
		return
	if !try_chase():
		transitioned.emit(self, "chase")

func physics_process_state(delta: float):
	pass
	#
	#var distance = enemy.global_position.distance_to(player.global_position)
	#
	#var impact_scale = distance_curve.sample(distance / distance_range)
	#var scaled_knockback = -player_knockback_power*impact_scale
	#
	#if abs(scaled_knockback) > 0:
		#enemy.current_speed = scaled_knockback
	#
	#enemy.move_and_slide()

	var direction := player.global_position - enemy.global_position
	
	var knockback_recovery_time: float = enemy.acceleration_time / 1.5
	
	#var acceleration_step: float = enemy.chase_speed * (1.0 / enemy.acceleration_time) * delta
	var acceleration_step: float = enemy.chase_speed * (1.0 / knockback_recovery_time) * delta
	if enemy.current_speed < 0:
		acceleration_step *= enemy.friction
	var target_speed: float = enemy.chase_speed
	
	enemy.current_speed = move_toward(enemy.current_speed, target_speed, acceleration_step)
	
	enemy.velocity = direction.normalized()*enemy.current_speed
	print(enemy.current_speed)
	
	# stop moving when speed recovers from knockback
	if enemy.current_speed < 0.0:
		enemy.move_and_slide()
