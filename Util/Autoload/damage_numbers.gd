extends Node
## Singleton to spawn visual damage number indicators on entities when they take damage.
## Called within the Health component shared by all damage-able entities.

const HORZ_SPREAD_PX_MEAN: float = 0
const HORZ_SPREAD_PX_STD: float = 10
const VERT_JUMP_PX_MEAN: float = 12
const VERT_JUMP_PX_STD: float = 6
const JUMP_TIME_SEC: float = 0.25 # duration of pop up/spread animation component
const FALL_TIME_SEC: float = 0.5 # duration of fall/shrink after apex
const FALL_DIST_PX: float = 20 # how far to fall after apex before disappearing


func display_number(value: int, position: Vector2, is_critical: bool = false) -> void:
	if not GlobalSettings.show_damage_numbers:
		return
	var number := Label.new()
	number.global_position = position
	number.text = str(value)
	number.z_index = 5 # in front of most things

	var color := "#FFF8" if value == 0 else ("#FFF" if not is_critical else "#B22")
	number.add_theme_color_override("font_color", Color(color))
	number.add_theme_font_size_override("font_size", 8) # scaled by UIStyle
	number.add_theme_color_override("font_shadow_color", Color.BLACK) # or a stroke, chosen by UIStyle
	number.add_theme_constant_override("shadow_offset_x", 1)
	number.add_theme_constant_override("shadow_offset_y", 1)

	UIStyle.ignore_lighting(number)
	call_deferred("add_child", number)

	await number.resized
	number.pivot_offset = Vector2(number.size / 2)

	var hspread: float = randfn(HORZ_SPREAD_PX_MEAN, HORZ_SPREAD_PX_STD)
	var vjump: float = randfn(VERT_JUMP_PX_MEAN, VERT_JUMP_PX_STD)

	var tween: Tween = get_tree().create_tween().set_parallel(true)
	tween.tween_property(number, "position:x", number.position.x - hspread, JUMP_TIME_SEC).set_ease(Tween.EASE_OUT)
	tween.tween_property(number, "position:y", number.position.y - vjump, JUMP_TIME_SEC).set_ease(Tween.EASE_OUT)
	tween.tween_property(number, "position:y", number.position.y - vjump + FALL_DIST_PX, FALL_TIME_SEC).set_ease(Tween.EASE_IN).set_delay(JUMP_TIME_SEC)
	tween.tween_property(number, "scale", Vector2.ZERO, JUMP_TIME_SEC).set_ease(Tween.EASE_IN).set_delay(FALL_TIME_SEC)

	await tween.finished
	number.queue_free()
