class_name DevSettingsMenu
extends MenuBase
## Lists every setting in DevSettings, whatever they are, with a fitting control for each.
## Changes apply right away, and are saved into the project as the new defaults.

## Wait until there haven't been changes for this long before saving [s], since dragging a slider makes lots of them
const SAVE_DELAY: float = 0.5
const CONTROL_WIDTH: float = 340.0

## The controls for one setting
class Row:
	var container: HBoxContainer
	var section: String
	## Lowercase text to search in
	var search_text: String
	var reset_button: Button
	## Shows a value in the control, without changing the setting
	var show_value: Callable

@onready var hint_label: Label = %HintLabel
@onready var search_line_edit: LineEdit = %SearchLineEdit
@onready var section_option_button: OptionButton = %SectionOptionButton
@onready var settings_container: VBoxContainer = %Settings
@onready var description_label: Label = %DescriptionLabel
@onready var back_button: Button = %BackButton

var _rows: Dictionary[StringName, Row] = { }
var _section_labels: Dictionary[String, Label] = { }
var _save_timer: Timer


func _ready() -> void:
	super()
	back_button.pressed.connect(go_to_previous_menu)
	search_line_edit.text_changed.connect(func(_text: String) -> void: _apply_filter())
	section_option_button.item_selected.connect(func(_index: int) -> void: _apply_filter())
	_setup_text_field(search_line_edit)
	if DevSettings.can_save():
		hint_label.text = "Changes apply right away, and are saved in the project as the new defaults"
	else:
		hint_label.text = "Changes only last until you quit, since this is an exported build"
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.ignore_time_scale = true # which is 0 in menus
	_save_timer.timeout.connect(DevSettings.current.save)
	add_child(_save_timer)
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED


func toggle_visible(on: bool) -> void:
	if on:
		if _rows.is_empty():
			_create_rows() # not until it's needed, since there are a lot
		for setting in _rows:
			_refresh_row(setting) # some can also be changed with the console
	elif is_node_ready():
		DisplayManager.set_typing(false)
		_save_now()
	super(on)


func _exit_tree() -> void:
	_save_now()


## Save now if there are unsaved changes
func _save_now() -> void:
	if _save_timer and not _save_timer.is_stopped():
		_save_timer.stop()
		DevSettings.current.save()


func _create_rows() -> void:
	section_option_button.add_item("All Sections")
	for info in DevSettings.current.get_settings():
		var section: String = info.section
		if section not in _section_labels:
			var label := Label.new()
			label.text = section
			label.add_theme_font_size_override(&"font_size", 24)
			settings_container.add_child(label)
			_section_labels[section] = label
			section_option_button.add_item(section)
		_create_row(info)


func _create_row(info: Dictionary) -> void:
	var setting: StringName = info.name
	var row := Row.new()
	_rows[setting] = row
	row.section = info.section
	row.search_text = ("%s %s %s %s" % [info.name, _get_label(info), info.section, info.description]).to_lower()
	row.container = HBoxContainer.new()
	settings_container.add_child(row.container)

	var label := Label.new()
	label.text = _get_label(info)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.container.add_child(label)

	row.reset_button = Button.new()
	row.reset_button.text = "Reset"
	row.reset_button.pressed.connect(func() -> void:
		_change(setting, DevSettings.current.get_original_value(setting))
		_refresh_row(setting)
	)
	row.container.add_child(row.reset_button)

	var control: Control = _create_control(info, row)
	control.custom_minimum_size.x = CONTROL_WIDTH
	row.container.add_child(control)

	# describe the setting the mouse is on, or that's selected with the keyboard or a controller
	var describe: Callable = func() -> void: _describe(info)
	row.container.mouse_entered.connect(describe)
	for child: Control in row.container.find_children("*", "Control", true, false):
		child.mouse_entered.connect(describe)
		child.focus_entered.connect(describe)


func _get_label(info: Dictionary) -> String:
	return String(info.name).capitalize()


func _describe(info: Dictionary) -> void:
	var original: Variant = DevSettings.current.get_original_value(info.name)
	if info.type == TYPE_INT and info.hint == PROPERTY_HINT_ENUM:
		original = String(info.hint_string).get_slice(",", original).get_slice(":", 0)
	description_label.text = "%s\n%s (originally %s)" % [info.description, info.name, original]


