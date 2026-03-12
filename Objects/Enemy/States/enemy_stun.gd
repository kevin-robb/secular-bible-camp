extends EnemyState

var timer : Timer

# Upon moving to this state, initialize timer and stun enemy
func enter() -> void:
	# no moving while stunned
	enemy.velocity = Vector2.ZERO
	enemy.current_speed = 0.0
	# init stun timer
	timer = Timer.new()
	timer.wait_time = enemy.stats.stun_time
	timer.autostart = true
	timer.timeout.connect(on_timer_finished)
	add_child(timer)
	enemy.stunned = true


# Upon leaving this state, clear and free all
# state relevant stuff
func exit() -> void:
	timer.stop()
	timer.timeout.disconnect(on_timer_finished)
	timer.queue_free()
	timer = null
	enemy.stunned = false


func on_timer_finished() -> void:
	# stay in the stun state until velocity recovers to 0
	#if enemy.current_speed < 0.0:
		#timer.start()
		#return
	if !try_chase():
		transitioned.emit(self, "chase")
