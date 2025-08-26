class_name EnemyStats
extends Resource

## Sprite sheet including animations, at minimum must have:
## idle,   stunned,   death,
## walk    OR walk_left AND/OR walk_right
## run     OR run_left  AND/OR run_right
## Optional animations:
## talking  (only if interactable)
@export var sprite_frames: SpriteFrames
## If set, the atlas used for Sprite Frames will be swapped to one of these chosen at random.
## Layout must exactly match original sprite sheet used to create SpriteFrames.
@export var atlas_texture_variants: Array[Texture2D]

@export var loot_table : LootTable
@export var max_health := 10.0
## Damage dealt on contact with the player
@export var damage := 1.0
## Knockback dealt to the player on dealing contact damage
@export var knockback := 10.0
## Chance to critical hit
@export_range(0.0, 1.0, 0.1) var crit_chance := 0.1
## Multiplier applied to damage if it crits
@export var crit_damage_mult := 2.0

@export_group("Behavior")
## Whether the enemy will hurt the player
@export var friendly := false
## Whether the enemy will ignore the player, or chase/follow
@export var ignore_player := false
## If damaged by the player, disable friendly/ignore_player and become aggro
@export var can_aggro := false
## If can_aggro, and a group is set, ALL enemies with this group will aggro!
@export var aggro_group: String

@export_group("Interactivity")
## Whether the enemy can be interacted with by the player
@export var interactible: bool = false
## Dialog lines when interacted with
@export var LINES: Array[String] = [
	"Mooooo",
	"Wait...",
	"Hey, knock it off!",
	"Well, see you later"
]

@export_group("Movement")
## Time in seconds to accelerate to full speed from 0
@export var acceleration_time := 2.5
## Time in seconds to decelerate from a negative speed back to 0
@export var knockback_recovery_time := 0.75
@export var friction := 1.0
## On spawn, enemy will be assigned a random chase speed in range U(mean += variation)
@export var chase_speed_mean := 70.0
@export var chase_speed_variation := 10.0
var chase_speed : float
## On spawn, enemy will be assigned a random wander speed in range U(mean += variation)
@export var wander_speed_mean := 5.0
@export var wander_speed_variation := 3.0
@export var min_wander_time := 2.5
@export var max_wander_time := 10.0
var wander_speed : float

@export_group("Vision Ranges")
## Distance to see the player and enter chase/follow state
@export var detection_radius := 100.0
## Distance to lose sight of player end exit chase/follow state.
## Should be greater than detection_radius for smooth behavior.
@export var chase_radius := 200.0
## If friendly, try to get this close to the player (instead of attacking)
@export var follow_radius := 25.0
## Distance from aggressor to become aggro when group is attacked
@export var aggro_radius := 350.0

@export_group("On-Hit Effects")
## Whether the enemy will be stunned on hit; otherwise will be knocked back but continue chasing
@export var stunnable := true
## Seconds to remain stunned
@export var stun_time := 1.0
## Curve that represents how much the unit should be affected by knockback when hit
@export var distance_curve : Curve
## Scale of distance curve, 1 in distance curve is equal to this many units
@export var distance_range := 50.0


func setup() -> void:
	# Compute randomized stats for this entity
	chase_speed = chase_speed_mean + randf_range(-chase_speed_variation, chase_speed_variation)
	wander_speed = wander_speed_mean + randf_range(-wander_speed_variation, wander_speed_variation)
	# Set alternate texture
	if atlas_texture_variants and not atlas_texture_variants.is_empty():
		swap_textures(atlas_texture_variants.pick_random())


## Reuse single sprite frames with different main atlas textures.
## Textures are expected to be identical sprite sheet layouts.
func swap_textures(p_texture : Texture2D) -> void:
	# duplicate frames to make this change unique to each instantiated scene
	var unique_frames = sprite_frames.duplicate(true)
	sprite_frames = unique_frames
	# loop over all animation frames to swap the underlying atlas texture
	for anim_name in sprite_frames.get_animation_names():
		for i in sprite_frames.get_frame_count(anim_name):
			# duplicate texture to make this change unique to each instantiated scene
			var texture : AtlasTexture = sprite_frames.get_frame_texture(anim_name, i).duplicate(true)
			sprite_frames.set_frame(anim_name, i, texture)
			assert(texture.atlas.get_size() == p_texture.get_size())
			texture.atlas = p_texture
