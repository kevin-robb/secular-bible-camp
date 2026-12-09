class_name EntityStats
extends Resource
## Stats resource defining an entity (mobile creatures/enemies and static/interactive world objects).

## Categories for special behaviors (see hurtbox.gd)
enum CATEGORY { BREAKABLE, INDESTRUCTABLE, TREE, CHEST }

## Options for how the entity will behave on seeing the player
enum PLAYER_RESPONSE {
	IGNORE,
	CHASE, # may or may not be in a friendly way
	FLEE, # TODO implement flee
}

## Options for what happens when the player interacts with the entity
enum INTERACT_BEHAVIOR {
	NONE, # default, not interactible
	DROP_LOOT, # drop loot from interact_loot_table
	DROP_LOOT_AND_DISAPPEAR, # drop loot from interact_loot_table and then die
	TALK, # start talking, requires dialog LINES
	TRIGGER_LEVEL_TRANSITION,
	OPEN_CRAFTING_MENU,
}

## [DEV] Internal name for this entity, used for spawning
@export var name: StringName
## [DEV] Internal ID for this entity, used for spawning
## TODO make a global "registry" file where all IDs are set, and change this to just grab that value keyed on name.
## having the id set in each entity stats is not maintainable for adding new unique ids
@export_range(0, 255, 1) var id: int
## [DEV] Internal key phrase for logging with identifying information
var log_key: String = "[Unset Entity]"
## log_keys of entity types whose animations have already been validated (see setup()).
## Validating once per type keeps the dev console from filling up (and growing memory) with the same
## warning for every tree/rock in every generated world.
static var _validated_log_keys: Dictionary[String, bool] = { }
## Category for special hit/damage behaviors
@export var category: CATEGORY = CATEGORY.BREAKABLE

@export_group("Visuals")
## Sprite sheet including animations, at minimum must have:
## idle (fine if only one frame)
## Optional animations:
## death (if breakable or disappears on interact)
## interact, interact_done (if interactible)
## stunned (only if stunnable)
## talking (only if interactible with TALK)
## walk_right (if can_move), walk_left, walk_up, walk_down
## run_right, run_left, run_up, run_down
## idle_right, idle_left, idle_up, idle_down
@export var sprite_frames: SpriteFrames
## Position offset of the AnimatedSprite2D to achieve the desired "center/origin" position;
## origin should be in lower middle of the entity
@export var sprite_frames_position: Vector2 = Vector2.ZERO
## If set, the atlas used for Sprite Frames will be swapped to one of these chosen at random.
## Layout must exactly match original sprite sheet used to create SpriteFrames.
@export var atlas_texture_variants: Array[Texture2D]
## Whether to randomly flip the sprite horizontally when spawned (only for stationary entities)
@export var flip_sprite_randomly: bool = false
## Whether to randomly choose one static frame in the idle animation
## (instead of actually playing it as an animation).
## This is an easy way to give a random set of sprites for the same entity.
@export var pick_random_static_idle_frame: bool = false
## If death animation needs an offset to align with the other anims, specify this
@export var death_anim_offset: Vector2i = Vector2i.ZERO
## z-layer of the entity. treated as relative, defaults to 2, so they will appear in front
## or behind the player based on vertical position offset. The background is layer -2, so
## to make an entity behind everything except the bg, use -1.
@export var z_index: int = 2

@export_group("World Placement & Collision")
## Area of this entity, in "tiles" used by world generation script.
@export_range(1, 5, 1, "or_greater") var height_in_tiles: int = 1
@export_range(1, 5, 1, "or_greater") var width_in_tiles: int = 1
var size_in_tiles: Vector2i:
	get:
		return Vector2i(width_in_tiles, height_in_tiles)
## Whether the entity has floor physics collision
@export var has_collision: bool = true
## Whether the entity blocks the player from moving through it (adds layer 8 / Walls)
@export var blocks_player: bool = false
## Physics collision area (should be only the "floor area" to allow walking behind it)
@export var floor_collision_area: Shape2D
## Position offset of the floor_collision_area to achieve the desired "center/origin" position;
## origin should be in lower middle of the entity
@export var floor_collision_area_position: Vector2 = Vector2.ZERO

