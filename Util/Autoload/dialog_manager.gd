extends Node

const TEXT_BOX = preload("res://Objects/Scenes/text_box.tscn")

var dialog_lines: Array[String] = []
var current_line_index: int = 0

var text_box
var text_box_position: Vector2

const DEFAULT_SOUND = preload("res://Sound/hover.wav")
var sfx: AudioStream

var is_dialog_active := false
var can_advance_line := false

## Signal emitted when current dialog has finished being displayed
signal dialog_finished()

func start_dialog(position: Vector2, lines: Array[String], speech_sfx: AudioStream = DEFAULT_SOUND) -> void:
	if is_dialog_active:
		return
	dialog_lines = lines
	text_box_position = position
	sfx = speech_sfx
	_show_text_box()
	is_dialog_active = true

func _show_text_box() -> void:
	text_box = TEXT_BOX.instantiate()
	text_box.finished_displaying.connect(_on_text_box_finished_displaying)
	get_tree().root.add_child(text_box)
	text_box.global_position = text_box_position
	text_box.display_text(dialog_lines[current_line_index], sfx)
	can_advance_line = false
	
func _on_text_box_finished_displaying() -> void:
	can_advance_line = true
	
func _unhandled_input(event: InputEvent) -> void:
	if (
		event.is_action_pressed("advance_dialog") and
		is_dialog_active and
		can_advance_line
	):
		text_box.queue_free()
		current_line_index += 1
		if current_line_index >= dialog_lines.size():
			print("finishing dialog")
			is_dialog_active = false
			current_line_index = 0
			dialog_finished.emit()
			return

		_show_text_box()
