extends EntityState

@onready var health: Health = $"../../Health"

## When player gets this far away from the speaker, they will stop talking
@export var distance_to_stop_talking: float = 40
var sq_dist_to_stop_talking: float


func enter() -> void:
	sq_dist_to_stop_talking = distance_to_stop_talking * distance_to_stop_talking
	entity.velocity = Vector2.ZERO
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
	if entity.global_position.distance_squared_to(player.global_position) > sq_dist_to_stop_talking:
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
