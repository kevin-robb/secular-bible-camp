extends Sprite2D

var fade_time : float = 1  # sec to fade out

func _ready() -> void:
	top_level = true
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(self, "self_modulate:a", 0.0, fade_time).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.play()
	await tween.finished
	queue_free()
