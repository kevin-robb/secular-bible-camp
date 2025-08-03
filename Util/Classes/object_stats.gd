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
## Knockback dealt to the player on dealing contact damage
@export var knockback := 10.0
