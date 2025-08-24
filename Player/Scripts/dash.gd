class_name Dash extends Node

@onready var duration_timer: Timer = $DurationTimer
@onready var recovery_timer: Timer = $RecoveryTimer
@onready var cooldown_timer: Timer = $CooldownTimer
@onready var ghost_timer: Timer = $GhostTimer

@export var incorporeal_during_dash := true
@export var dash_recovery_time := 0.15  # extra time after dash that player is still moving fast, so still show ghosts
@export var dash_cooldown := 0.5
@export var ghost_spawn_time := 0.03

const DASH_GHOST = preload("res://Player/Scripts/dash_ghost.tscn")
func spawn_ghost() -> void:
	var ghost: Sprite2D = DASH_GHOST.instantiate()
	ghost.global_position = player.global_position
	print("spawning ghost at ", ghost.global_position)
	# TODO get current texture of player from PlayerAnimation node, use that for ghost texture. also get stuff like flip_h
	get_tree().root.add_child(ghost)
	# if we are still dashing (or just out of it), start the timer again
	if state == DASH_STATE.DASHING or state == DASH_STATE.RECOVERY:
		ghost_timer.start()

## (Optional) physics collision to disable while the dash is active
@export var physics_collision: CollisionShape2D
var physics_disabled_before_dash: bool

## Possible dash states
enum DASH_STATE {DISABLED, READY, DASHING, RECOVERY, COOLDOWN}
var state: DASH_STATE = DASH_STATE.READY

var player: Player

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")

	duration_timer.timeout.connect(end_dash)
	duration_timer.one_shot = true
	recovery_timer.timeout.connect(end_recovery)
	recovery_timer.one_shot = true
	recovery_timer.wait_time = dash_recovery_time
	cooldown_timer.timeout.connect(end_cooldown)
	cooldown_timer.one_shot = true
	cooldown_timer.wait_time = dash_cooldown
	
	ghost_timer.timeout.connect(spawn_ghost)
	ghost_timer.one_shot = true
	ghost_timer.wait_time = ghost_spawn_time

func start_dash(duration: float) -> void:
	state = DASH_STATE.DASHING
	if physics_collision:
		physics_disabled_before_dash = physics_collision.disabled
		if incorporeal_during_dash and not physics_collision.disabled:
			physics_collision.disabled = true
	duration_timer.wait_time = duration
	duration_timer.start()
	ghost_timer.start()
	# TODO can't change player material/shader to make them white during dash, since they already have flash_effect_shader
	#player.player_sprite.material.set_shader_params("mix_weight", 0.7)
	#player.player_sprite.material.set_shader_params("whiten", true)

func end_dash() -> void:
	state = DASH_STATE.RECOVERY
	#player.player_sprite.material.set_shader_params("whiten", false)
	recovery_timer.start()
	# re-enable collision if we disabled it
	if physics_collision and incorporeal_during_dash:
		if not physics_disabled_before_dash and physics_collision.disabled:
			physics_collision.disabled = physics_disabled_before_dash

func end_cooldown() -> void:
	state = DASH_STATE.READY

func end_recovery() -> void:
	state = DASH_STATE.COOLDOWN
	cooldown_timer.start()
