extends MenuBase
class_name AboutMenu

@onready var back_button: Button = $CanvasLayer/MarginContainer/VBoxContainer/BackButton

func _ready() -> void:
	back_button.pressed.connect(go_to_previous_menu)
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
