extends Control
class_name MainMenu

@onready var main_menu_margin_container: MarginContainer = $MainMenuMarginContainer
@onready var options_menu: OptionsMenu = $OptionsMenu

func _ready() -> void:
	options_menu.exit_options_menu.connect(_on_options_menu_exit_button_pressed)

## Called when the Play button inside the MainMenu is pressed.
## Switches the scene to the main game
func _on_play_button_pressed() -> void:
	get_tree().change_scene_to_packed(GlobalSettings.MAIN_SCENE)
	#GlobalSettings.switch_scene(GlobalSettings.MAIN_SCENE)

## Called when the Options button inside the MainMenu is pressed.
## Switches the scene to the OptionsMenu
func _on_options_button_pressed() -> void:
	main_menu_margin_container.process_mode = Node.PROCESS_MODE_DISABLED
	main_menu_margin_container.visible = false
	options_menu.visible = true
	options_menu.process_mode = Node.PROCESS_MODE_INHERIT

## Called when the Quit button inside the MainMenu is pressed.
## Exits the game
func _on_quit_button_pressed() -> void:
	get_tree().quit()

## Called when the Back button inside the OptionsMenu is pressed
func _on_options_menu_exit_button_pressed() -> void:
	options_menu.process_mode = Node.PROCESS_MODE_DISABLED
	options_menu.visible = false
	main_menu_margin_container.visible = true
	main_menu_margin_container.process_mode = Node.PROCESS_MODE_INHERIT
