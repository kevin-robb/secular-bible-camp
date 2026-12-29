@tool
class_name ToolExample
extends EditorScript

# Run this script by pressing Ctrl+Shift+P,
# and search or scroll to Editor Scripts section.
# (Requires Godot 4.5+)

## Popup window instance
var window: Window


func _run() -> void:
	print("hello world")
	window = Window.new()
	EditorInterface.popup_dialog(window, Rect2(Vector2(100, 100), Vector2(1280, 720)))

	var button := Button.new()
	button.text = "Hello!"
	window.add_child(button)
	button.pressed.connect(_on_button_pressed)

	# can alternatively make an actual UI scene and add it to this window as a PackedScene.
	# NOTE any script that will interact with a @tool script MUST ALSO be annotated with @tool,
	# e.g., script for that UI scene

	# NOTE connecting window.close_requested to a defined function doesn't work,
	# but we can use an anonymous (lambda) function
	#window.close_requested.connect(_on_close_requested)
	window.close_requested.connect(
		func() -> void:
			window.queue_free()
	)


func _on_button_pressed() -> void:
	print("button pressed")
