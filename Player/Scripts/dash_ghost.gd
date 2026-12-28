extends Sprite2D


func _ready() -> void:
	z_index = 2
	global_position = global_position.round() # see Entity.snap_to_pixel
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(self, "self_modulate:a", 0.0, DevSettings.current.dash_ghost_fade_time).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.play()
	await tween.finished
	queue_free()
