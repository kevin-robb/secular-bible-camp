extends Control

## Base class for all menus to give a simple interface for toggling them on/off
class_name MenuBase

## Reference to highest level Node that manages all menus
@export var active_scene_manager: MenuScenesManager
## CanvasLayer for this menu's inherited class
@export var canvas_layer: CanvasLayer

## Reference to previous scene to go Back to
var previous_menu: MenuBase


func _ready() -> void:
	assert(active_scene_manager, "Must drag active_scene_manager reference onto this menu node")
	assert(canvas_layer, "Must drag CanvasLayer reference onto this menu node")


## Toggle this menu
func toggle_visible(on: bool) -> void:
	visible = on
	if canvas_layer:
		canvas_layer.visible = on
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	if on:
		# save reference at highest level so we can properly close this menu in the
		# case where pause -> options -> unpause w/o going back from options -> pause menu
		active_scene_manager.current_active_menu = self


## When Back is pressed, switch to the previous menu
func go_to_previous_menu() -> void:
	assert(previous_menu, "Failed to set previous_menu when we entered this scene, nowhere to go back to")
	active_scene_manager.switch_active_scene.emit(self, previous_menu)
