extends Node

# TODO game concept: 
# - player is a scarecrow
# - should add hopping animation for movement, and spin animation
# - protecting crop fields
# - enemies: crows, aphids, other pests that damage crops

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
	
