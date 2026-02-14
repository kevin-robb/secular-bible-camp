class_name AoEStats extends Resource

## Whether this area of effect will hurt enemies
@export var hurt_enemies := true
## Whether this area of effect will hurt the player
@export var hurt_player := false

## Radius of circular area of effect, in px
@export_range(0.0, 30.0, 5.0) var area_radius := 25.0
## Damage dealt per tick
@export_range(0.0, 2.0, 0.1) var damage := 0.1
## Cooldown between applications, in seconds
@export_range(0.0, 2.0, 0.1) var cooldown_time := 1.0
## Knockback dealt to enemies hit by damage tick
@export_range(0.0, 20.0, 1.0) var knockback := 0.0
## Duration in seconds before area disperses
@export_range(0.0, 20.0, 1.0) var lifetime := 5.0

## Number of textures to add per instance of this class
@export_range(0, 20, 1) var num_random_textures_to_add := 10
## Area of effect will be randomly filled with these textures
@export var random_small_textures: Array[Texture2D]

func _ready() -> void:
	assert(random_small_textures and !random_small_textures.is_empty(), "Must set at least one texture")
