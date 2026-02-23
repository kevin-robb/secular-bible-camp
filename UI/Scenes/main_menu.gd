extends Control
class_name MainMenu

@onready var active_scene_manager: MenuScenesManager = $"../.."

## Reference to options menu
@export var options_menu: OptionsMenu
## Game scene to switch to when Play is pressed (just placeholder for logic)
@export var game_scene: Control

func _ready() -> void:
	assert(options_menu, "Must drag OptionsMenu reference onto MainMenu")

## Called when the Play button inside the MainMenu is pressed.
## Switches the scene to the main game
func _on_play_button_pressed() -> void:
	active_scene_manager.switch_active_scene.emit(self, game_scene)
	active_scene_manager.start_game.emit(self)

## Called when the Options button inside the MainMenu is pressed.
## Switches the scene to the OptionsMenu
func _on_options_button_pressed() -> void:
	active_scene_manager.switch_active_scene.emit(self, options_menu)

## Called when the Quit button inside the MainMenu is pressed.
## Exits the game
func _on_quit_button_pressed() -> void:
	active_scene_manager.end_game.emit()
	get_tree().quit()
