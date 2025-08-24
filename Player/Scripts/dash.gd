class_name Dash extends Node

@onready var duration_timer: Timer = $DurationTimer
@onready var cooldown_timer: Timer = $CooldownTimer

@export var incorporeal_during_dash := true
@export var dash_cooldown := 0.5

const DASH_GHOST = preload("res://Player/Scripts/dash_ghost.tscn")
func spawn_ghost(pos: Vector2) -> void:
	var ghost: Sprite2D = DASH_GHOST.instantiate()
	ghost.global_position = pos
	get_tree().root.add_child(ghost)

## (Optional) physics collision to disable while the dash is active
@export var physics_collision: CollisionShape2D
var physics_disabled_before_dash: bool

## Possible dash states
enum DASH_STATE {DISABLED, READY, DASHING, COOLDOWN}
var state: DASH_STATE = DASH_STATE.READY

var player: Player

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")

	duration_timer.timeout.connect(end_dash)
	duration_timer.one_shot = true
	cooldown_timer.timeout.connect(end_cooldown)
	cooldown_timer.one_shot = true
	cooldown_timer.wait_time = dash_cooldown

func start_dash(duration: float) -> void:
	state = DASH_STATE.DASHING
	if physics_collision:
		physics_disabled_before_dash = physics_collision.disabled
		if incorporeal_during_dash and not physics_collision.disabled:
			physics_collision.disabled = true
	duration_timer.wait_time = duration
	duration_timer.start()
	
	spawn_ghost(player.global_position)

func end_dash() -> void:
	state = DASH_STATE.COOLDOWN
	cooldown_timer.start()
	# re-enable collision if we disabled it
	if physics_collision and incorporeal_during_dash:
		if not physics_disabled_before_dash and physics_collision.disabled:
			physics_collision.disabled = physics_disabled_before_dash

func end_cooldown() -> void:
	state = DASH_STATE.READY
