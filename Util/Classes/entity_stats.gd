@tool
class_name EntityStats
extends Resource
## Stats resource defining an entity (mobile creatures/enemies and static/interactive world objects).

## Categories for special behaviors (see hurtbox.gd)
enum CATEGORY { BREAKABLE, INDESTRUCTABLE, TREE, CHEST }

## Options for how the entity will behave on seeing the player
enum PLAYER_RESPONSE {
	IGNORE, ## no reaction
	CHASE, ## follow around the player (may or may not be in a friendly way)
	FLEE, ## TODO implement flee
}

## How a melee entity decides it's in position to attack (see melee_attack_targeting)
enum MELEE_TARGETING {
	## Chase to a spot beside the player where melee_attack_area would cover the player's
	## hitbox, and attack once it does (for attacks that only reach one way, e.g. a side swing).
	OVERLAP,
	## Attack as soon as the player is within melee_attack_range, from any direction
	## (for attacks that reach all around the entity).
	DISTANCE,
}

## Options for what happens when the player interacts with the entity
enum INTERACT_BEHAVIOR {
	NONE, ## default, not interactible
	DROP_LOOT, ## drop loot from interact_loot_table
	DROP_LOOT_AND_DISAPPEAR, ## drop loot from interact_loot_table and then die
	TALK, ## start talking, requires dialog LINES
	TRIGGER_LEVEL_TRANSITION, ## [internal use] set per level by LevelStats.transitions (not interactible without one)
	OPEN_CRAFTING_MENU, ## open the crafting menu, disable attacking
}

## [DEV] Global ID of this entity: its Registry.EntityID (-1 if not registered). Set automatically
## (copied over when an Entity makes its own copy of the stats).
var id: int = -1:
	get:
		if id < 0 and not resource_path.is_empty():
			id = Registry.get_entity_id(self)
		return id
## [DEV] Internal name of this entity, e.g. "chicken_baby" (from Registry.EntityID), used for logging and spawning
var name: StringName:
	get:
		return Registry.get_entity_name(id)
## [DEV] Internal key phrase for logging with identifying information
var log_key: String = "[Unset Entity]"
## log_keys of entity types whose animations have already been validated (see setup()).
## Validating once per type keeps the dev console from filling up (and growing memory) with the same
## warning for every tree/rock in every generated world.
static var _validated_log_keys: Dictionary[String, bool] = { }
## See get_shared_runtime_stats()
var _shared: WeakRef
## Results of _get_runtime_frames() that are in use
static var _runtime_frames: Dictionary[String, WeakRef] = { }
## Category for special hit/damage behaviors
@export var category: CATEGORY = CATEGORY.BREAKABLE

@export_group("Visuals")
## Sprite sheet with this entity's animations. Required ones depend on the settings below
## (see get_required_animations()):
## idle (always; fine if only one frame)
## death (if breakable or can_move)
## walk_right, stunned (if can_move; stunned only if stunnable)
## interact, interact_done (if interactible with DROP_LOOT; only interact for DROP_LOOT_AND_DISAPPEAR)
## talking (if interactible with TALK)
## attack (if can_move and has_melee_attack)
## Optional animations (used if present; any left with no frames are removed at load):
## walk_left, walk_up, walk_down, run_right, run_left, run_up, run_down,
## idle_right, idle_left, idle_up, idle_down,
## start_preparing_attack, preparing_attack (melee; see the Melee Attack group)
## [b]Editor:[/b] creating a New SpriteFrames here fills it with empty required animations (with the
## correct loop modes), so you only need to add the frames. If you change the settings later, press
## "Add Missing Animations" to add any that became required.
@export var sprite_frames: SpriteFrames:
	set(value):
		sprite_frames = value
		if Engine.is_editor_hint() and value and _is_blank(value):
			# deferred so the other settings are already loaded/applied when this runs
			_autofill_blank_sprite_frames.call_deferred()
## [Editor] Add empty animations for any required ones missing from sprite_frames (creating it if
## unset) and fix their loop modes. Existing animations and frames are never removed.
@warning_ignore("unused_private_class_variable")
@export_tool_button("Add Missing Animations", "SpriteFrames") var _add_missing_animations_button: Callable = add_missing_animations
## Position offset of the AnimatedSprite2D to achieve the desired "center/origin" position;
## origin should be in lower middle of the entity
@export var sprite_frames_position: Vector2 = Vector2.ZERO
## Height, relative to the origin, at which it touches the ground (its feet). Decides what's drawn in front:
## whichever touches the ground lower on the screen. 0 is right if the origin is in the lower middle of the entity.
@export var ground_y: float = 0.0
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
## Whether it casts a shadow in the player's light, if DevSettings.light_blocked_by_objects is on.
## Only applies to things that block the player and can't move.
@export var blocks_light: bool = true
## Physics collision area (should be only the "floor area" to allow walking behind it)
@export var floor_collision_area: Shape2D
## Position offset of the floor_collision_area to achieve the desired "center/origin" position;
## origin should be in lower middle of the entity
@export var floor_collision_area_position: Vector2 = Vector2.ZERO

