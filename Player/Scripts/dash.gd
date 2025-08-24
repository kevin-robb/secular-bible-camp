extends Node

@onready var duration_timer: Timer = $DurationTimer

@export var incorporeal_during_dash := true
@export var dash_cooldown := 0.5

## (Optional) physics collision to disable while the dash is active
@export var physics_collision: CollisionShape2D
var physics_disabled_before_dash: bool


var is_dashing := false

func _ready() -> void:
	duration_timer.timeout.connect(end_dash)

func start_dash(duration: float) -> void:
	is_dashing = true
	if physics_collision:
		physics_disabled_before_dash = physics_collision.disabled
		if incorporeal_during_dash and not physics_collision.disabled:
			physics_collision.disabled = true
	duration_timer.wait_time = duration
	duration_timer.one_shot = true
	duration_timer.start()
	# if duration_timer.is_stopped()

func end_dash() -> void:
	is_dashing = false
	# re-enable collision if we disabled it
	if physics_collision and incorporeal_during_dash:
		if not physics_disabled_before_dash and physics_collision.disabled:
			physics_collision.disabled = physics_disabled_before_dash
