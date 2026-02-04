extends Node

##########################################################
# This is the player's movement controller.
# Instead of placing all of the movement stuff inside
# of the player, we move the code to a separate component
##########################################################

@export var can_move_during_dialog := true

@export_group("Speed Values")
## Initial player speed. May be increased by upgrades
@export var max_speed := 100.0
## Acceleration applied while changing player speed
@export var acceleration_time := 0.1

@export_group("Dash")
## Whether dashing is allowed
@export var can_dash := true
## Player speed is multiplied by this during dash
@export var dash_speed_mult := 3.0
## How long the dash lasts (seconds)
@export var dash_duration := 0.2
## Seconds from start of dash that player is invincible (0 to disable)
@export var dash_invincibility_duration := 0.5


@onready var player : Player = get_owner()
@onready var dash: Node = $Dash
@onready var health: Health = $"../Health"


func _ready() -> void:
	if "change_max_speed" in player:
		player.change_max_speed.connect(on_max_speed_change)
	if "change_dash_stats" in player:
		player.change_dash_stats.connect(on_dash_stats_change)
	if not can_dash:
		dash.state = Dash.DASH_STATE.DISABLED

## Use negative input to lower max speed, positive input to increase it, 0 to just update display
func on_max_speed_change(max_speed_increase: float):
	max_speed += max_speed_increase
	if max_speed_increase < 0:
		# don't let max speed become negative or zero (or so small it's basically zero) 
		max_speed = max(max_speed, 0.1)

## Set dash enable (& possibly other stats; add more params to signal)
func on_dash_stats_change(dash_enabled: bool):
	if dash_enabled == can_dash:
		return  # no change
	can_dash = dash_enabled
	if dash_enabled:
		dash.state = Dash.DASH_STATE.READY
	else:
		dash.state = Dash.DASH_STATE.DISABLED

func _physics_process(delta):
	if !player.alive: return
	if not can_move_during_dialog and DialogManager.is_dialog_active: return
	# Read the player's current velocity
	var velocity = player.velocity
	# Combine input keys to determine desired motion direction as a unit vector
	var input_direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var target_speed := max_speed
	# Check for dash start, and set direction
	if can_dash and dash.state == Dash.DASH_STATE.READY and Input.is_action_just_pressed("dash"):
		dash.start_dash(dash_duration)
		if dash_invincibility_duration > 0 and health:
			health.set_invincible.emit(dash_invincibility_duration)
	# Move faster while dashing.
	if dash.state == Dash.DASH_STATE.DASHING:
		# TODO Do not apply accel/decel (or just raise it?)
		# TODO Do not allow changing direction during dash
		target_speed *= dash_speed_mult
	# Move slower while shooting
	if Input.is_action_pressed("primary_fire"):
		target_speed *= 0.5
	# Apply any changes to velocity (acceleration limit)
	velocity = velocity.move_toward(input_direction*target_speed, (1.0 / acceleration_time) * delta * target_speed)
	# Slow down when changing directions
	if input_direction.y && sign(input_direction.y) != sign(velocity.y):
		velocity.y *= 0.75 
	if input_direction.x && sign(input_direction.x) != sign(velocity.x):
		velocity.x *= 0.75
	# Reassign velocity and move the player
	player.velocity = velocity
	player.current_speed = player.velocity.length()
	player.move_and_slide()
