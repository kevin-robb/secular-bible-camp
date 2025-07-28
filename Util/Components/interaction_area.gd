extends Area2D
class_name InteractionArea

## The text that will be shown above an interactible in-game
@export var action_name: String = "interact"

## The function that will be called when interacted with.
var interact: Callable = func(): pass

#func _ready() -> void:
	#self.collision_layer = 0  # NONE
	#self.collision_mask  = 1  # MATCH PLAYER COLLISION LAYER

func _on_body_entered(_body: Node2D) -> void:
	InteractionManager.register_area(self)

func _on_body_exited(_body: Node2D) -> void:
	InteractionManager.unregister_area(self)


## Example usage in a parent node:
#func _ready() -> void:
	#interaction_area.interact = Callable(self, "_on_interact")
#func _on_interact() -> void:
	#DialogManager.start_dialog(global_position, lines, speech_sound)
	#sprite.flip_h = interaction_area.get_overlapping_bodies()[0].global_position.x < global_position.x
	#await DialogManager.dialog_finished  # wait here for dialog to finish before re-enabling InteractionManager
