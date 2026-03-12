extends CanvasLayer
# https://shaggydev.com/2024/01/09/dev-console/
# TODO Make this scene AutoLoad and also add all the actual features and stuff

@onready var line_edit: LineEdit = $Container/Contents/LineEdit


# Source: https://docs.godotengine.org/en/stable/classes/class_expression.html
var expression = Expression.new()

func _ready() -> void:
	line_edit.text_submitted.connect(self._on_text_submitted)

func _on_text_submitted(command) -> void:
	var error = expression.parse(command)
	if error != OK:
		print(expression.get_error_text())
		return
	var result = expression.execute()
	if not expression.has_execute_failed():
		line_edit.text = str(result)
