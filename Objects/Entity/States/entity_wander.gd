extends EntityState

var wander_direction: Vector2
var wander_timer: Timer


func enter() -> void:
	wander_direction = Vector2.UP.rotated(deg_to_rad(randf_range(0, 360)))
	wander_timer = Timer.new()
	wander_timer.wait_time = randf_range(entity.stats.min_wander_time, entity.stats.max_wander_time)
	wander_timer.timeout.connect(on_timer_finished)
	wander_timer.autostart = true
	add_child(wander_timer)


func physics_process_state(_delta: float) -> void:
	if not entity.alive:
		return
	entity.velocity = wander_direction * entity.stats.wander_speed
	entity.move_and_slide()

	try_chase()


func on_timer_finished() -> void:
	transitioned.emit(self, "idle")


func exit() -> void:
	if wander_timer:
		wander_timer.stop()
		wander_timer.timeout.disconnect(on_timer_finished)
		wander_timer.queue_free()
		wander_timer = null