## Make a control fitting the setting's type, and set row.show_value
func _create_control(info: Dictionary, row: Row) -> Control:
	var setting: StringName = info.name
	if info.hint == PROPERTY_HINT_ENUM:
		var button := OptionButton.new()
		for choice in String(info.hint_string).split(","):
			button.add_item(choice.get_slice(":", 0))
		if info.type == TYPE_INT:
			button.item_selected.connect(func(index: int) -> void: _change(setting, index))
			row.show_value = button.select
		else:
			button.item_selected.connect(func(index: int) -> void: _change(setting, button.get_item_text(index)))
			row.show_value = func(value: String) -> void:
				button.select(range(button.item_count).map(button.get_item_text).find(value))
		return button
	match info.type:
		TYPE_BOOL:
			var check_box := CheckBox.new()
			check_box.toggled.connect(func(on: bool) -> void: _change(setting, on))
			row.show_value = check_box.set_pressed_no_signal
			return check_box
		TYPE_INT, TYPE_FLOAT:
			var box := HBoxContainer.new()
			var slider := HSlider.new()
			slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			slider.scrollable = false # so scrolling through the list doesn't change it
			box.add_child(slider)
			var spin_box: SpinBox = _create_spin_box(info)
			box.add_child(spin_box)
			spin_box.share(slider) # they show the same value from now on
			spin_box.value_changed.connect(func(value: float) -> void:
				if info.type == TYPE_INT:
					_change(setting, roundi(value))
				else:
					_change(setting, value)
			)
			row.show_value = func(value: float) -> void:
				spin_box.set_value_no_signal(value)
				# this doesn't update the controls sharing it
				slider.queue_redraw()
			return box
		TYPE_VECTOR2:
			var box := HBoxContainer.new()
			var x: SpinBox = _create_spin_box(info)
			var y: SpinBox = _create_spin_box(info)
			for spin_box: SpinBox in [x, y]:
				spin_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				spin_box.value_changed.connect(func(_value: float) -> void: _change(setting, Vector2(x.value, y.value)))
				box.add_child(spin_box)
			row.show_value = func(value: Vector2) -> void:
				x.set_value_no_signal(value.x)
				y.set_value_no_signal(value.y)
			return box
		TYPE_COLOR:
			var button := ColorPickerButton.new()
			button.color_changed.connect(func(color: Color) -> void: _change(setting, color))
			row.show_value = func(color: Color) -> void: button.color = color
			return button
		TYPE_STRING:
			var line_edit := LineEdit.new()
			line_edit.text_changed.connect(func(text: String) -> void: _change(setting, text))
			row.show_value = func(text: String) -> void:
				if line_edit.text != text:
					line_edit.text = text
			_setup_text_field(line_edit)
			return line_edit
	var unsupported := Label.new()
	unsupported.text = "Edit in the inspector"
	row.show_value = func(_value: Variant) -> void: pass
	return unsupported


## A number field with the limits from the setting's @export_range
func _create_spin_box(info: Dictionary) -> SpinBox:
	var spin_box := SpinBox.new()
	var limits: PackedStringArray = String(info.hint_string).split(",") if info.hint == PROPERTY_HINT_RANGE else PackedStringArray()
	spin_box.step = 1.0 if info.type == TYPE_INT else 0.01
	if limits.size() >= 2:
		spin_box.min_value = limits[0].to_float()
		spin_box.max_value = limits[1].to_float()
		if limits.size() >= 3 and limits[2].is_valid_float():
			spin_box.step = limits[2].to_float()
	spin_box.allow_greater = limits.is_empty() or "or_greater" in limits
	spin_box.allow_lesser = limits.is_empty() or "or_less" in limits
	spin_box.custom_minimum_size.x = 110.0
	_setup_text_field(spin_box.get_line_edit())
	return spin_box


## Let every key be typed, including those that do something in the game or in menus
func _setup_text_field(line_edit: LineEdit) -> void:
	line_edit.editing_toggled.connect(DisplayManager.set_typing)


func _change(setting: StringName, value: Variant) -> void:
	DevSettings.current.change(setting, value)
	_update_reset_button(setting)
	if DevSettings.can_save():
		_save_timer.start(SAVE_DELAY)


func _refresh_row(setting: StringName) -> void:
	_rows[setting].show_value.call(DevSettings.current.get(setting))
	_update_reset_button(setting)


## Only show it if there's something to reset (but keep its space, so the controls stay lined up)
func _update_reset_button(setting: StringName) -> void:
	var is_original: bool = DevSettings.current.get(setting) == DevSettings.current.get_original_value(setting)
	var button: Button = _rows[setting].reset_button
	button.disabled = is_original
	button.modulate.a = 0.0 if is_original else 1.0
	button.focus_mode = Control.FOCUS_NONE if is_original else Control.FOCUS_ALL


## Only show the settings that match the search and the section
func _apply_filter() -> void:
	description_label.text = ""
	var words: PackedStringArray = search_line_edit.text.to_lower().split(" ", false)
	var section: String = section_option_button.get_item_text(section_option_button.selected) if section_option_button.selected > 0 else ""
	var shown_sections: Dictionary[String, bool] = { }
	for row: Row in _rows.values():
		var matches: bool = section in ["", row.section]
		for word in words:
			matches = matches and word in row.search_text
		row.container.visible = matches
		if matches:
			shown_sections[row.section] = true
	for s in _section_labels:
		_section_labels[s].visible = shown_sections.has(s)
