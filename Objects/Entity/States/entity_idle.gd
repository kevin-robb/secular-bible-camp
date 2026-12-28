extends EntityState

var idle_timer: Timer


func enter() -> void:
	entity.velocity = Vector2.ZERO
	entity.snap_to_pixel()
	if not entity.stats.can_move:
		return

	idle_timer = Timer.new()
	idle_timer.wait_time = randi_range(DevSettings.current.enemy_idle_time_min, maxi(DevSettings.current.enemy_idle_time_min, DevSettings.current.enemy_idle_time_max))
	idle_timer.timeout.connect(on_timeout)
	idle_timer.autostart = true
	add_child(idle_timer)


func on_timeout() -> void:
	transitioned.emit(self, "wander")


func physics_process_state(_delta: float) -> void:
	try_chase()


func exit() -> void:
	if idle_timer:
		idle_timer.stop()
		idle_timer.timeout.disconnect(on_timeout)
		idle_timer.queue_free()
		idle_timer = null
