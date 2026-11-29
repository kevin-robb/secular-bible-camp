## Base class for all menus to give a simple interface for toggling them on/off
class_name MenuBase
extends Control

## Reference to highest level Node that manages all menus
@export var active_scene_manager: MenuScenesManager
## CanvasLayer for this menu's inherited class
@export var canvas_layer: CanvasLayer
## Referennce to first menu element to have selected ("focused") when entering the scene
## (Required for controller navigation support)
@export var first_selected_button: Control

## Reference to previous scene to go Back to
var previous_menu: MenuBase


func _ready() -> void:
	assert(active_scene_manager, "Must drag active_scene_manager reference onto this menu node")
	assert(canvas_layer, "Must drag CanvasLayer reference onto this menu node")


## Toggle this menu
func toggle_visible(on: bool) -> void:
	visible = on
	if canvas_layer:
		canvas_layer.layer = GlobalSettings.CANVAS_LAYER_MENUS # draw over the HUD and debug overlays
		canvas_layer.visible = on
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	if on:
		# save reference at highest level so we can properly close this menu in the
		# case where pause -> options -> unpause w/o going back from options -> pause menu
		active_scene_manager.current_active_menu = self
		# focus first button (for controller navigation support)
		if first_selected_button:
			first_selected_button.grab_focus.call_deferred()
		else:
			Console.print_warning("first_selected_button not specified! nothing will be focused")


## When Back is pressed, switch to the previous menu
func go_to_previous_menu() -> void:
	assert(previous_menu, "Failed to set previous_menu when we entered this scene, nowhere to go back to")
	active_scene_manager.switch_active_scene.emit(self, previous_menu)
