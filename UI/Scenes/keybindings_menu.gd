extends MenuBase

class_name KeybindingsMenu

const KEYBINDINGS_MENU_INPUT_BUTTON: PackedScene = preload("res://UI/Scenes/keybindings_menu_input_button.tscn")
@onready var action_list: VBoxContainer = $CanvasLayer/PanelContainer/MarginContainer/VBoxContainer/ScrollContainer/ActionList
@onready var back_button: Button = $CanvasLayer/PanelContainer/MarginContainer/VBoxContainer/BackButton

## Whether currently remapping a key
var is_remapping: bool = false
## If set, action being remapped
var action_to_remap: String
## If set, button to remap
var remapping_button: Button


func _ready() -> void:
	back_button.pressed.connect(go_to_previous_menu)
	InputMap.load_from_project_settings()
	_load_keybindings_from_settings()
	_create_action_list()
	process_mode = Node.PROCESS_MODE_DISABLED


## Read keybindings from config file, delete current bindings, and set them to the ones from file
func _load_keybindings_from_settings() -> void:
	var keybindings: Dictionary[StringName, InputEvent] = ConfigFileHandler.load_keybindings()
	for action: String in keybindings.keys():
		InputMap.action_erase_events(action)
		InputMap.action_add_event(action, keybindings[action])
		if action == "interact":
			InteractionManager.set_base_text() # update in-game label for interact prompt


## Generate the list of action-key buttons for the menu
func _create_action_list() -> void:
	#InputMap.load_from_project_settings()
	for c in action_list.get_children():
		c.queue_free()

	for action in InputMap.get_actions():
		if action.substr(0, 3) == "ui_":
			continue # skip built-in
		if action.substr(0, 4) == "dev_" and not GlobalSettings.DEVELOPER_MODE:
			continue
		var button: Button = KEYBINDINGS_MENU_INPUT_BUTTON.instantiate()
		var action_label: Label = button.find_child("ActionLabel")
		var input_label: Label = button.find_child("InputLabel")
		action_label.text = _sanitize_action_name(action)
		#var events = InputMap.action_get_events(action)
		#input_label.text = "" if events.is_empty() else events[0].as_text().trim_suffix(" (Physical)")
		input_label.text = GlobalSettings.get_keybind_text(action)
		action_list.add_child(button)
		button.pressed.connect(_on_input_button_pressed.bind(button, action))


## Clean up the official input map's action_name into a more display-friendly version
func _sanitize_action_name(action: String) -> String:
	var out: String = ""
	var start_of_word: bool = true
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


## When an action-key button is pressed, begin listening for keypress to remap to
func _on_input_button_pressed(button: Button, action: String) -> void:
	if is_remapping:
		return
	is_remapping = true
	action_to_remap = action
	remapping_button = button
	button.find_child("InputLabel").text = "Press key to bind..."


## During keymapping, listen for keypress event to complete the keybind
func _input(event: InputEvent) -> void:
	if not is_remapping:
		return
	if (
			event is InputEventKey or
			(event is InputEventMouseButton and event.pressed)
	):
		# turn double-click into single-click
		if event is InputEventMouseButton and event.double_click:
			event.double_click = false

		InputMap.action_erase_events(action_to_remap)
		InputMap.action_add_event(action_to_remap, event)
		ConfigFileHandler.save_keybinding(action_to_remap, event)
		_update_action_list(remapping_button, event)
		is_remapping = false

		if action_to_remap == "interact":
			InteractionManager.set_base_text() # update in-game label for interact prompt

		accept_event() # stop the event propagating further up the tree


## When a rebind is complete, call this to update its text to the new key
func _update_action_list(button: Button, event: InputEvent) -> void:
	button.find_child("InputLabel").text = event.as_text().trim_suffix(" (Physical)")


## When Reset is pressed, revert all keybindings to default
func _on_reset_button_pressed() -> void:
	ConfigFileHandler.init_keybinding_config()
	_create_action_list()
