extends EntityState
## Melee attack loop, entered from Chase once a hostile entity with EntityStats.has_melee_attack gets
## within melee_attack_range of the player:
##   "start_preparing_attack" (optional, once) -> "preparing_attack" for melee_attack_windup_time
##   -> "attack" (melee_attack_area active during melee_attack_active_frames)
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
## Whether the entity faces left (mirrored relative to its sprite sheet's facing)
var _facing_left: bool = false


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


## Turn melee_attack_area on only during melee_attack_active_frames of "attack"
func _on_frame_changed() -> void:
	if phase != Phase.ATTACKING or not entity.alive or _sprite.animation != &"attack":
		return
	var frames: Vector2i = entity.stats.melee_attack_active_frames
	var last: int = frames.y if frames.y >= 0 else _sprite.sprite_frames.get_frame_count("attack") - 1
	entity.set_melee_hurtbox_active(_sprite.frame >= frames.x and _sprite.frame <= last)


func _player_in_range() -> bool:
	return get_distance_to_player() <= entity.stats.melee_attack_range * EntityStats.MELEE_LEAVE_RANGE_MULT


## Turn the sprite (and the melee area) towards the player
func _face_player() -> void:
	var dx: float = player.global_position.x - entity.global_position.x
	if absf(dx) > 1.0:
		_facing_left = dx < 0.0
	var default_facing_left: bool = entity.entity_animation.default_facing_left if is_instance_valid(entity.entity_animation) else false
	_sprite.flip_h = _facing_left != default_facing_left
	entity.set_melee_hurtbox_mirrored(_sprite.flip_h) # area is drawn for the unflipped sprite