@export_group("Health & Combat")
## Whether the entity can be broken/damaged by player's attacks
@export var breakable: bool = true
## If breakable, the collision area for the entity's hitbox
@export var hitbox_area: Shape2D
@export var hitbox_area_position: Vector2 = Vector2.ZERO
## Total health (if breakable)
@export_range(0.0, 100.0, 1.0, "or_greater") var max_health: float = 10.0
## Optional key for sound to play when hurt (see SoundManager.db)
@export var hurt_sound_key: String = ""
## Pool of possible item drops on death
@export var death_loot_table: LootTable
## Whether the entity will hurt the player on contact
@export var do_contact_damage: bool = false
## If do_contact_damage (or can aggro), the player will receive damage when entering this hurtbox area
@export var hurtbox_area: Shape2D
@export var hurtbox_area_position: Vector2 = Vector2.ZERO
## Damage dealt on contact with the player
@export_range(0.0, 100.0, 1.0, "or_greater") var damage: float = 1.0
## Knockback dealt to the player on dealing contact damage
@export_range(0.0, 100.0, 10.0) var knockback: float = 10.0
## Chance to critical hit
@export_range(0.0, 1.0, 0.1, "or_less") var crit_chance: float = 0.0
## Multiplier applied to damage if it crits
@export_range(0.0, 10.0, 0.5) var crit_damage_mult: float = 2.0

@export_group("Behavior")
## Whether this entity moves and uses AI movement states (wander, chase, stun)
@export var can_move: bool = false
## How the entity will behave on seeing the player (only applies when can_move is true)
@export var player_response: PLAYER_RESPONSE = PLAYER_RESPONSE.IGNORE
## If damaged by the player, enable do_contact_damage, become aggro, and chase the player
@export var aggro_on_hit: bool = false
## If set, damaging this entity will trigger this aggro group
@export_enum("None", "Chickens", "Cows") var trigger_aggro_group: String = "None"
## If set, this entity will aggro in response to a trigger in this group
@export_enum("None", "Chickens", "Cows") var respond_aggro_group: String = "None"

@export_group("Interactivity")
## Whether the entity can be interacted with by the player
@export var interactible: bool = false
## What happens when interacted with
@export var interact_behavior: INTERACT_BEHAVIOR = INTERACT_BEHAVIOR.NONE
## The area in which the player must be to get the interaction prompt
@export var interaction_area: Shape2D
@export var interaction_area_position: Vector2 = Vector2.ZERO
## (optional) Interaction prompt override
@export var interact_text: String
## For TRIGGER_LEVEL_TRANSITION: level to take the player to (a scene in res://Levels/, which is only
## loaded when the player goes there). Leave empty to regenerate the current world instead.
@export_file("*.tscn") var transition_target_level: String
## Loot to drop when interacted with
@export var interact_loot_table: LootTable
## Dialog lines when interacted with (for TALK behavior)
@export var LINES: Array[String] = [
	"Hello, I am an entity",
	"Well,... see ya",
]

@export_group("Movement")
## Time in seconds to accelerate to full speed from 0
@export_range(0.0, 10.0, 0.5) var acceleration_time: float = 2.5
## Time in seconds to decelerate from a negative speed back to 0
@export_range(0.0, 10.0, 0.5) var knockback_recovery_time: float = 0.75
@export_range(0.0, 10.0, 0.5) var friction: float = 1.0
## On spawn, entity will be assigned a random chase speed in range U(mean +- variation)
@export_range(0.0, 100.0, 5.0) var chase_speed_mean: float = 70.0
@export_range(0.0, 30.0, 1.0) var chase_speed_variation: float = 10.0
var chase_speed: float
## On spawn, entity will be assigned a random wander speed in range U(mean +- variation)
@export_range(0.0, 100.0, 5.0) var wander_speed_mean: float = 5.0
@export_range(0.0, 30.0, 1.0) var wander_speed_variation: float = 3.0
@export_range(0.0, 10.0, 0.5) var min_wander_time: float = 2.5
@export_range(0.0, 20.0, 0.5) var max_wander_time: float = 10.0
var wander_speed: float

