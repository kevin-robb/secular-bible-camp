extends MenuBase

class_name DeathScreen

## Called when the MainMenu button inside the DeathScreen is pressed.
## Switches the scene to the MainMenu
func _on_main_menu_button_pressed() -> void:
	active_scene_manager.end_game.emit(self, true)


## Called when the Quit button inside the DeathScreen is pressed.
## Exits the game
func _on_quit_button_pressed() -> void:
	active_scene_manager.end_game.emit(self, false)
