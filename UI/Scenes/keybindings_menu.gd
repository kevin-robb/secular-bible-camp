class_name KeybindingsMenu
extends MenuBase
## Rebinding menu with separate tabs for Keyboard & Mouse and Controller bindings.
## Bindings themselves are owned by the InputManager autoload.

const KEYBINDINGS_MENU_INPUT_BUTTON: PackedScene = preload("res://UI/Scenes/keybindings_menu_input_button.tscn")
const HINT_DEFAULT: String = "Select an action to rebind it."
@onready var v_box: VBoxContainer = $CanvasLayer/PanelContainer/MarginContainer/VBoxContainer
@onready var scroll_container: ScrollContainer = $CanvasLayer/PanelContainer/MarginContainer/VBoxContainer/ScrollContainer
@onready var action_list: VBoxContainer = $CanvasLayer/PanelContainer/MarginContainer/VBoxContainer/ScrollContainer/ActionList
@onready var back_button: Button = $CanvasLayer/PanelContainer/MarginContainer/VBoxContainer/BackButton

## Device whose bindings are currently listed
var shown_device: InputManager.Device = InputManager.Device.KEYBOARD_AND_MOUSE
## Whether currently remapping a key
var is_remapping: bool = false
## If set, action being remapped
var action_to_remap: StringName
## If set, button to remap
var remapping_button: Button

var _tab_buttons: Dictionary[InputManager.Device, Button] = { }
var _hint_label: Label


func _ready() -> void:
	back_button.pressed.connect(go_to_previous_menu)
	scroll_container.follow_focus = true # keep the focused row visible during controller navigation
	_build_tabs()
	_hint_label = Label.new()
	_hint_label.text = HINT_DEFAULT
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v_box.add_child(_hint_label)
	v_box.move_child(_hint_label, 1)
	UIStyle.style_changed.connect(_fit_rows)
	_select_tab(InputManager.active_device)
	process_mode = Node.PROCESS_MODE_DISABLED


## Open on the tab for whichever device the player is using.
func toggle_visible(on: bool) -> void:
	if on:
		_cancel_remap()
		_select_tab(InputManager.active_device)
	super(on)


func _build_tabs() -> void:
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	var group := ButtonGroup.new()
	for device in InputManager.DEVICES:
		var tab := Button.new()
		tab.text = InputManager.DEVICE_NAMES[device]
		tab.toggle_mode = true
		tab.button_group = group
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(_select_tab.bind(device))
		tabs.add_child(tab)
		_tab_buttons[device] = tab
	v_box.add_child(tabs)
	v_box.move_child(tabs, 0)


func _select_tab(device: InputManager.Device) -> void:
	_cancel_remap()
	shown_device = device
	_tab_buttons[device].set_pressed_no_signal(true)
	_create_action_list()


## Generate the list of action-key buttons for the shown device
func _create_action_list() -> void:
	for c in action_list.get_children():
		action_list.remove_child(c)
		c.queue_free()

	var first_row: Button
	for action in InputManager.get_rebindable_actions(shown_device):
		var button: Button = KEYBINDINGS_MENU_INPUT_BUTTON.instantiate()
		# make rows reachable (and visibly highlighted) with controller/keyboard navigation
		button.focus_mode = Control.FOCUS_ALL
		button.add_theme_stylebox_override("focus", button.get_theme_stylebox("hover"))
		var action_label: Label = button.find_child("ActionLabel")
		var input_label: Label = button.find_child("InputLabel")
		action_label.text = InputManager.get_action_display_name(action)
		input_label.text = InputManager.get_action_text(action, shown_device)
		action_list.add_child(button)
		button.pressed.connect(_on_input_button_pressed.bind(button, action))
		@warning_ignore("unassigned_variable")
		if not first_row:
			first_row = button
	_fit_rows()
	first_selected_button = first_row if first_row else back_button
	if visible:
		first_selected_button.grab_focus.call_deferred()


## Make each row tall enough for its text (a Button doesn't do so for its child nodes)
func _fit_rows() -> void:
	for row: Button in action_list.get_children():
		row.custom_minimum_size.y = (row.get_node("MarginContainer") as Control).get_combined_minimum_size().y


## When an action-key button is pressed, begin listening for an input to remap to
func _on_input_button_pressed(button: Button, action: StringName) -> void:
	if is_remapping:
		return
	is_remapping = true
	action_to_remap = action
	remapping_button = button
	match shown_device:
		InputManager.Device.GAMEPAD:
			button.find_child("InputLabel").text = "Press a button..."
			_hint_label.text = "Press a controller button, trigger, or stick direction. Press any key to cancel."
		InputManager.Device.KEYBOARD_ONLY:
			button.find_child("InputLabel").text = "Press a key..."
			_hint_label.text = "Press a key. Press a mouse or controller button to cancel."
		_:
			button.find_child("InputLabel").text = "Press a key..."
			_hint_label.text = "Press a key or mouse button. Press any controller button to cancel."


## During remapping, capture the next deliberate input. Input from the other device cancels.
func _input(event: InputEvent) -> void:
	if not is_remapping:
		return
	if not InputManager.is_device_event(event) or event is InputEventMouseMotion:
		return
	# swallow everything (including releases) so it doesn't also navigate the menu or trigger actions
	get_viewport().set_input_as_handled()
	if not InputManager.is_deliberate_input(event):
		return
	if not InputManager.event_belongs_to(event, shown_device):
		_cancel_remap()
		return
	InputManager.rebind(action_to_remap, shown_device, event)
	_finish_remap()


func _finish_remap() -> void:
	is_remapping = false
	_hint_label.text = HINT_DEFAULT
	if is_instance_valid(remapping_button):
		remapping_button.find_child("InputLabel").text = InputManager.get_action_text(action_to_remap, shown_device)


func _cancel_remap() -> void:
	if is_remapping:
		_finish_remap()


## When Reset is pressed, revert all keybindings (all devices) to default
func _on_reset_button_pressed() -> void:
	_cancel_remap()
	InputManager.reset_to_defaults()
	_create_action_list()
