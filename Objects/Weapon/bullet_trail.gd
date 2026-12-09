extends CPUParticles2D

var target: Node2D

@export var shrink_time: float = 0.5
@export var delay_before_shrink: float = 0.5


func _ready() -> void:
	# Here, we reparent the node to the level (not the bullet) but store the parent as our follow target
	# We do this because if the parent gets freed, all of the particles disappear immediately.
	target = get_parent()
	finished.connect(on_finished)
	call_deferred("reparent", Level.get_object_parent(get_tree()))

	var tween: Tween = get_tree().create_tween()
	tween.tween_property(self, "scale", Vector2.ZERO, shrink_time).set_delay(delay_before_shrink)


func _physics_process(_delta: float) -> void:
	if target && is_instance_valid(target):
		global_position = target.global_position
	else:
		emitting = false


# Finished is called when all particles have disappeared
func on_finished() -> void:
	queue_free()