@export_group("Health & Combat")
## Whether the entity can be broken/damaged by player's attacks
@export var breakable: bool = true
## If breakable, the collision area for the entity's hitbox
## (enemy takes damage when player attack hurtbox enters this)
@export var hitbox_area: Shape2D
@export var hitbox_area_position: Vector2 = Vector2.ZERO
## Total health (if breakable)
@export_range(0.0, 100.0, 1.0, "or_greater") var max_health: float = 10.0
## Pool of possible item drops on death
@export var death_loot_table: LootTable
## Whether the entity will hurt the player on contact
@export var do_contact_damage: bool = false
## If do_contact_damage (or can aggro), the collision area for the entity's hurtbox
## (player takes damage when player hitbox enters this)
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

@export_group("Melee Attack")
## Whether this entity attacks with a melee weapon. If set (and the entity can_move, chases the player,
## and is hostile), Chase switches to the Attacking state once it's in position (see
## melee_attack_targeting). A melee entity with player_response CHASE is always hostile, even
## without do_contact_damage.
## Animations: "attack" (required, oneshot), "preparing_attack" (loops during wind-up and cooldown;
## removed at load if left empty, and "idle" is used instead), and the optional "start_preparing_attack"
## (oneshot, played on entering the Attacking state).
@export var has_melee_attack: bool = false
## How the entity decides it's in position to attack
@export var melee_attack_targeting: MELEE_TARGETING = MELEE_TARGETING.OVERLAP
## DISTANCE targeting: distance to the player at which the entity stops chasing and starts attacking.
## The player counts as having left once farther than this * DevSettings.melee_leave_range_mult.
@export_range(0.0, 100.0, 1.0, "or_greater") var melee_attack_range: float = 20.0
## OVERLAP targeting: once attacking, how far (px) the player can move from where they'd be hit before
## the entity stops attacking (after finishing a swing) and repositions. Smaller = more accurate,
## but more time spent repositioning instead of swinging.
@export_range(0.0, 50.0, 1.0, "or_greater") var melee_reposition_distance: float = 6.0
## Seconds spent in "preparing_attack" before the first attack (after "start_preparing_attack")
@export_range(0.0, 5.0, 0.05, "or_greater") var melee_attack_windup_time: float = 0.3
## Seconds spent in "preparing_attack" between attacks while the player stays in range
@export_range(0.0, 10.0, 0.05, "or_greater") var melee_attack_cooldown: float = 1.0
## Damage dealt to the player by each melee hit (crit_chance / crit_damage_mult also apply)
@export_range(0.0, 100.0, 1.0, "or_greater") var melee_attack_damage: float = 2.0
## Knockback dealt to the player by each melee hit
@export_range(0.0, 200.0, 10.0, "or_greater") var melee_attack_knockback: float = 30.0
## Area that hurts the player while the attack is active, drawn for the entity facing the way its
## sprite sheet faces (it's mirrored automatically when the entity turns around)
@export var melee_attack_area: Shape2D
@export var melee_attack_area_position: Vector2 = Vector2.ZERO
## Hit windows of the "attack" animation: each is (first frame, last frame), 0-based, during which
## melee_attack_area is active and can hit the player once. A last frame of -1 means the end of the
## animation. E.g. a double hit on frames 0 and 4: [(0, 0), (4, 4)]; two hits lasting 2 frames each:
## [(0, 1), (4, 5)]. Later hits in the same swing ignore the player's invincibility from earlier ones.
@export var melee_attack_active_frames: Array[Vector2i] = [Vector2i(0, -1)]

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
## Loot to drop when interacted with
@export var interact_loot_table: LootTable
## Dialog lines when interacted with (for TALK behavior)
@export var LINES: Array[String] = [
	"Hello, I am an entity",
	"Well,... see ya",
]

