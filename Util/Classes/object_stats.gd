class_name ObjectStats extends Resource

enum OBJECT_CATEGORY {NONE, INDESTRUCTABLE, TREE, CHEST}
@export var category: OBJECT_CATEGORY = OBJECT_CATEGORY.NONE

## Sprite sheet including animations, at minimum must have:
## idle  (fine if only one frame)
## death (if destructable)
## interact (if interactable)
@export var sprite_frames: SpriteFrames
## Position offset of the AnimatedSprite2D to achieve the desired "center/origin" position;
## origin should be in lower middle of the object
@export var sprite_position := Vector2.ZERO
## Whether to randomly flip the sprite horizontally when spawned
@export var flip_sprite_randomly := true
## Area of this object, in "tiles" used by world generation script.
## Format: (width, height)
@export var size_in_tiles := Vector2i(1, 1)

## Whether the object will block the player from moving through it
@export var has_collision: bool = true
## Physics collision area (should be only the "floor area" to allow walking behind it)
@export var floor_collision_area: Shape2D

## Whether the object can be broken by player's attacks
@export var breakable: bool = true
## If breakable, the collision area for the object's hitbox
@export var hitbox_area: Shape2D

## Health of object (if breakable)
@export var max_health: float = 10.0

## Whether the object can be interacted with by the player
@export var interactible: bool = false
## The area in which the player must be to get the interaction prompt
@export var interaction_area: Shape2D
## (optional) Interaction prompt override
@export var interact_text: String

## Loot to drop when broken / interacted with
@export var loot_table: LootTable

## Whether the player will receive contact damage on touching the object
@export var do_contact_damage: bool = false
## If do_contact_damage, the player will receive damage when entering this hurtbox area
@export var hurtbox_area: Shape2D
## Contact damage dealt to player if do_contact_damage
@export var damage: float = 1.0
## Knockback dealt to the player on dealing contact damage
@export var knockback := 10.0

## Whether this object represents a level transition.
## If interactible, will trigger transition on interact.
## Otherwise, will trigger automatically on player entering InteractionArea. (TODO)
@export var trigger_level_transition: bool = false
