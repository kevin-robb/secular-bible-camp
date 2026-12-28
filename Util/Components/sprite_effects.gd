class_name SpriteEffects
extends Object
## Effects drawn with the "flash_effect" shader. Sprites only have its material while an effect is active, so all others
## can be drawn together, which is faster.

const MATERIAL: ShaderMaterial = preload("res://Objects/Shaders/flash_effect_shader_material.tres")
## How white the sprite is, from 0 to 1 (e.g. when hurt)
const FLASH: StringName = &"flashState"
## How much of the lights reaching the sprite it shows, from 0 to 1
const EXPOSURE: StringName = &"exposure"
const DEFAULTS: Dictionary[StringName, float] = { FLASH: 0.0, EXPOSURE: 1.0 }


static func set_parameter(sprite: CanvasItem, parameter: StringName, value: float) -> void:
	var material := sprite.material as ShaderMaterial
	if not material:
		if is_equal_approx(value, DEFAULTS[parameter]):
			return
		material = MATERIAL.duplicate()
		sprite.material = material
	material.set_shader_parameter(parameter, value)
	for other in DEFAULTS:
		if not is_equal_approx(material.get_shader_parameter(other), DEFAULTS[other]):
			return
	sprite.material = null


## Flash white and back
static func flash(sprite: CanvasItem) -> void:
	var tween: Tween = sprite.create_tween()
	var set_flash: Callable = func(value: float) -> void: set_parameter(sprite, FLASH, value)
	tween.tween_method(set_flash, 0.0, 1.0, 0.2).set_trans(Tween.TRANS_BACK)
	tween.tween_method(set_flash, 1.0, 0.0, 0.2).set_trans(Tween.TRANS_BACK)