## All of these are optional. Drop audio files onto them, or choose a sound from res://Resources/Audio/Sounds/.
## If a sound has several files, a random one is picked each time.
@export_group("Sounds")
## Plays occasionally while wandering or standing around, but not when chasing, attacking, or talking
@export var idle_sound: SoundEffect
## Shortest and longest time between idle sounds [s]
@export var idle_sound_interval: Vector2 = Vector2(10.0, 30.0)
## Plays when it turns on the player: on becoming aggro, or on noticing the player if it's always hostile
@export var aggro_sound: SoundEffect
@export var hurt_sound: SoundEffect
@export var death_sound: SoundEffect
## Plays when interacted with (e.g. opening a chest)
@export var interact_sound: SoundEffect
## Sounds for specific frames of its animations, e.g. for each swing in "attack". Drop audio files onto this to
## add one, then set its animation and frame.
@export var animation_sounds: Array[AnimationSound] = []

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


## Speed (FPS) given to animations created by add_missing_animations()
const TEMPLATE_ANIM_FPS: float = 5.0
## Animations whose loop mode can be either (validation and add_missing_animations() leave it alone)
const LOOP_MODE_FLEXIBLE: Array[String] = ["interact_done"]
## Optional animations: loop mode they must have if present. Ones that are left with no frames are
## removed at load (see setup()), so the game falls back to its default (e.g. "idle").
const OPTIONAL_ANIMATIONS: Dictionary[String, bool] = {
	"start_preparing_attack": false,
	"preparing_attack": true,
}


## Animations this entity's settings require, mapped to their loop mode
## (single source for validation and the editor template).
func get_required_animations() -> Dictionary[String, bool]:
	var anims: Dictionary[String, bool] = { "idle": true }
	if breakable or can_move:
		anims["death"] = false # played once before the entity fades out
	if can_move:
		anims["walk_right"] = true # mirrored for left unless walk_left exists
		if stunnable:
			anims["stunned"] = true
	if can_move and has_melee_attack:
		anims["attack"] = false # must finish to end the attack
	if interactible:
		match interact_behavior:
			INTERACT_BEHAVIOR.DROP_LOOT:
				anims["interact"] = false # must finish so interact_done can play
				anims["interact_done"] = true
			INTERACT_BEHAVIOR.DROP_LOOT_AND_DISAPPEAR:
				anims["interact"] = false
			INTERACT_BEHAVIOR.TALK:
				anims["talking"] = true
	return anims


## Animations "Add Missing Animations" adds: the required ones, plus optional ones that are useful to
## have a slot for (they're removed at load if left empty). Maps name to loop mode.
func get_template_animations() -> Dictionary[String, bool]:
	var anims: Dictionary[String, bool] = get_required_animations()
	if can_move and has_melee_attack:
		anims["preparing_attack"] = OPTIONAL_ANIMATIONS["preparing_attack"]
	return anims


## Check if an animation is present in this entity's sprite_frames
## AND has a specific loop mode
func _require_anim(anim: String, loop_mode: bool) -> void:
	if not sprite_frames.has_animation(anim):
		Console.print_warning("%s missing required animation '%s'" % [log_key, anim])
		return
	if anim in LOOP_MODE_FLEXIBLE:
		return
	var actual_lm: bool = sprite_frames.get_animation_loop(anim)
	if actual_lm != loop_mode:
		Console.print_error("%s animation '%s' has incorrect loop mode %s" % [log_key, anim, str(actual_lm)])
		# assert(false, "%s animation '%s' has incorrect loop mode %s" % [log_key, anim, str(actual_lm)])


## Validate that this entity has animations provided for any required behaviors
func _validate_animations() -> void:
	if not sprite_frames:
		Console.print_warning("%s has no sprite_frames" % log_key)
		return
	var required: Dictionary[String, bool] = get_required_animations()
	for anim: String in required:
		_require_anim(anim, required[anim])
	for anim: String in OPTIONAL_ANIMATIONS:
		if sprite_frames.has_animation(anim) and sprite_frames.get_animation_loop(anim) != OPTIONAL_ANIMATIONS[anim]:
			Console.print_error("%s animation '%s' has incorrect loop mode %s" % [log_key, anim, str(not OPTIONAL_ANIMATIONS[anim])])


