class_name EnemyStats
extends Resource

## [DEV] Internal name for this entity, used for spawning
@export var name: StringName
## [DEV] Internal ID for this entity, used for spawning
@export_range(0, 255, 1) var id: int

## Sprite sheet including animations, at minimum must have:
## idle,   walk_right,   death
## Optional animations:
## stunned  (only if stunnable)
## talking  (only if interactable)
## walk_left, walk_up, walk_down
## run_right, run_left, run_up, run_down
## idle_right, idle_left, idle_up, idle_down
@export var sprite_frames: SpriteFrames

## If set, the atlas used for Sprite Frames will be swapped to one of these chosen at random.
## Layout must exactly match original sprite sheet used to create SpriteFrames.
@export var atlas_texture_variants: Array[Texture2D]

## Pool of possible item drops on death
@export var death_loot_table : LootTable

@export_group("Basic Stats")
## Total health
@export_range(0.0, 100.0, 10.0, "or_greater") var max_health : float = 10.0
## Damage dealt on contact with the player
@export_range(0.0, 100.0, 1.0, "or_greater") var damage : float = 1.0
## Knockback dealt to the player on dealing contact damage
@export_range(0.0, 100.0, 10.0) var knockback : float = 10.0
## Chance to critical hit
@export_range(0.0, 1.0, 0.1, "or_less") var crit_chance : float = 0.1
## Multiplier applied to damage if it crits
@export_range(0.0, 10.0, 0.5) var crit_damage_mult : float = 2.0

@export_group("Behavior")
## Whether the enemy will hurt the player on contact
@export var do_contact_damage : bool = false
## Options for how the enemy will behave on seeing the player
enum PLAYER_RESPONSE {
	IGNORE,
	CHASE,  # may or may not be in a friendly way
	FLEE,  # TODO implement flee
}
## How the enemy will behave on seeing the player
@export var player_response: PLAYER_RESPONSE = PLAYER_RESPONSE.IGNORE
## If damaged by the player, enable do_contact_damage, become aggro, and chase the player
@export var aggro_on_hit : bool = false
## If set, damaging this enemy will trigger this aggro group
@export_enum("None", "Chickens", "Cows") var trigger_aggro_group: String = "None"
## If set, this enemy will aggro in response to a trigger in this group
@export_enum("None", "Chickens", "Cows") var respond_aggro_group: String = "None"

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
@export_range(0.0, 10.0, 0.5) var acceleration_time : float = 2.5
## Time in seconds to decelerate from a negative speed back to 0
@export_range(0.0, 10.0, 0.5) var knockback_recovery_time : float = 0.75
@export_range(0.0, 10.0, 0.5) var friction : float = 1.0
## On spawn, enemy will be assigned a random chase speed in range U(mean +- variation)
@export_range(0.0, 100.0, 5.0) var chase_speed_mean : float = 70.0
@export_range(0.0, 30.0, 1.0) var chase_speed_variation : float = 10.0
var chase_speed : float
## On spawn, enemy will be assigned a random wander speed in range U(mean +- variation)
@export_range(0.0, 100.0, 5.0) var wander_speed_mean : float = 5.0
@export_range(0.0, 30.0, 1.0) var wander_speed_variation : float = 3.0
@export_range(0.0, 10.0, 0.5) var min_wander_time : float = 2.5
@export_range(0.0, 20.0, 0.5) var max_wander_time : float = 10.0
var wander_speed : float

@export_group("Vision Ranges")
## Distance to see the player and enter chase/follow state
@export_range(0.0, 500.0, 25.0) var detection_radius : float = 100.0
## Distance to lose sight of player end exit chase/follow state.
## Should be greater than detection_radius for smooth behavior.
@export_range(0.0, 500.0, 25.0) var chase_radius : float = 200.0
## If friendly (not do_contact_damage, but want to CHASE), try to get this close to the player (instead of attacking)
@export_range(0.0, 100.0, 5.0) var follow_radius : float = 25.0
## Distance from aggressor to become aggro when group is attacked
@export_range(0.0, 500.0, 25.0) var aggro_radius : float = 350.0

@export_group("On-Hit Effects")
## Whether the enemy will be stunned on hit; otherwise will be knocked back but continue chasing
@export var stunnable : bool = true
## Seconds to remain stunned
@export_range(0.0, 10.0, 0.25) var stun_time : float = 1.0
## Curve that represents how much the unit should be affected by knockback when hit
@export var distance_curve : Curve
## Scale of distance curve, 1 in distance curve is equal to this many units
@export var distance_range : float = 50.0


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
	var unique_frames: SpriteFrames = sprite_frames.duplicate(true)
	sprite_frames = unique_frames
	# loop over all animation frames to swap the underlying atlas texture
	for anim_name: StringName in sprite_frames.get_animation_names():
		for i in sprite_frames.get_frame_count(anim_name):
			# duplicate texture to make this change unique to each instantiated scene
			var texture : AtlasTexture = sprite_frames.get_frame_texture(anim_name, i).duplicate(true)
			sprite_frames.set_frame(anim_name, i, texture)
			assert(texture.atlas.get_size() == p_texture.get_size())
			texture.atlas = p_texture
