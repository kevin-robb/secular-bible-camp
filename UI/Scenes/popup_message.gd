class_name PopupMessage
extends MarginContainer

@onready var item_sprite: Sprite2D = $ItemSprite
@onready var margin_container: MarginContainer = $MarginContainer
@onready var label: Label = $MarginContainer/Label
var auto_hide_timer: Timer

## Key in SoundManager.db for sound to play when popup appears
const SFX_KEY: String = "DialogText"
## Maximum text box width [px], additional text adds a new row
const MAX_WIDTH: int = 256

## Current text to display
var text_to_display: String
## Sprite texture to display
var upgrade_image: Texture2D
## How long to show the popup before fading out [s]
var fade_time: float = 1.0


## Initialization function
func init(text: String, sprite: Texture2D, pos: Vector2) -> void:
	text_to_display = text
	upgrade_image = sprite
	global_position = pos
	# Make popup duration longer the more text there is to read
	fade_time = len(text) / 30.0


## Called when entering node tree; setup and trigger the popup
func _ready() -> void:
	assert(SFX_KEY in SoundManager.db.keys(), "Invalid speech sound effect key, see SoundManager.db")
	assert(upgrade_image, "Must set upgrade sprite")
	assert(text_to_display, "Must set upgrade text")
	scale = Vector2.ZERO # start out hidden, will grow on popup
	label.text = text_to_display
	item_sprite.texture = upgrade_image

	margin_container["theme_override_constants/margin_bottom"] = 8
	await resized
	var max_width: int = UIStyle.scaled_text_width(MAX_WIDTH)
	custom_minimum_size.x = min(size.x, max_width)
	if size.x > max_width:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD
		await resized # wait for x resize
		await resized # wait for y resize
		custom_minimum_size.y = size.y
	else:
		# only one row of text; force the textbox to be tall enough so the image fits
		custom_minimum_size.y = 64
	global_position.x -= size.x / 2
	global_position.y -= (size.y + 24)

	# popup animation from bottom center
	pivot_offset = Vector2(size.x / 2, size.y)
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(self, "scale", Vector2(1, 1), 0.15).set_trans(Tween.TRANS_BACK)
	# play the popup sound
	await SoundManager.play_sound(SFX_KEY).finished
	# set it up so text box will automatically close after a few seconds
	if not auto_hide_timer:
		auto_hide_timer = Timer.new()
		auto_hide_timer.autostart = true
		auto_hide_timer.wait_time = fade_time
		auto_hide_timer.timeout.connect(_on_message_auto_hide)
		add_child(auto_hide_timer)


## Called after auto-fade timeout; fade and free this node
func _on_message_auto_hide() -> void:
	if auto_hide_timer:
		auto_hide_timer.stop()
		auto_hide_timer.queue_free()
	# fade it out; queue_free this node on finish
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 1.0).set_ease(Tween.EASE_OUT)
	tween.play()
	tween.finished.connect(queue_free)
