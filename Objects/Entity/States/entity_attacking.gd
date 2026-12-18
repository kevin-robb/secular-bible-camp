extends EntityState
## Melee attack loop, entered from Chase once a hostile entity with EntityStats.has_melee_attack gets
## within melee_attack_range of the player:
##   "start_preparing_attack" (optional, once) -> "preparing_attack" for melee_attack_windup_time
##   -> "attack" (melee_attack_area active during each hit window in melee_attack_active_frames)
##   -> player still in range: "preparing_attack" for melee_attack_cooldown, then attack again
##   -> player left: back to Chase (the "attack" animation always finishes first; the start and
##      preparing phases are interrupted as soon as the player leaves)
## "preparing_attack" falls back to "idle" if the entity doesn't have it.
## This state controls the sprite itself (Entity.attacking makes EntityAnimation stand aside).

enum Phase { START, PREPARING, ATTACKING }

var phase: Phase = Phase.START
## Time left in the PREPARING phase (wind-up or cooldown)
var _prepare_time_left: float = 0.0
var _sprite: AnimatedSprite2D
## Index into melee_attack_active_frames of the hit window the current frame is in (-1 = none)
var _active_window: int = -1
## Hit windows started so far in this swing (later ones ignore the player's invincibility)
var _windows_started: int = 0


func enter() -> void:
	entity.velocity = Vector2.ZERO
	entity.current_speed = 0.0
	entity.attacking = true
	_sprite = entity.animated_sprite_2d
	if not _sprite.animation_finished.is_connected(_on_animation_finished):
		_sprite.animation_finished.connect(_on_animation_finished)
	if not _sprite.frame_changed.is_connected(_on_frame_changed):
		_sprite.frame_changed.connect(_on_frame_changed)
	_sprite.speed_scale = 1.0
	_face_player()
	if _sprite.sprite_frames.has_animation("start_preparing_attack"):
		phase = Phase.START
		_sprite.play("start_preparing_attack")
	else:
		_start_preparing(entity.stats.melee_attack_windup_time)


func exit() -> void:
	entity.attacking = false
	entity.set_melee_hurtbox_active(false)
	if is_instance_valid(_sprite):
		if _sprite.animation_finished.is_connected(_on_animation_finished):
			_sprite.animation_finished.disconnect(_on_animation_finished)
		if _sprite.frame_changed.is_connected(_on_frame_changed):
			_sprite.frame_changed.disconnect(_on_frame_changed)


func physics_process_state(delta: float) -> void:
	if not entity.alive:
		return
	if not player.alive:
		transitioned.emit(self, "idle")
		return
	entity.velocity = Vector2.ZERO
	if phase == Phase.ATTACKING:
		return # always let the swing finish; range is checked when it ends
	if not _player_in_range():
		transitioned.emit(self, "chase")
		return
	_face_player()
	if phase == Phase.PREPARING:
		_prepare_time_left -= delta
		if _prepare_time_left <= 0.0:
			_start_attack()


func _start_preparing(duration: float) -> void:
	phase = Phase.PREPARING
	_prepare_time_left = duration
	_sprite.play("preparing_attack" if _sprite.sprite_frames.has_animation("preparing_attack") else "idle")


func _start_attack() -> void:
	phase = Phase.ATTACKING
	_active_window = -1
	_windows_started = 0
	_face_player()
	_sprite.play("attack")
	_on_frame_changed()


func _on_animation_finished() -> void:
	if not entity.alive:
		return
	match phase:
		Phase.START:
			_start_preparing(entity.stats.melee_attack_windup_time)
		Phase.ATTACKING:
			entity.set_melee_hurtbox_active(false)
			if player.alive and _player_in_range():
				_start_preparing(entity.stats.melee_attack_cooldown)
			else:
				transitioned.emit(self, "chase")


## Turn melee_attack_area on only during the hit windows of "attack"
func _on_frame_changed() -> void:
	if phase != Phase.ATTACKING or not entity.alive or _sprite.animation != &"attack":
		return
	var window: int = _window_at(_sprite.frame)
	if window == _active_window:
		return
	_active_window = window
	# off first, even between back-to-back windows, so a player already inside the area gets hit again
	entity.set_melee_hurtbox_active(false)
	if window >= 0:
		_enable_window(window, _windows_started > 0)
		_windows_started += 1


## Turn the area back on for a hit window after the physics server has seen it turned off
func _enable_window(window: int, follow_up: bool) -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if phase == Phase.ATTACKING and _active_window == window and entity.alive:
		entity.set_melee_hurtbox_active(true, follow_up)


## Index of the hit window containing an "attack" frame, or -1
func _window_at(frame: int) -> int:
	var windows: Array[Vector2i] = entity.stats.melee_attack_active_frames
	var last_frame: int = _sprite.sprite_frames.get_frame_count("attack") - 1
	for i in windows.size():
		var last: int = windows[i].y if windows[i].y >= 0 else last_frame
		if frame >= windows[i].x and frame <= last:
			return i
	return -1


func _player_in_range() -> bool:
	if entity.stats.melee_attack_targeting == EntityStats.MELEE_TARGETING.DISTANCE:
		return get_distance_to_player() <= entity.stats.melee_attack_range * EntityStats.MELEE_LEAVE_RANGE_MULT
	if entity.melee_area_overlaps(get_player_hit_shape()):
		return true
	# not covered from here; allow a little slack before giving up to reposition
	var hit_shape: CollisionShape2D = get_player_hit_shape()
	if not hit_shape:
		return false
	var spots: Array[Vector2] = entity.get_melee_attack_spots(hit_shape.global_position)
	var spot: Vector2 = spots[1] if entity.melee_mirrored_toward(hit_shape.global_position) else spots[0]
	return entity.global_position.distance_to(spot) <= entity.stats.melee_reposition_distance


## Turn the sprite (and the melee area) towards the player
func _face_player() -> void:
	if absf(player.global_position.x - entity.global_position.x) > 1.0:
		_sprite.flip_h = entity.melee_mirrored_toward(player.global_position)
	entity.set_melee_hurtbox_mirrored(_sprite.flip_h) # area is drawn for the unflipped sprite
