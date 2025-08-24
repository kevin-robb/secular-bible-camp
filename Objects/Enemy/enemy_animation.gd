extends Node


###################################################
# This controls all animations for the enemy.
# You totally could use an AnimationTree for this,
# but this is an example of how you could control
# it through code.
###################################################

@onready var animated_sprite_2d: AnimatedSprite2D = $"../AnimatedSprite2D"
@onready var enemy : Enemy = get_owner()

var player : Player

var default_facing_left: bool
var last_anim: String
var buffer_iters: int = 0

var has_talking_anim := false

func _ready():
	player = get_tree().get_first_node_in_group("player")
	# Check all required animations are present.
	var anims: PackedStringArray = animated_sprite_2d.sprite_frames.get_animation_names()
	#assert(animated_sprite_2d.sprite_frames.has_animation("idle"))
	assert("idle" in anims, "Missing 'idle' animation")
	assert("death" in anims, "Missing 'death' animation")
	assert(!enemy.stats.stunnable or "stunned" in anims, "Missing 'stunned' animation")
	assert("walk_right" in anims, "Missing 'walk_right' animation")
	assert("run_right" in anims, "Missing 'run_right' animation")
	default_facing_left = animated_sprite_2d.flip_h
	has_talking_anim = "talking" in anims

func _physics_process(_delta: float) -> void:
	if !enemy.alive:
		return

	if enemy.stunned:
		animated_sprite_2d.play("stunned")
		return
		
	if enemy.talking and has_talking_anim:
		animated_sprite_2d.play("talking")
		return
	
	if !enemy.velocity:
		animated_sprite_2d.play("idle")
		return
	
	# Face toward current motion, UNLESS currently being knocked back (negative current speed), in that case keep current direction
	if enemy.current_speed >= 0:
		if enemy.velocity.x < 0:  # moving left, flip if default is NOT left
			animated_sprite_2d.flip_h = not default_facing_left
		elif enemy.velocity.x > 0:  # moving right, flip if default is left
			animated_sprite_2d.flip_h = default_facing_left
	
	var animation_name = "walk"
	if enemy.velocity.length() > 50:
		animation_name = "run"
		#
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
	
	#if animated_sprite_2d.flip_h:
		#animation_name += "_left"
	#else:
		#animation_name += "_right"
	animation_name += "_right"
	
	animated_sprite_2d.play(animation_name)

### Get current sprite texture from the animated sprite
### https://www.reddit.com/r/godot/comments/18vw3br/comment/kftvp8e
#func get_current_sprite_texture(animated_sprite_2d: AnimatedSprite2D) -> Texture2D:
	#var frameIndex: int = animated_sprite_2d.get_frame()
	#var animationName: String = animated_sprite_2d.animation
	#var spriteFrames: SpriteFrames = animated_sprite_2d.get_sprite_frames()
	#var currentTexture: Texture2D = spriteFrames.get_frame_texture(animationName, frameIndex)
	##$Sprite2D.texture = currentTexture
	#return currentTexture
