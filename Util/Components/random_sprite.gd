## Wrapper for Sprite2D to randomly choose from available sprites on creation
class_name RandomSprite2D
extends Sprite2D

@export var sprites: Array[Texture2D]


func _ready() -> void:
	# if sprite list is set, choose a sprite from it
	if not sprites.is_empty():
		region_enabled = false
		texture = sprites.pick_random()
	elif texture:
		# if texture is set, assume it's a single row of possible sprites.
		# enforce Region being enabled, and sprite frame w/h being set.
		assert(region_enabled and region_rect.size.x > 0 and region_rect.size.y > 0)
		var frames: int = floori(texture.get_width() / region_rect.size.x)
		var random_index: int = randi_range(0, frames - 1)
		region_rect.position.x = random_index * region_rect.size.x
	else:
		assert(false, "Must set either sprites or texture for RandomSprite2D initialization")
