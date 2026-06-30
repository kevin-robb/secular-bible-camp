class_name ObjectStats
extends Resource

## Categories for special behaviors (see hurtbox.gd)
enum OBJECT_CATEGORY { BREAKABLE, INDESTRUCTABLE, TREE, CHEST }
@export var category: OBJECT_CATEGORY = OBJECT_CATEGORY.BREAKABLE

## Example multi-element checkboxes that are stored as powers of 2 in bits of the integer
#@export_flags("Earth", "Wind", "Fire", "Water") var elements = 0

## Sprite sheet including animations, at minimum must have:
## idle  (fine if only one frame)
## death (if destructable)
## interact (if interactable)
## interact_done [optional] (if interactable, this becomes new idle after interacted with)
@export var sprite_frames: SpriteFrames
## Position offset of the AnimatedSprite2D to achieve the desired "center/origin" position;
## origin should be in lower middle of the object
@export var sprite_frames_position: Vector2 = Vector2.ZERO
## Whether to randomly flip the sprite horizontally when spawned
@export var flip_sprite_randomly: bool = true
## Whether to randomly choose one static frame in this idle animation
## (instead of actually playing it as an animation).
## This is an easy way to give a random set of sprites for the same object.
@export var pick_random_static_idle_frame: bool = false
## Area of this object, in "tiles" used by world generation script.
@export_range(1, 5, 1, "or_greater") var height_in_tiles: int = 1
@export_range(1, 5, 1, "or_greater") var width_in_tiles: int = 1
var size_in_tiles: Vector2i

## If death animation needs an offset to align with the other anims, specify this
@export var death_anim_offset: Vector2i = Vector2i.ZERO

## Whether the object will block the player from moving through it
@export var has_collision: bool = true
## Physics collision area (should be only the "floor area" to allow walking behind it)
@export var floor_collision_area: Shape2D
## Position offset of the floor_collision_area to achieve the desired "center/origin" position;
## origin should be in lower middle of the object
@export var floor_collision_area_position: Vector2 = Vector2.ZERO

## Whether the object can be broken by player's attacks
@export var breakable: bool = true
## If breakable, the collision area for the object's hitbox
@export var hitbox_area: Shape2D
@export var hitbox_area_position: Vector2 = Vector2.ZERO

## Health of object (if breakable)
@export_range(0.0, 100.0, 10.0, "or_greater") var max_health: float = 10.0

## Options for how the enemy will behave on seeing the player
enum INTERACT_BEHAVIOR {
	NONE, # default, not interactible
	DROP_LOOT, # drop loot from interact_loot_table
	DROP_LOOT_AND_DISAPPEAR, # drop loot from interact_loot_table and then die
	TALK, # start talking, requires dialog
	TRIGGER_LEVEL_TRANSITION,
	OPEN_CRAFTING_MENU,
}
## Whether the object can be interacted with by the player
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
## Loot to drop when destroyed
@export var death_loot_table: LootTable

## Dialog lines when interacted with
@export var LINES: Array[String] = [
	"Hello, I am an object",
	"Well,... see ya",
]

## Whether the player will receive contact damage on touching the object
@export var do_contact_damage: bool = false
## If do_contact_damage, the player will receive damage when entering this hurtbox area
@export var hurtbox_area: Shape2D
@export var hurtbox_area_position: Vector2 = Vector2.ZERO
## Contact damage dealt to player if do_contact_damage
@export_range(0.0, 10.0, 1.0, "or_greater", "or_less") var damage: float = 1.0
## Knockback dealt to the player on dealing contact damage
@export_range(0.0, 100.0, 10.0) var knockback: float = 10.0

## z-layer of the object. treated as relative, but objects default to 2, so they will
## appear in front or behind the player based on vertical position offset. The background
## is layer -2. So, to make an object behind everything except the bg, use -1
@export var z_index: int = 2


## Runtime checks to make sure all required fields are set
## TODO this function never gets called. changing it to _init only calls it with all class fields null
func _ready() -> void:
	size_in_tiles = Vector2i(height_in_tiles, width_in_tiles)
	# Check all required animations are present.
	var anims: PackedStringArray = sprite_frames.get_animation_names()
	assert("idle" in anims, "Missing 'idle' animation") # default animation, fine if only one frame

	#if stats.breakable:
	#assert("death" in anims, "Missing 'death' animation")
	if interactible:
		match (interact_behavior):
			INTERACT_BEHAVIOR.NONE:
				assert(false, "Interactible object missing interact_behavior")
			INTERACT_BEHAVIOR.DROP_LOOT, INTERACT_BEHAVIOR.DROP_LOOT_AND_DISAPPEAR:
				assert(interact_loot_table, "Missing interact loot table")
			INTERACT_BEHAVIOR.TALK:
				assert(LINES, "Missing dialog")
			_:
				pass
		assert(interact_behavior != INTERACT_BEHAVIOR.NONE, "Interactible object missing interact_behavior")
		#assert("interact" in anims, "Missing 'interact' animation")
