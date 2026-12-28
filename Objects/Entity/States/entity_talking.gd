extends EntityState

@onready var health: Health = $"../../Health"


func enter() -> void:
	entity.velocity = Vector2.ZERO
	entity.snap_to_pixel()
	entity.current_speed = 0.0
	entity.talking = true
	DialogManager.start_dialog(entity.global_position, entity.stats.LINES)

	if is_instance_valid(health):
		health.died.connect(speaker_died)
	var hitbox: Hitbox = entity.find_child("Hitbox")
	if hitbox:
		hitbox.damaged.connect(speaker_hit)
	DialogManager.dialog_finished.connect(stop_talking)


func speaker_died() -> void:
	DialogManager.interrupt_dialog(DialogManager.INTERRUPT_CAUSE.SPEAKER_DEATH)


func speaker_hit(_attack: Attack) -> void:
	DialogManager.interrupt_dialog(DialogManager.INTERRUPT_CAUSE.SPEAKER_HIT)


func process_state(_delta: float) -> void:
	if entity.global_position.distance_to(player.global_position) > DevSettings.current.stop_talking_distance:
		DialogManager.interrupt_dialog(DialogManager.INTERRUPT_CAUSE.PLAYER_WALKED_AWAY)
		stop_talking()


func stop_talking() -> void:
	transitioned.emit(self, "idle")


func exit() -> void:
	entity.talking = false
	if DialogManager.dialog_finished.is_connected(stop_talking):
		DialogManager.dialog_finished.disconnect(stop_talking)
	if is_instance_valid(health) and health.died.is_connected(speaker_died):
		health.died.disconnect(speaker_died)
	var hitbox: Hitbox = entity.find_child("Hitbox")
	if hitbox and hitbox.damaged.is_connected(speaker_hit):
		hitbox.damaged.disconnect(speaker_hit)
