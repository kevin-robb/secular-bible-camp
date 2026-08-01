extends MenuBase

class_name PauseMenu

## Reference to options menu
@export var options_menu: OptionsMenu
## Reference to about menu
@export var about_menu: AboutMenu


func _ready() -> void:
	assert(options_menu, "Must drag OptionsMenu reference onto PauseMenu")
	assert(about_menu, "Must drag AboutMenu reference onto PauseMenu")


## Called when the Resume button is pressed
func _on_resume_button_pressed() -> void:
	active_scene_manager.set_game_paused.emit(false)


## Called when the Options button inside the PauseMenu is pressed.
## Switches the scene to the OptionsMenu
func _on_options_button_pressed() -> void:
	options_menu.previous_menu = self
	active_scene_manager.switch_active_scene.emit(self, options_menu)


## Called when the MainMenu button inside the PauseMenu is pressed.
## Switches the scene to the MainMenu
func _on_main_menu_button_pressed() -> void:
	active_scene_manager.end_game.emit(self, true)


## Called when the Quit button inside the PauseMenu is pressed.
## Exits the game
func _on_quit_button_pressed() -> void:
	active_scene_manager.end_game.emit(self, false)


## Called when the About button inside the PauseMenu is pressed.
## Switches the scene to the AboutMenu
func _on_about_button_pressed() -> void:
	about_menu.previous_menu = self
	active_scene_manager.switch_active_scene.emit(self, about_menu)
