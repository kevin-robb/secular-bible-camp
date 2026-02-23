extends Control
class_name PauseMenu

@onready var active_scene_manager: MenuScenesManager = $"../.."
@onready var canvas_layer: CanvasLayer = $CanvasLayer

## Reference to options menu
@export var options_menu: OptionsMenu
## Reference to main menu
@export var main_menu: MainMenu
## Reference to previous scene to go Back to
@export var previous_menu: Control

func _ready() -> void:
	assert(options_menu, "Must drag OptionsMenu reference onto PauseMenu")
	assert(main_menu, "Must drag MainMenu reference onto PauseMenu")

## Toggle this menu
func toggle_visible(on: bool) -> void:
	visible = on
	canvas_layer.visible = on
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED

## Called when the Resume button is pressed
func _on_resume_button_pressed() -> void:
	active_scene_manager.set_game_paused.emit(false)

## Called when the Options button inside the PauseMenu is pressed.
## Switches the scene to the OptionsMenu
func _on_options_button_pressed() -> void:
	active_scene_manager.switch_active_scene.emit(self, options_menu)
	
## Called when the MainMenu button inside the PauseMenu is pressed.
## Switches the scene to the MainMenu
func _on_main_menu_button_pressed() -> void:
	active_scene_manager.end_game.emit()
	active_scene_manager.switch_active_scene.emit(self, main_menu)

## Called when the Quit button inside the PauseMenu is pressed.
## Exits the game
func _on_quit_button_pressed() -> void:
	active_scene_manager.end_game.emit()
	get_tree().quit()
