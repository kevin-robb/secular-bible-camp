extends CPUParticles2D

var target : Node2D

@export var shrink_time := 0.5
@export var delay_before_shrink := 0.5

func _ready():
	# Here, we reparent the node to the root but store the parent as our follow target
	# We do this because if the parent gets freed, all of the particles disappear immediately.
	target = get_parent()
	finished.connect(on_finished)
	#reparent(get_tree().root)
	call_deferred("reparent", get_tree().root)
	
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(self, "scale", Vector2.ZERO, shrink_time).set_delay(delay_before_shrink)


func _physics_process(_delta: float) -> void:
	if target && is_instance_valid(target):
		global_position = target.global_position
	else:
		emitting = false


# Finished is called when all particles have disappeared
func on_finished():
	queue_free()
