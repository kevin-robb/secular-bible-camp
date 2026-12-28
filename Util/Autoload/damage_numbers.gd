extends Node
## Singleton to spawn visual damage number indicators on entities when they take damage.
## Called within the Health component shared by all damage-able entities.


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

	var settings: DevSettings = DevSettings.current
	var hspread: float = randfn(0.0, settings.damage_number_spread)
	var vjump: float = randfn(settings.damage_number_height, settings.damage_number_height_variation)
	var jump_time: float = settings.damage_number_jump_time
	var fall_time: float = settings.damage_number_fall_time

	var tween: Tween = get_tree().create_tween().set_parallel(true)
	tween.tween_property(number, "position:x", number.position.x - hspread, jump_time).set_ease(Tween.EASE_OUT)
	tween.tween_property(number, "position:y", number.position.y - vjump, jump_time).set_ease(Tween.EASE_OUT)
	tween.tween_property(number, "position:y", number.position.y - vjump + settings.damage_number_fall_distance, fall_time).set_ease(Tween.EASE_IN).set_delay(jump_time)
	tween.tween_property(number, "scale", Vector2.ZERO, jump_time).set_ease(Tween.EASE_IN).set_delay(fall_time)

	await tween.finished
	number.queue_free()
