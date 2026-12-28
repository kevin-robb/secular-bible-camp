extends MarginContainer

class_name TextBox

@onready var label: Label = $MarginContainer/Label
@onready var timer: Timer = $LetterDisplayTimer
@onready var next_indicator: AnimatedSprite2D = $NinePatchRect/ControlBottomRight/NextIndicator

## Key in SoundManager.db for sound to play when a letter is typed
var sfx_key: String = "DialogText"

## Maximum number of characters wide to show in a text box
const MAX_WIDTH: int = 256

## Current text to display
var text: String = ""
## Index of letter currently being added to the display
var letter_index: int = 0

## Time in seconds displayed per letter
var letter_time: float = 0.03
## Time in seconds displayed per space
var space_time: float = 0.06
## Time in seconds displayed per punctuation mark
var punctuation_time: float = 0.06

signal finished_displaying()

## Flag to allow interrupting display, like when the speaker dies
var need_to_interrupt: bool = false


func _ready() -> void:
	next_indicator.visible = false
	scale = Vector2.ZERO


func display_text(text_to_display: String, speech_sfx_key: String = "DialogText") -> void:
	assert(speech_sfx_key in SoundManager.db.keys(), "Invalid speech sound effect key, see SoundManager.db")
	text = text_to_display
	label.text = text_to_display
	sfx_key = speech_sfx_key

	await resized
	var max_width: int = UIStyle.scaled_text_width(MAX_WIDTH)
	custom_minimum_size.x = min(size.x, max_width)
	if size.x > max_width:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD
		await resized # wait for x resize
		await resized # wait for y resize
		custom_minimum_size.y = size.y

	global_position.x -= size.x / 2 #* scale.x
	global_position.y -= (size.y + 24) #* scale.y

	label.text = ""
	# popup animation from bottom center
	pivot_offset = Vector2(size.x / 2, size.y)
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(self, "scale", Vector2(1, 1), 0.15).set_trans(Tween.TRANS_BACK)

	_display_letter()


func _display_letter() -> void:
	# Check for interruption
	if need_to_interrupt:
		label.text += "-"
		# TODO something crazy to make the sound stand out
		await SoundManager.play_sound(sfx_key).finished
		finished_displaying.emit()
		next_indicator.visible = false
		return

	label.text += text[letter_index]
	letter_index += 1
	if letter_index >= text.length():
		finished_displaying.emit()
		next_indicator.visible = true
		return

	match text[letter_index]:
		"!", ".", ",", "?":
			timer.start(punctuation_time)
		" ":
			timer.start(space_time)
		_:
			timer.start(letter_time)
			# play sound when letter is shown
			var _pitch_scale: float = 0.3 if text[letter_index] in ["a", "e", "i", "o", "u"] else 0.1
			await SoundManager.play_sound(sfx_key).finished # TODO add a way to pass varying pitch_scale w/o duplicating sfx instance


func _on_letter_display_timer_timeout() -> void:
	_display_letter()
