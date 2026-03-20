extends EnemyState

var wander_direction : Vector2

var wander_timer : Timer


# Upon moving to this state, initialize the 
# timer with a random duration.
func enter() -> void:
	wander_direction = Vector2.UP.rotated(deg_to_rad(randf_range(0, 360)))
	wander_timer = Timer.new()
	wander_timer.wait_time = randf_range(enemy.stats.min_wander_time, enemy.stats.max_wander_time)
	wander_timer.timeout.connect(on_timer_finished)
	wander_timer.autostart = true
	add_child(wander_timer)


func physics_process_state(_delta: float) -> void:
	enemy.velocity = wander_direction * enemy.stats.wander_speed
	enemy.move_and_slide()
	
	try_chase()


func on_timer_finished() -> void:
	transitioned.emit(self, "idle")


# When leaving this state (for any reason), stop timer,
# disconnect signals, and free timer
# Technically, just queue_free() would be required, but
# I like showcasing all of the options
func exit() -> void:
	wander_timer.stop()
	wander_timer.timeout.disconnect(on_timer_finished)
	wander_timer.queue_free()
	wander_timer = null
