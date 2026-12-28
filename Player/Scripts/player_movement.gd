extends Node

## The player's movement controller.
class_name PlayerMovement

## Current max speed, including upgrades (the rest of the values are in DevSettings)
var max_speed: float:
	get:
		# don't let max speed become negative or zero (or so small it's basically zero)
		return maxf(DevSettings.current.player_speed + speed_from_upgrades, 0.1)
var speed_from_upgrades: float = 0.0
## Multiplier for max speed. Mainly used to increase speed for dev testing
var max_speed_mult: float = 1.0
## Whether the player can dash (yet)
var can_dash: bool = DevSettings.current.start_with_dash

@onready var player: Player = get_owner()
@onready var dash: Node = $Dash
@onready var health: Health = $"../Health"


func _ready() -> void:
	UpgradeManager.change_max_speed.connect(on_max_speed_change)
	UpgradeManager.change_dash_stats.connect(on_dash_stats_change)
	if not can_dash:
		dash.state = Dash.DASH_STATE.DISABLED


## Use negative input to lower max speed, positive input to increase it, 0 to just update display
func on_max_speed_change(max_speed_increase: float) -> void:
	speed_from_upgrades += max_speed_increase
	if max_speed_increase < 0:
		speed_from_upgrades = maxf(speed_from_upgrades, 0.1 - DevSettings.current.player_speed)


## Set dash enable (& possibly other stats; add more params to signal)
func on_dash_stats_change(dash_enabled: bool) -> void:
	if dash_enabled == can_dash:
		return # no change
	can_dash = dash_enabled
	if dash_enabled:
		dash.state = Dash.DASH_STATE.READY
	else:
		dash.state = Dash.DASH_STATE.DISABLED


func _physics_process(delta: float) -> void:
	if !player.alive:
		return
	if not DevSettings.current.can_move_during_dialog and DialogManager.is_dialog_active:
		return
	# Read the player's current velocity
	var velocity: Vector2 = player.velocity
	# Combine input keys to determine desired motion direction as a unit vector
	var input_direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var target_speed: float = max_speed * max_speed_mult
	# Check for dash start, and set direction
	if can_dash and dash.state == Dash.DASH_STATE.READY and Input.is_action_just_pressed("dash"):
		dash.start_dash(DevSettings.current.dash_duration)
		if DevSettings.current.dash_invincibility_time > 0 and health:
			health.set_invincible.emit(DevSettings.current.dash_invincibility_time)
	# Move faster while dashing.
	if dash.state == Dash.DASH_STATE.DASHING:
		# TODO Do not apply accel/decel (or just raise it?)
		# TODO Do not allow changing direction during dash
		target_speed *= DevSettings.current.dash_speed_mult
	# Move slower while shooting
	if player.fire_button_held:
		target_speed *= DevSettings.current.firing_speed_mult
	# Apply any changes to velocity (acceleration limit)
	velocity = velocity.move_toward(input_direction * target_speed, (1.0 / DevSettings.current.player_acceleration_time) * delta * target_speed)
	# Slow down when changing directions
	var turn_slowdown: float = pow(0.75, delta * 240.0)
	if input_direction.y && sign(input_direction.y) != sign(velocity.y):
		velocity.y *= turn_slowdown
	if input_direction.x && sign(input_direction.x) != sign(velocity.x):
		velocity.x *= turn_slowdown
	# Reassign velocity and move the player
	player.velocity = velocity
	player.current_speed = player.velocity.length()
	player.move_and_slide()
