class_name AoEStats extends Resource

@export var area_radius := 25.0
@export var attack_damage := 0.1
@export var cooldown_time := 0.1
@export var knockback_value := 0.0
@export var lifetime := 5.0

## Area of effect will be randomly filled with these textures
@export var random_small_textures: Array[Texture2D]
@export var num_random_textures_to_add := 10
