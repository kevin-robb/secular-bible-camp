extends EnemyState

@onready var health: Health = $"../../Health"

# Upon moving to this state
func enter():
	# no moving while talking
	enemy.velocity = Vector2.ZERO
	enemy.current_speed = 0.0
	enemy.talking = true
	# Start dialog
	DialogManager.start_dialog(enemy.global_position, enemy.stats.LINES) #, speech_sound)
	# Face toward player
	#sprite.flip_h = interaction_area.get_overlapping_bodies()[0].global_position.x < global_position.x
	
	# Setup interrupt on death
	health.died.connect(DialogManager.interrupt_dialog)
	# Setup transition out of the "talking" state when dialog is done
	DialogManager.dialog_finished.connect(check_done_talking)
	
#func _process(_delta: float) -> void:
	#await DialogManager.dialog_finished  # wait here for dialog to finish before re-enabling InteractionManager
	# after done, go to idle
	#transitioned.emit(self, "idle")

func check_done_talking() -> void:
	transitioned.emit(self, "idle")


# When leaving this state (for any reason)
func exit():
	enemy.talking = false
	DialogManager.dialog_finished.disconnect(check_done_talking)
	health.died.disconnect(DialogManager.interrupt_dialog)
	#self.queue_free()
