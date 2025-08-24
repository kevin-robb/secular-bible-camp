extends Node

##################################################
# Similar to the movement component. The actual 
# animations are handled through an AnimationTree 
# for the player, but parameters are updated here.
##################################################

@export var animation_tree : AnimationTree
@export var sprite : Sprite2D

@onready var player : Player = get_owner()
@onready var player_camera: Camera2D = $"../PlayerCamera"


func _ready():
	# The animation tree is inactive while outside of gameplay.
	# This makes it easier to edit animations in the editor.
	animation_tree.active = true


func _physics_process(_delta: float) -> void:
	if !player.alive:
		animation_tree.active = false
		return
		
	# TODO during dialog (if player cannot move during dialog),
	# play talking animation if present, otherwise idle animation,
	# and face toward the dialog target
	
	var velocity = player.velocity
	
	#TODO: Replace this with a nested AnimationTree/AnimationStateMachine
	
	# TODO: fix idle animation only facing right
	# TODO: make sprite flash while i-frames are active. might need to move invulnerable variable out of Health class like 'alive'
	
	if velocity:
		var time_scale = 1
		# play animation in reverse if player is moving opposite to direction they're facing
		if sign(player_camera.aim_position.x) != sign(player.velocity.x):
			time_scale = -1
		
		animation_tree.set("parameters/TimeScale/scale", time_scale)
		animation_tree.set("parameters/WalkDirection/blend_position", sign(player_camera.aim_position.x))
	else:
		animation_tree.set("parameters/TimeScale/scale", 1)
		animation_tree.set("parameters/WalkDirection/blend_position", 0)
	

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
