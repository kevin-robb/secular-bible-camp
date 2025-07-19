extends EnemyState

# Upon moving to this state
func enter():
	# no moving while talking
	enemy.velocity = Vector2.ZERO
	enemy.current_speed = 0.0
	# Start dialog
	DialogManager.start_dialog(enemy.global_position, enemy.LINES) #, speech_sound)
	# Face toward player
	#sprite.flip_h = interaction_area.get_overlapping_bodies()[0].global_position.x < global_position.x
	await DialogManager.dialog_finished  # wait here for dialog to finish before re-enabling InteractionManager
	# after done, go to idle
	transitioned.emit(self, "idle")


# When leaving this state (for any reason)
func exit():
	self.queue_free()
