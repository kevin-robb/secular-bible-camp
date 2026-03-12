class_name AoEStats extends Resource

## Whether this area of effect will hurt enemies
@export var hurt_enemies : bool = true
## Whether this area of effect will hurt the player
@export var hurt_player : bool = false

## Radius of circular area of effect, in px
@export_range(0.0, 30.0, 5.0) var area_radius : float = 25.0
## Damage dealt per tick
@export_range(0.0, 2.0, 0.1) var damage : float = 0.1
## Cooldown between applications, in seconds
@export_range(0.0, 2.0, 0.1) var cooldown_time : float = 1.0
## Knockback dealt to enemies hit by damage tick
@export_range(0.0, 20.0, 1.0) var knockback : float = 0.0
## Duration in seconds before area disperses
@export_range(0.0, 20.0, 1.0) var lifetime : float = 5.0

## Number of textures to add per instance of this class
@export_range(0, 20, 1) var num_random_textures_to_add : int = 10
## Area of effect will be randomly filled with these textures
@export var random_small_textures: Array[Texture2D]

func _ready() -> void:
	assert(random_small_textures and !random_small_textures.is_empty(), "Must set at least one texture")
