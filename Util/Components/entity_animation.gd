## Class to perform basic animation via AnimatedSprite2D control for enemy or player
class_name EntityAnimation
extends Node

## Reference to AnimatedSprite2D for this entity
@export var animated_sprite_2d: AnimatedSprite2D
## Reference to PlayerCamera, if this is the player. Leave unset for non-player
@export var player_camera: Camera2D

## Reference to our owner (enemy or player)
var entity: CharacterBody2D

## Misc internal vars
var last_anim: String
var buffer_iters: int = 0
var last_dir_suffix: String = ""

## List of all animation names
var anims: PackedStringArray

## Whether the "walk_right" animation actually shows moving left, and thus needs to be mirrored
var default_facing_left: bool
## Whether this entity has a "run_right" animation. If not, the "walk_right" animation will be used at an increased speed
var has_run_anim: bool
## Whether this entity is stunnable, and therefore must have a "stunned" animation
var stunnable: bool = false

func _ready():
	assert(animated_sprite_2d, "Must set AnimatedSprite2D reference")
	# Determine if this component is working for an Enemy or the Player
	entity = get_owner()
	if entity is Enemy:
		stunnable = entity.stats.stunnable
		assert(!player_camera, "Unexpected PlayerCamera reference set in non-player entity")
	elif entity is Player:
		assert(player_camera, "Must set PlayerCamera reference")
	else:
		assert(false, "Unknown owner type for EntityAnimation")
	
	# Check all required animations are present.
	anims = animated_sprite_2d.sprite_frames.get_animation_names()
	assert("idle" in anims, "Missing 'idle' animation")
	assert("death" in anims, "Missing 'death' animation")
	assert(!stunnable or "stunned" in anims, "Missing 'stunned' animation")
	assert("walk_right" in anims, "Missing 'walk_right' animation")
	has_run_anim = "run_right" in anims
	default_facing_left = animated_sprite_2d.flip_h

func _physics_process(_delta: float) -> void:
	if !entity.alive:
		animated_sprite_2d.play("death")
		return
	if entity.stunned:
		animated_sprite_2d.play("stunned")
		return
	if entity.talking and "talking" in anims:
		# TODO support directional talking animations if present
		animated_sprite_2d.play("talking")
		return
	if !entity.velocity:
		# support directional idle animations if present
		var idle_dir_anim = "idle" + last_dir_suffix
		var anim_name = idle_dir_anim if idle_dir_anim in anims else "idle"
		animated_sprite_2d.play(anim_name)
		return
	
	var dir_suffix: String = "_right"
	var anim_speed_scale: float = 1
	if player_camera:
		# play animation in reverse if player is moving opposite to direction they're facing
		if sign(player_camera.aim_position.x) != sign(entity.velocity.x):
			anim_speed_scale *= -1
	
	# Face toward current motion, UNLESS currently being knocked back (negative current speed), in that case keep current direction
	if entity.current_speed >= 0:
		if entity.velocity.x < 0:  # moving left, flip if default is NOT left
			if "walk_left" in anims:
				dir_suffix = "_left"
				animated_sprite_2d.flip_h = default_facing_left
			else:
				animated_sprite_2d.flip_h = not default_facing_left
		elif entity.velocity.x > 0:  # moving right, flip if default is left
			animated_sprite_2d.flip_h = default_facing_left
		elif entity.velocity.y > 0:  # zero horz vel, moving down
			if "walk_down" in anims: dir_suffix = "_down"
		elif entity.velocity.y < 0:  # zero horz vel, moving up
			if "walk_up" in anims: dir_suffix = "_up"
		else:
			assert(false, "Arrived at direction calc with zero velocity, should have returned at 'idle' checks above")
		
	var animation_name = "walk" if entity.velocity.length() <= 50 else "run"
	# If we want to run, but have no animation, use walk and speed up the animation
	if animation_name == "run" and animation_name + dir_suffix not in anims:
		animation_name = "walk"
		anim_speed_scale *= 2

	## Use some slight easing to prevent rapidly going between walk & run states
	#if last_anim and last_anim == "walk" and enemy.velocity.length() > 50:
		#buffer_iters += 1
		#if buffer_iters > 10:
			#animation_name = "run"
	#elif last_anim and last_anim == "run" and enemy.velocity.length() < 30:
			#buffer_iters += 1
			#if buffer_iters > 10:
				#animation_name = "walk"
	#else:
		#buffer_iters = 0
	#last_anim = animation_name
	
	last_dir_suffix = dir_suffix
	animated_sprite_2d.speed_scale = anim_speed_scale
	animated_sprite_2d.play(animation_name + dir_suffix)


### Get current sprite texture from the player's animated sprite
### TODO convert player animation to use just AnimatedSprite2D like everything else
### https://www.reddit.com/r/godot/comments/18vw3br/comment/kftvp8e
#func get_current_sprite_texture() -> Texture2D:
	#var animated_sprite_2d: AnimatedSprite2D  # TODO should use player's
	#var frameIndex: int = animated_sprite_2d.get_frame()
	#var animationName: String = animated_sprite_2d.animation
	#var spriteFrames: SpriteFrames = animated_sprite_2d.get_sprite_frames()
	#var currentTexture: Texture2D = spriteFrames.get_frame_texture(animationName, frameIndex)
	##$Sprite2D.texture = currentTexture
	#return currentTexture
