extends Control
class_name KeybindingsMenu

## Reference to previous scene to go Back to
@export var previous_menu: Control
@onready var active_scene_manager: MenuScenesManager = $"../.."

const KEYBINDINGS_MENU_INPUT_BUTTON: PackedScene = preload("res://UI/Scenes/keybindings_menu_input_button.tscn")

@onready var action_list: VBoxContainer = $PanelContainer/MarginContainer/VBoxContainer/ScrollContainer/ActionList

## Whether currently remapping a key
var is_remapping := false
## If set, action being remapped
var action_to_remap = null
## If set, button to remap
var remapping_button = null

func _ready() -> void:
	create_action_list()
	process_mode = Node.PROCESS_MODE_DISABLED
	
func create_action_list() -> void:
	InputMap.load_from_project_settings()
	for c in action_list.get_children():
		c.queue_free()
	
	for action in InputMap.get_actions():
		if action.substr(0, 3) == "ui_": continue  # skip built-in
		var button = KEYBINDINGS_MENU_INPUT_BUTTON.instantiate()
		var action_label = button.find_child("ActionLabel")
		var input_label = button.find_child("InputLabel")
		action_label.text = _sanitize_action_name(action)
		var events = InputMap.action_get_events(action)
		input_label.text = "" if events.is_empty() else events[0].as_text().trim_suffix(" (Physical)")
		action_list.add_child(button)

## Clean up the official input map's action_name into a more display-friendly version
func _sanitize_action_name(action: String) -> String:
	var out: String = ""
	var start_of_word := true
	for c in action:
		if c == '_':
			if not start_of_word:
				out += ' '
			start_of_word = true
		else:
			if start_of_word:
				start_of_word = false
				out += c.to_upper()
			else:
				out += c
	return out


func _on_back_button_pressed() -> void:
	active_scene_manager.switch_active_scene.emit(self, previous_menu)
