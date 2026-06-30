extends EnemyState

@onready var health: Health = $"../../Health"

## When player gets this far away from the speaker, they will stop talking
@export var distance_to_stop_talking: float = 40
var sq_dist_to_stop_talking: float


## Upon moving to this state
func enter() -> void:
	sq_dist_to_stop_talking = distance_to_stop_talking * distance_to_stop_talking
	# no moving while talking
	enemy.velocity = Vector2.ZERO
	enemy.current_speed = 0.0
	enemy.talking = true
	# Start dialog
	DialogManager.start_dialog(enemy.global_position, enemy.stats.LINES) #, speech_sound)
	# Face toward player
	#sprite.flip_h = interaction_area.get_overlapping_bodies()[0].global_position.x < global_position.x

	# Setup interrupt on death
	health.died.connect(speaker_died)
	enemy.find_child("Hitbox").damaged.connect(speaker_hit)
	# Setup transition out of the "talking" state when dialog is done
	DialogManager.dialog_finished.connect(stop_talking)


## Called when owner's Health reports it died
func speaker_died() -> void:
	DialogManager.interrupt_dialog(DialogManager.INTERRUPT_CAUSE.SPEAKER_DEATH)


## Called when owner's Hitbox is triggered
func speaker_hit(_attack: Attack) -> void:
	DialogManager.interrupt_dialog(DialogManager.INTERRUPT_CAUSE.SPEAKER_HIT)


## Called continuously while in this state
func process_state(_delta: float) -> void:
	# check if player has moved too far away
	if enemy.global_position.distance_squared_to(player.global_position) > sq_dist_to_stop_talking:
		DialogManager.interrupt_dialog(DialogManager.INTERRUPT_CAUSE.PLAYER_WALKED_AWAY)
		stop_talking()


## Trigger the talking state to exit
func stop_talking() -> void:
	transitioned.emit(self, "idle")


## When leaving this state (for any reason)
func exit() -> void:
	enemy.talking = false
	DialogManager.dialog_finished.disconnect(stop_talking)
	health.died.disconnect(speaker_died)
	enemy.find_child("Hitbox").damaged.disconnect(speaker_hit)
