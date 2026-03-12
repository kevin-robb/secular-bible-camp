extends Area2D
class_name InteractionArea

## The text that will be shown above an interactible in-game
@export var action_name: String = "interact"

## The function that will be called when interacted with.
var interact: Callable = func()->void: pass

## Signal emitted to forward along the entered/exit status w/o unnecessary args.
## true: area entered & registered
## false: area exited & unregistered
signal area_registered(entered: bool)

## Flag to disable registration with InteractionManager; use only to override for proximity-based auto-interaction
var use_only_for_proximity : bool = false

#func _ready() -> void:
	#self.collision_layer = 0  # NONE
	#self.collision_mask  = 1  # MATCH PLAYER COLLISION LAYER

func _on_body_entered(_body: Node2D) -> void:
	if not use_only_for_proximity:
		@warning_ignore("unsafe_method_access")
		InteractionManager.register_area(self)
	area_registered.emit(true)

func _on_body_exited(_body: Node2D) -> void:
	if not use_only_for_proximity:
		@warning_ignore("unsafe_method_access")
		InteractionManager.unregister_area(self)
	area_registered.emit(false)


## Example usage in a parent node:
#func _ready() -> void:
	#interaction_area.interact = Callable(self, "_on_interact")
#func _on_interact() -> void:
	#DialogManager.start_dialog(global_position, lines, speech_sound)
	#sprite.flip_h = interaction_area.get_overlapping_bodies()[0].global_position.x < global_position.x
	#await DialogManager.dialog_finished  # wait here for dialog to finish before re-enabling InteractionManager
