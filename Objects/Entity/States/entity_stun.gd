extends EntityState

var timer: Timer


func enter() -> void:
	entity.velocity = Vector2.ZERO
	entity.snap_to_pixel()
	entity.current_speed = 0.0
	timer = Timer.new()
	timer.wait_time = entity.stats.stun_time
	timer.autostart = true
	timer.timeout.connect(on_timer_finished)
	add_child(timer)
	entity.stunned = true


func exit() -> void:
	if timer:
		timer.stop()
		timer.timeout.disconnect(on_timer_finished)
		timer.queue_free()
		timer = null
	entity.stunned = false


func on_timer_finished() -> void:
	if !try_chase():
		transitioned.emit(self, "chase")
