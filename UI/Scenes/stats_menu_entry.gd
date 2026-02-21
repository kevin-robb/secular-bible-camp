class_name StatsMenuEntry
extends Control

@export var stat_key: String
@export var texture: Texture2D

@onready var sprite : Sprite2D = $ItemSprite
@onready var label : Label = $Label

## Whether mouse is hovering over entry
var hover_active: bool = false
## Label for the current stat; saved here to allow the actual label to be multipurpose
var stat_label: String

var stat_value: float:
	set(val):
		stat_value = val
		# for display, truncate decimal part if it's zero
		stat_label = str(val) if val != int(val) else str(int(val))
		if not hover_active:
			label.text = stat_label

func _ready() -> void:
	assert(stat_key)
	assert(texture)
	sprite.texture = texture


func _on_mouse_entered() -> void:
	hover_active = true
	label.text = stat_key  # show hover tooltip


func _on_mouse_exited() -> void:
	hover_active = false
	label.text = stat_label  # show number
