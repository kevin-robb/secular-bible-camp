class_name StatsMenuEntry
extends Control

@export var stat_key: String
@export var texture: Texture2D

@onready var sprite : Sprite2D = $ItemSprite
@onready var label : Label = $Label


var stat_value: float:
	set(val):
		stat_value = val
		# for display, truncate decimal part if it's zero
		label.text = str(val) if val != int(val) else str(int(val))

func _ready() -> void:
	assert(stat_key)
	assert(texture)
	sprite.texture = texture