## sprite_frames as used in the game: with the given atlas texture (if any), and without optional animations that
## were left with no frames, so the game falls back to its default for them. The saved resource isn't changed.
## Entities that look the same share the result; it's freed along with the last of them.
func _get_runtime_frames(atlas: Texture2D) -> SpriteFrames:
	var key: String = "%d:%d" % [sprite_frames.get_instance_id(), atlas.get_instance_id() if atlas else 0]
	var cached: WeakRef = _runtime_frames.get(key)
	var frames: SpriteFrames = cached.get_ref() if cached else null
	if frames:
		return frames
	var required: Dictionary[String, bool] = get_required_animations()
	var empty: Array[StringName] = []
	for anim: StringName in sprite_frames.get_animation_names():
		if not required.has(anim) and sprite_frames.get_frame_count(anim) == 0:
			empty.append(anim)
	if not atlas and empty.is_empty():
		return sprite_frames
	frames = sprite_frames.duplicate()
	for anim in empty:
		frames.remove_animation(anim)
	if atlas:
		_swap_textures(frames, atlas)
	_runtime_frames[key] = weakref(frames)
	return frames


## Whether a SpriteFrames is fresh/empty (no animations, or only Godot's empty "default")
static func _is_blank(frames: SpriteFrames) -> bool:
	var names: PackedStringArray = frames.get_animation_names()
	return names.is_empty() or (names.size() == 1 and names[0] == "default" and frames.get_frame_count("default") == 0)


func _autofill_blank_sprite_frames() -> void:
	if sprite_frames and _is_blank(sprite_frames):
		add_missing_animations()


## [Editor] Add empty animations for any required ones that are missing (creating sprite_frames if
## unset) and correct the loop mode of existing required ones. Never removes animations or frames.
func add_missing_animations() -> void:
	if not sprite_frames:
		sprite_frames = SpriteFrames.new()
	var frames: SpriteFrames = sprite_frames
	var required: Dictionary[String, bool] = get_template_animations()
	# a new SpriteFrames starts with an empty "default" animation; reuse it as "idle"
	if not frames.has_animation("idle") and frames.has_animation("default") and frames.get_frame_count("default") == 0:
		frames.rename_animation("default", "idle")
	var added: PackedStringArray = []
	var fixed: PackedStringArray = []
	for anim: String in required:
		if not frames.has_animation(anim):
			frames.add_animation(anim)
			frames.set_animation_speed(anim, TEMPLATE_ANIM_FPS)
			frames.set_animation_loop(anim, required[anim])
			added.append(anim)
		elif anim not in LOOP_MODE_FLEXIBLE and frames.get_animation_loop(anim) != required[anim]:
			frames.set_animation_loop(anim, required[anim])
			fixed.append(anim)
	frames.emit_changed()
	emit_changed()
	var who: String = resource_path.get_file() if not resource_path.is_empty() else "EntityStats"
	if added.is_empty() and fixed.is_empty():
		print("%s: sprite_frames already has all required animations %s" % [who, str(required.keys())])
	else:
		print("%s: added animations %s, fixed loop mode of %s (fill in the frames in the SpriteFrames panel)" % [who, str(added), str(fixed)])


## A copy of these stats that has been setup(), shared by all entities that never change it.
## It's freed along with the last of them.
func get_shared_runtime_stats() -> EntityStats:
	var shared: EntityStats = _shared.get_ref() if _shared else null
	if not shared:
		shared = duplicate()
		shared.id = id # the copy has no resource_path to look it up from
		shared.setup()
		_shared = weakref(shared)
	return shared


## Initialize randomized per-instance values and texture variants.
func setup() -> void:
	log_key = "[" + str(id) + ":" + name + "]" # TODO add per-spawned-entity id too (like a local ID) to this too
	chase_speed = chase_speed_mean + randf_range(-chase_speed_variation, chase_speed_variation)
	wander_speed = wander_speed_mean + randf_range(-wander_speed_variation, wander_speed_variation)
	if sprite_frames:
		sprite_frames = _get_runtime_frames(atlas_texture_variants.pick_random() if atlas_texture_variants else null)
	if not _validated_log_keys.has(log_key):
		_validated_log_keys[log_key] = true
		_validate_animations()


## Reuse single sprite frames with different main atlas textures.
## Textures are expected to be identical sprite sheet layouts.
static func _swap_textures(frames: SpriteFrames, atlas: Texture2D) -> void:
	var swapped: Dictionary[Texture2D, AtlasTexture] = { } # the same region is often in several frames
	for anim_name: StringName in frames.get_animation_names():
		for i in frames.get_frame_count(anim_name):
			var original := frames.get_frame_texture(anim_name, i) as AtlasTexture
			if not original:
				continue
			if not swapped.has(original):
				assert(original.atlas.get_size() == atlas.get_size())
				swapped[original] = original.duplicate()
				swapped[original].atlas = atlas
			frames.set_frame(anim_name, i, swapped[original], frames.get_frame_duration(anim_name, i))
