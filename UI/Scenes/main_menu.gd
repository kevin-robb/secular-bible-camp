class_name MainMenu
extends MenuBase

## Reference to options menu
@export var options_menu: OptionsMenu
## Reference to about menu
@export var about_menu: AboutMenu

@onready var play_button: Button = $CanvasLayer/MainMenuMarginContainer/MainMenuVBoxContainer/ButtonsHBoxContainer/ButtonsVBoxContainer/PlayButton


func _ready() -> void:
	assert(options_menu, "Must drag OptionsMenu reference onto MainMenu")
	assert(about_menu, "Must drag AboutMenu reference onto MainMenu")


## Called when the Play button inside the MainMenu is pressed.
## Switches the scene to the main game
func _on_play_button_pressed() -> void:
	active_scene_manager.start_game.emit(self)


## Called when the Options button inside the MainMenu is pressed.
## Switches the scene to the OptionsMenu
func _on_options_button_pressed() -> void:
	options_menu.previous_menu = self
	active_scene_manager.switch_active_scene.emit(self, options_menu)


## Called when the Quit button inside the MainMenu is pressed.
## Exits the game
func _on_quit_button_pressed() -> void:
	active_scene_manager.end_game.emit(self, false)


## Called when the About button inside the MainMenu is pressed.
## Switches the scene to the AboutMenu
func _on_about_button_pressed() -> void:
	about_menu.previous_menu = self
	active_scene_manager.switch_active_scene.emit(self, about_menu)