@export_group("Vision Ranges")
## Distance to see the player and enter chase/follow state
@export_range(0.0, 500.0, 25.0) var detection_radius: float = 100.0
## Distance to lose sight of player and exit chase/follow state.
## Should be greater than detection_radius for smooth behavior.
@export_range(0.0, 500.0, 25.0) var chase_radius: float = 200.0
## If friendly (not do_contact_damage, but want to CHASE), try to get this close to the player (instead of attacking)
@export_range(0.0, 100.0, 5.0) var follow_radius: float = 25.0
## Distance from aggressor to become aggro when group is attacked
@export_range(0.0, 500.0, 25.0) var aggro_radius: float = 350.0

@export_group("On-Hit Effects")
## Whether the entity will be stunned on hit; otherwise will be knocked back but continue chasing
@export var stunnable: bool = true
## Seconds to remain stunned
@export_range(0.0, 10.0, 0.25) var stun_time: float = 1.0
## Curve that represents how much the unit should be affected by knockback when hit
@export var distance_curve: Curve
## Scale of distance curve, 1 in distance curve is equal to this many units
@export var distance_range: float = 50.0


## Check if an animation is present in this entity's sprite_frames
## AND has a specific loop mode
func _require_anim(anim: String, loop_mode: bool) -> void:
	if not sprite_frames.has_animation(anim):
		Console.print_warning("%s missing required animation '%s'" % [log_key, anim])
		return
	var actual_lm: bool = sprite_frames.get_animation_loop(anim)
	if actual_lm != loop_mode:
		Console.print_error("%s animation '%s' has incorrect loop mode %s" % [log_key, anim, str(actual_lm)])
		# assert(false, "%s animation '%s' has incorrect loop mode %s" % [log_key, anim, str(actual_lm)])


## Validate that this entity has animations provided for any required behaviors
func _validate_animations() -> void:
	_require_anim("idle", true)
	if interactible:
		_require_anim("interact", false)
		_require_anim("interact_done", true)
	if breakable:
		_require_anim("death", false)
	if stunnable:
		_require_anim("stun", true)
	if can_move:
		_require_anim("walk_right", true)


## Initialize randomized per-instance values and texture variants.
func setup() -> void:
	log_key = "[" + str(id) + ":" + name + "]" # TODO add per-spawned-entity id too (like a local ID) to this too
	chase_speed = chase_speed_mean + randf_range(-chase_speed_variation, chase_speed_variation)
	wander_speed = wander_speed_mean + randf_range(-wander_speed_variation, wander_speed_variation)
	if atlas_texture_variants and not atlas_texture_variants.is_empty():
		swap_textures(atlas_texture_variants.pick_random())
	if not _validated_log_keys.has(log_key):
		_validated_log_keys[log_key] = true
		_validate_animations()


## Reuse single sprite frames with different main atlas textures.
## Textures are expected to be identical sprite sheet layouts.
func swap_textures(p_texture: Texture2D) -> void:
	# duplicate frames to make this change unique to each instantiated scene
	var unique_frames: SpriteFrames = sprite_frames.duplicate(true)
	sprite_frames = unique_frames
	# loop over all animation frames to swap the underlying atlas texture
	for anim_name: StringName in sprite_frames.get_animation_names():
		for i in sprite_frames.get_frame_count(anim_name):
			# duplicate texture to make this change unique to each instantiated scene
			var texture: AtlasTexture = sprite_frames.get_frame_texture(anim_name, i).duplicate(true)
			sprite_frames.set_frame(anim_name, i, texture)
			assert(texture.atlas.get_size() == p_texture.get_size())
			texture.atlas = p_texture
