extends EntityState

var wander_direction: Vector2
var wander_timer: Timer


func enter() -> void:
	wander_direction = _pick_walkable_direction()
	wander_timer = Timer.new()
	wander_timer.wait_time = randf_range(entity.stats.min_wander_time, entity.stats.max_wander_time)
	wander_timer.timeout.connect(on_timer_finished)
	wander_timer.autostart = true
	add_child(wander_timer)


func _pick_walkable_direction() -> Vector2:
	var world_grid: WorldGrid = get_world_grid()
	var fallback := Vector2.UP.rotated(deg_to_rad(randf_range(0, 360)))
	if not world_grid:
		return fallback
	for _i in range(8):
		var candidate := Vector2.UP.rotated(deg_to_rad(randf_range(0, 360)))
		var ahead_cell: Vector2i = world_grid.world_to_cell(entity.global_position + candidate * 20.0)
		if world_grid.is_walkable(ahead_cell):
			return candidate
	return fallback


func physics_process_state(_delta: float) -> void:
	if not entity.alive:
		return
	var world_grid: WorldGrid = get_world_grid()
	if world_grid:
		var ahead_cell: Vector2i = world_grid.world_to_cell(entity.global_position + wander_direction * 12.0)
		if not world_grid.is_walkable(ahead_cell):
			wander_direction = _pick_walkable_direction()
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
