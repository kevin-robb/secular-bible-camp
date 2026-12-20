## Class to perform basic animation via AnimatedSprite2D control for entity or player
class_name EntityAnimation
extends Node

## Reference to AnimatedSprite2D for this entity
@export var animated_sprite_2d: AnimatedSprite2D
## Reference to PlayerCamera, if this is the player. Leave unset for non-player
@export var player_camera: Camera2D
## Reference to our owner (entity or player)
var entity: CharacterBody2D
## List of all animation names
var anims: PackedStringArray
## Whether the "walk_right" animation actually shows moving left, and thus needs to be mirrored
var default_facing_left: bool
## Whether this entity is stunnable, and therefore must have a "stunned" animation
var stunnable: bool = false
## Whether to prefer up/down animations over left/right when discretizing a vector's direction
var prefer_up_down: bool = false

## Status flags
## Whether a non-interruptable animation (e.g., melee attack) is currently playing.
## NOTE Animations of this type should be set to NON-LOOPING, or they will never end!
var non_interruptable_anim_active: bool = false

## Discrete directions, for convenience in animation logic
enum DIRECTION { NONE, UP, DOWN, RIGHT, LEFT }


## Get the string suffix representation
func as_suffix(d1: DIRECTION) -> String:
	if d1 == DIRECTION.UP:
		return "_up"
	elif d1 == DIRECTION.DOWN:
		return "_down"
	elif d1 == DIRECTION.LEFT:
		return "_left"
	elif d1 == DIRECTION.RIGHT:
		return "_right"
	else:
		return ""


## Get the opposite direction, where NONE's opposite is itself
func get_opposite(d1: DIRECTION) -> DIRECTION:
	if d1 == DIRECTION.UP:
		return DIRECTION.DOWN
	elif d1 == DIRECTION.DOWN:
		return DIRECTION.UP
	elif d1 == DIRECTION.LEFT:
		return DIRECTION.RIGHT
	elif d1 == DIRECTION.RIGHT:
		return DIRECTION.LEFT
	else:
		return DIRECTION.NONE


## Check if two directions are opposite, always giving false if either is NONE
func is_opposite(d1: DIRECTION, d2: DIRECTION) -> bool:
	return d1 != DIRECTION.NONE and d2 == get_opposite(d1)


## Determine discrete direction a vector represents
## @param vec Vector to discretize [e.g., entity.velocity for motion direction]
## @return DIRECTION
func get_discrete_direction(vec: Vector2) -> DIRECTION:
	if !vec:
		return DIRECTION.NONE
	# Convert vector to an angle [-pi,pi], transform to the range [0,1], multiply by 8, round to nearest int.
	# This gives the direction as a discrete int, with 0 = left, increasing CW every 45 degrees.
	# We do this in 8 parts so we can choose the priority for rounding diagonals.
	var num: int = roundi(4 * (atan2(vec.y, vec.x) / PI + 1))
	if prefer_up_down:
		match num:
			0, 8:
				return DIRECTION.LEFT
			1, 2, 3:
				return DIRECTION.UP
			4:
				return DIRECTION.RIGHT
			5, 6, 7:
				return DIRECTION.DOWN
			_:
				return DIRECTION.NONE
	else:
		match num:
			1, 0, 8, 7:
				return DIRECTION.LEFT
			2:
				return DIRECTION.UP
			3, 4, 5:
				return DIRECTION.RIGHT
			6:
				return DIRECTION.DOWN
			_:
				return DIRECTION.NONE

## The direction the entity is facing
var last_anim_direction: DIRECTION = DIRECTION.NONE


func _ready() -> void:
	assert(animated_sprite_2d, "Must set AnimatedSprite2D reference")
	# Determine if this component is working for an Entity or the Player
	entity = get_owner()
	if entity is Entity:
		if not entity.stats.can_move:
			set_physics_process(false)
			return
		stunnable = entity.stats.stunnable
		assert(!player_camera, "Unexpected PlayerCamera reference set in non-player entity")
	elif entity is Player:
		assert(player_camera, "Must set PlayerCamera reference")
	else:
		assert(false, "Unknown owner type for EntityAnimation")

	# Check all required animations are present.
	anims = animated_sprite_2d.sprite_frames.get_animation_names()
	assert("idle" in anims or "idle_down" in anims, "Missing 'idle' animation")
	assert("death" in anims, "Missing 'death' animation")
	assert(!stunnable or "stunned" in anims, "Missing 'stunned' animation")
	assert("walk_right" in anims, "Missing 'walk_right' animation")
	default_facing_left = animated_sprite_2d.flip_h
	prefer_up_down = "walk_up" in anims


