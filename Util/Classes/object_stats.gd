class_name ObjectStats extends Resource

## Sprite sheet including animations, at minimum must have:
## idle  (fine if only one frame)
## death (if destructable)
## interact (if interactable)
@export var sprite_frames: SpriteFrames

## Whether the object will block the player from moving through it
@export var has_collision: bool = true

## Whether the object can be broken by player's attacks
@export var breakable: bool = true
## Health of object (if breakable)
@export var max_health: float = 10.0

## Whether the object can be interacted with by the player
@export var interactible: bool = false
## Loot to drop when broken / interacted with
@export var loot_table: LootTable


## Whether the player will receive contact damage on touching the object
@export var do_contact_damage: bool = false
## Contact damage dealt to player if do_contact_damage
@export var damage: float = 1.0

@export_group("Geometry")

#@export var hitbox_collision_shape_radius = 8.0
#@export var hitbox_collision_shape_height = 28.0
#@export var hitbox_collision_position = Vector2(0.0, -10.0)
#
#@export var floor_collision_shape_radius = 4.0
#@export var floor_collision_shape_height = 8.0
#@export var floor_collision_position = Vector2(0.0, -2.0)
#@export var floor_collision_rotation_degrees = 90.0
#
#@export var sprite_offset = Vector2(0.0, -10.0)
