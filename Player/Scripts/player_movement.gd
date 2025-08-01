extends Node

##########################################################
# This is the player's movement controller.
# Instead of placing all of the movement stuff inside
# of the player, we move the code to a separate component
##########################################################

@export var can_move_during_dialog := true

@export_group("Speed Values")
@export var max_speed := 100.0
@export var acceleration_time := 0.1

@onready var player : Player = get_owner()

func _ready() -> void:
	if "change_max_speed" in player:
		player.change_max_speed.connect(on_max_speed_change)


## Use negative input to lower max speed, positive input to increase it, 0 to just update display
func on_max_speed_change(max_speed_increase: float):
	max_speed += max_speed_increase
	if max_speed_increase < 0:
		# don't let max speed become negative or zero (or so small it's basically zero) 
		max_speed = max(max_speed, 0.1)


func _physics_process(delta):
	if !player.alive:
		return
	if not can_move_during_dialog and DialogManager.is_dialog_active:
		return
	
	# Read the player's current velocity
	var velocity = player.velocity
	
	var input_direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	
	var target_speed := max_speed
	
	if Input.is_action_pressed("primary_fire"):
		target_speed *= 0.5
	
	# Apply any changes to velocity
	velocity = velocity.move_toward(input_direction*target_speed, (1.0 / acceleration_time) * delta * target_speed)
	
	if input_direction.y && sign(input_direction.y) != sign(velocity.y):
		velocity.y *= 0.75 
	
	if input_direction.x && sign(input_direction.x) != sign(velocity.x):
		velocity.x *= 0.75
	
	# Reassign velocity and move the player
	player.velocity = velocity
	player.move_and_slide()
