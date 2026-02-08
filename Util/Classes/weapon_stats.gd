## Stats for a player weapon
class_name WeaponStats
extends Resource

## In-game name for this weapon
@export var display_name: String

enum WEAPON_TYPE {GUN, MELEE}
@export var type := WEAPON_TYPE.GUN

enum BULLET_ATTRIBUTE {NONE, CAN_BREAK_TREES}
## Special attributes can be applied by appending to this list
@export var attributes: Array[BULLET_ATTRIBUTE] = []

@export_group("General Stats")
@export_range(0, 5, 0.5) var firing_cooldown := 0.5
@export var damage := 5.0
@export var knockback := 1.0
@export var camera_shake_amount : float = 15.0
## Chance to critical hit
@export_range(0.0, 1.0, 0.1) var crit_chance := 0.1
## Multiplier applied to damage if it crits
@export var crit_damage_mult := 2.0

@export_group("Gun-Only Stats")
## If set, the atlas used for Sprite will be swapped to one of these chosen at random.
## TODO make various seed packet upgrades, when obtained will add that vegetable to the machine gun clusterfuck
@export var bullet_variants: Array[BulletStats]
## Whether the bullet will be destroyed on hitting something or just phase through
@export var has_physics_collision := false
## How fast the bullet will travel
@export var speed := 200.0
## Number of enemies a bullet can pass through before being destroyed
@export var max_pierce := 1
## Random variation, in degrees
@export var inaccuracy : float = 10.0
## Max lifetime of a bullet, in seconds
@export var lifetime : float = 1.0
## Scaled dampening coefficient. Closer to 0 = bullet persists longer / goes farther before speed is damped to 0
@export var dampening_ratio : float = 0.05
## Flat dampening coefficient. Only takes effect when speed is very low
@export var dampening : float = 50.0
## If nonzero, bullet will spiral at this speed instead of going in a straight line
@export var rotation_speed := 0.0

func _init() -> void:
	# Enforce stat restrictions based on type.
	# NOTE: these changes may affect other weapons if any use the same WeaponStats instance.
	match type:
		WeaponStats.WEAPON_TYPE.GUN:
			pass
		WeaponStats.WEAPON_TYPE.MELEE:
			camera_shake_amount = 0.0
			max_pierce = 9999
			inaccuracy = 0