func _physics_process(_delta: float) -> void:
	if !entity.alive:
		if animated_sprite_2d.animation != "death" and "death" in anims:
			animated_sprite_2d.play("death")
		return
	if entity.stunned:
		animated_sprite_2d.play("stunned")
		return
	if entity is Entity and entity.attacking:
		return # the Attacking state plays its own animations
	if entity.talking and "talking" in anims:
		animated_sprite_2d.play("talking")
		return
	# if a oneshot animation was played (e.g., melee attack), do not allow interrupting it
	if non_interruptable_anim_active and animated_sprite_2d.is_playing():
		return
	non_interruptable_anim_active = false
	## --------- Determine Facing Direction ----------
	var facing_direction: DIRECTION = get_discrete_direction(player_camera.aim_position - entity.global_position) if player_camera else DIRECTION.NONE
	var moving_direction: DIRECTION = get_discrete_direction(entity.velocity)
	var anim_speed_scale: float = 1
	var anim_direction: DIRECTION # directional animation to use overall
	## 1. [Player only] If clicking, face towards cursor
	if player_camera and entity.using_action:
		# if player is moving opposite to direction they're facing, play animation in reverse
		if is_opposite(facing_direction, moving_direction):
			anim_speed_scale *= -1 # play anim in reverse
		anim_direction = facing_direction
	elif moving_direction == DIRECTION.NONE:
		## 2. [Player only] If not moving, face towards cursor
		if facing_direction != DIRECTION.NONE:
			anim_direction = facing_direction
		## 3. If not moving, keep last facing direction
		else:
			anim_direction = last_anim_direction
	## 4. If being knocked back (negative current speed), face opposite motion direction
	elif entity.current_speed < 0:
		anim_direction = get_opposite(moving_direction)
		anim_speed_scale *= -1 # play anim in reverse
	## 5. Face towards movement direction
	else:
		anim_direction = moving_direction

	## --------- Convert Directions to Animation Name ----------
	var suffix: String = "" # directional suffix
	var anim_name: String # final animation name
	# While player is firing/attacking, use that animation
	if player_camera and entity.using_action and entity.current_action_anim:
		anim_name = entity.current_action_anim
		suffix = as_suffix(anim_direction)
		if anim_name + suffix in anims:
			anim_name += suffix
		non_interruptable_anim_active = true
		# forget the action, requiring it to be activated again to keep doing this animation
		entity.using_action = false
		anim_speed_scale *= 3
		anim_speed_scale = abs(anim_speed_scale) # actually in this case, don't play anim in reverse
	elif moving_direction == DIRECTION.NONE:
		# support directional idle animations if present
		anim_name = "idle"
		suffix = as_suffix(anim_direction)
		if anim_name + suffix in anims:
			anim_name += suffix
	else: # moving
		if anim_direction == DIRECTION.UP:
			if "walk_up" in anims:
				anim_name = "walk_up"
			else:
				anim_direction = DIRECTION.RIGHT # default
		if anim_direction == DIRECTION.DOWN:
			if "walk_down" in anims:
				anim_name = "walk_down"
			else:
				anim_direction = DIRECTION.RIGHT # default
		if anim_direction == DIRECTION.RIGHT:
			anim_name = "walk_right"
			_set_mirrored(false)
		if anim_direction == DIRECTION.LEFT:
			if "walk_left" in anims:
				anim_name = "walk_left"
				_set_mirrored(false)
			else:
				anim_name = "walk_right" # use _right and mirror it
				_set_mirrored(true)
				anim_direction = DIRECTION.RIGHT

		# Advance walk to run if moving fast
		var anim_base: String = "walk" if entity.velocity.length() <= 50 else "run"
		suffix = as_suffix(anim_direction)
		# If we want to run, but have no animation, use walk and speed up the animation
		if anim_base == "run" and anim_base + suffix not in anims:
			anim_base = "walk"
			anim_speed_scale *= 2

		anim_name = anim_base + suffix

	assert(anim_name, "Failed to select an animation name")
	assert(
		anim_name in anims,
		"Selected an invalid animation name: "
		+ anim_name + " with facing_direction: " + as_suffix(facing_direction)
		+ ", moving_direction: " + as_suffix(moving_direction) + ",www anim_direction: " + as_suffix(anim_direction),
	)
	# save direction for next frame
	last_anim_direction = anim_direction

	animated_sprite_2d.speed_scale = anim_speed_scale
	animated_sprite_2d.play(anim_name)


## Mirror the sprite (or not) relative to its default facing. Entities also reflect the sprite's
## offset so an off-center character turns in place.
func _set_mirrored(mirrored: bool) -> void:
	if entity is Entity:
		entity.set_sprite_mirrored(mirrored)
	else:
		animated_sprite_2d.flip_h = mirrored != default_facing_left
