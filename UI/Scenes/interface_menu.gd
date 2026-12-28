class_name InterfaceMenu
extends MenuBase
## Options for how the game's UI looks and what it shows. Changes apply (and save) immediately.

@onready var font_style_option_button: OptionButton = %FontStyleOptionButton
@onready var title_font_option_button: OptionButton = %TitleFontOptionButton
@onready var font_size_option_button: OptionButton = %FontSizeOptionButton
@onready var text_outline_option_button: OptionButton = %TextOutlineOptionButton
@onready var controls_hud_check_box: CheckBox = %ControlsHudCheckBox
@onready var aim_indicator_check_box: CheckBox = %AimIndicatorCheckBox
@onready var fps_check_box: CheckBox = %FpsCheckBox
@onready var damage_numbers_check_box: CheckBox = %DamageNumbersCheckBox
@onready var back_button: Button = %BackButton


## Read current options from config, assign them across the codebase, then disable self until activated
func _ready() -> void:
	back_button.pressed.connect(go_to_previous_menu)

	for style: String in UIStyle.FONT_STYLES:
		_add_option(font_style_option_button, UIStyle.FONT_STYLES[style].name, style, UIStyle.font_style)
		_add_option(title_font_option_button, UIStyle.FONT_STYLES[style].name, style, UIStyle.title_font_style)
	for font_size: String in UIStyle.FONT_SIZES:
		_add_option(font_size_option_button, UIStyle.FONT_SIZES[font_size].name, font_size, UIStyle.font_size)
	for outline: String in UIStyle.TEXT_OUTLINES:
		_add_option(text_outline_option_button, UIStyle.TEXT_OUTLINES[outline].name, outline, UIStyle.text_outline)
	font_style_option_button.item_selected.connect(_on_font_style_selected)
	title_font_option_button.item_selected.connect(_on_title_font_selected)
	font_size_option_button.item_selected.connect(_on_font_size_selected)
	text_outline_option_button.item_selected.connect(_on_text_outline_selected)

	# each of these saves itself when set (see GlobalSettings)
	GlobalSettings.show_controls_hud = ConfigFileHandler.load_setting("interface", "show_controls_hud", DevSettings.current.default_show_controls_hud)
	GlobalSettings.always_show_aim_indicator = ConfigFileHandler.load_setting("interface", "always_show_aim_indicator", DevSettings.current.default_always_show_aim)
	GlobalSettings.show_fps = ConfigFileHandler.load_setting("interface", "show_fps", DevSettings.current.default_show_fps)
	GlobalSettings.show_damage_numbers = ConfigFileHandler.load_setting("interface", "show_damage_numbers", DevSettings.current.default_show_damage_numbers)
	_refresh_check_boxes()
	controls_hud_check_box.toggled.connect(func(on: bool) -> void: GlobalSettings.show_controls_hud = on)
	aim_indicator_check_box.toggled.connect(func(on: bool) -> void: GlobalSettings.always_show_aim_indicator = on)
	fps_check_box.toggled.connect(func(on: bool) -> void: GlobalSettings.show_fps = on)
	damage_numbers_check_box.toggled.connect(func(on: bool) -> void: GlobalSettings.show_damage_numbers = on)

	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED


## Refresh when shown, since the controls HUD can also change via the dev console
func toggle_visible(on: bool) -> void:
	if on:
		_refresh_check_boxes()
	super(on)


func _refresh_check_boxes() -> void:
	controls_hud_check_box.set_pressed_no_signal(GlobalSettings.show_controls_hud)
	aim_indicator_check_box.set_pressed_no_signal(GlobalSettings.always_show_aim_indicator)
	fps_check_box.set_pressed_no_signal(GlobalSettings.show_fps)
	damage_numbers_check_box.set_pressed_no_signal(GlobalSettings.show_damage_numbers)


## Add a dropdown option that stands for a settings key, selecting it if it's the current one
func _add_option(button: OptionButton, text: String, key: String, current_key: String) -> void:
	button.add_item(text)
	var index: int = button.item_count - 1
	button.set_item_metadata(index, key)
	if key == current_key:
		button.select(index)


func _on_font_style_selected(index: int) -> void:
	UIStyle.font_style = font_style_option_button.get_item_metadata(index)


func _on_title_font_selected(index: int) -> void:
	UIStyle.title_font_style = title_font_option_button.get_item_metadata(index)


func _on_font_size_selected(index: int) -> void:
	UIStyle.font_size = font_size_option_button.get_item_metadata(index)


func _on_text_outline_selected(index: int) -> void:
	UIStyle.text_outline = text_outline_option_button.get_item_metadata(index)
