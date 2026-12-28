extends Node

## Loaded on first use rather than preload()ed with this autoload at launch
const TEXT_BOX_PATH: String = "res://UI/Scenes/text_box.tscn"

var dialog_lines: Array[String] = []
var current_line_index: int = 0

var text_box: TextBox
var text_box_position: Vector2

## Sound for each letter; null = the default one
var speech_sound: SoundEffect

var is_dialog_active: bool = false
var can_advance_line: bool = false

## Reason for dialog to be interrupted
enum INTERRUPT_CAUSE { NONE, SPEAKER_DEATH, SPEAKER_HIT, PLAYER_WALKED_AWAY }
## Flag to allow interrupting display, like when the speaker dies
var need_to_interrupt: bool = false

var auto_hide_timer: Timer

## Signal emitted when current dialog has finished being displayed
signal dialog_finished()


func start_dialog(position: Vector2, lines: Array[String], p_speech_sound: SoundEffect = null) -> void:
	if is_dialog_active:
		return
	dialog_lines = lines
	text_box_position = position
	speech_sound = p_speech_sound
	_show_text_box()
	is_dialog_active = true


func _show_text_box() -> void:
	text_box = (load(TEXT_BOX_PATH) as PackedScene).instantiate()
	text_box.finished_displaying.connect(_on_text_box_finished_displaying)
	UIStyle.ignore_lighting(text_box)
	get_tree().root.add_child(text_box)
	text_box.global_position = text_box_position
	text_box.display_text(dialog_lines[current_line_index], speech_sound)
	can_advance_line = false


func _on_text_box_finished_displaying() -> void:
	can_advance_line = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("advance_dialog"):
		_advance_dialog_or_finish()


func _advance_dialog_or_finish() -> void:
	if not is_dialog_active or not can_advance_line:
		return
	current_line_index += 1
	if auto_hide_timer:
		auto_hide_timer.stop()
		auto_hide_timer.queue_free()
		# fade it out, since the text was interrupted, and this is likely not caused by user pressing button
		var tween: Tween = get_tree().create_tween()
		tween.tween_property(text_box, "modulate:a", 0.0, 1.0).set_ease(Tween.EASE_OUT)
		tween.play()
		tween.finished.connect(text_box.queue_free)
	else:
		text_box.queue_free()
	if need_to_interrupt or current_line_index >= dialog_lines.size():
		need_to_interrupt = false
		is_dialog_active = false
		current_line_index = 0
		dialog_finished.emit()
		return
	# New text box for next line
	_show_text_box()


## Close any dialog immediately, without the interrupted-dialog fade (e.g. when its level is unloaded)
func end_dialog() -> void:
	if not is_dialog_active:
		return
	if is_instance_valid(auto_hide_timer):
		auto_hide_timer.queue_free()
	auto_hide_timer = null
	if is_instance_valid(text_box):
		text_box.queue_free()
	need_to_interrupt = false
	is_dialog_active = false
	current_line_index = 0
	dialog_finished.emit()


## Interrupt the dialog immediately; e.g., when the speaker is shot or killed
func interrupt_dialog(cause: INTERRUPT_CAUSE = INTERRUPT_CAUSE.NONE) -> void:
	assert(cause != INTERRUPT_CAUSE.NONE, "Cannot interrupt w/o cause")
	if text_box:
		text_box.need_to_interrupt = true
	var fade_time: float = 1.0 # duration of text box fadeout in seconds
	match cause:
		INTERRUPT_CAUSE.PLAYER_WALKED_AWAY:
			# softer response for walking away
			fade_time = 3.0
			dialog_lines = ["", "oh... bye?"]
			current_line_index = 0
			_advance_dialog_or_finish()
		INTERRUPT_CAUSE.SPEAKER_HIT:
			fade_time = 2.0
			dialog_lines = ["", "bruh"]
			current_line_index = 0
			_advance_dialog_or_finish()
		INTERRUPT_CAUSE.SPEAKER_DEATH:
			# skip all remaining pages/lines
			need_to_interrupt = true
	# set it up so text box will automatically close after a few seconds, if the player doesn't advance the dialog.
	if not auto_hide_timer:
		auto_hide_timer = Timer.new()
		auto_hide_timer.autostart = true
		auto_hide_timer.wait_time = fade_time
		auto_hide_timer.timeout.connect(_advance_dialog_or_finish)
		add_child(auto_hide_timer)
