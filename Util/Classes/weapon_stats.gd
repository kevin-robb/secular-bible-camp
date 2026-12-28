class_name WeaponStats
extends Resource
## Stats for a player weapon

## Distinct types of weapons
enum WEAPON_TYPE { GUN, MELEE, FOOD }
enum BULLET_ATTRIBUTE { NONE, CAN_BREAK_TREES }

## In-game name for this weapon
@export var display_name: String
## In-game display icon for this weapon
@export var texture: Texture2D
## Fundamental type of weapon this is
@export var type: WEAPON_TYPE = WEAPON_TYPE.GUN
## Whether this weapon is (initially) unlocked for the player to use
@export var unlocked: bool = true
## Whether this weapon is unlocked only in developer mode
@export var dev_only: bool = false
## Special attributes can be applied by appending to this list
@export var attributes: Array[BULLET_ATTRIBUTE] = []
## [Optional] Name of player animation to play when using/firing this weapon
@export var player_use_animation: String
## [Optional] Starting upgrades for this weapon.
## Basically a way to give a weapon some unique feature, implemented as an upgrade strategy.
@export var starting_upgrades: Array[BaseUpgradeStrategy]
## Sound to play each time the weapon is used; empty = the default one ("player_shoot" in the AudioRegistry)
@export var sound_effect: SoundEffect

@export_group("General Stats")
## Delay between attacks, in seconds
@export_range(0.01, 5.0, 0.01) var firing_cooldown: float = 0.5
## Damage dealt per hit
@export var damage: float = 5.0
## Knockback applied to hit enemies, in px/sec
@export var knockback: float = 1.0
## Amount to shake the camera when attack triggers (amplitude, in px)
@export_range(0.0, 50.0, 5.0) var camera_shake_amount: float = 15.0
## Chance to critical hit
@export_range(0.0, 1.0, 0.1) var crit_chance: float = 0.1
## Multiplier applied to damage if it crits
@export var crit_damage_mult: float = 2.0
## Max lifetime of a bullet/collision area, in seconds
@export_range(0.0, 10.0, 0.1) var lifetime: float = 1.0
## Distance from player to spawn bullet/collision area, in pixels
@export_range(0.0, 25.0, 5.0) var spawn_dist_from_player: float = 5.0

@export_group("Gun-Only Stats")
## At least one bullet variant must be specified. If more, one will be chosen at random when each bullet is spawned.
## TODO make various seed packet upgrades, when obtained will add that vegetable to the machine gun clusterfuck
@export var bullet_variants: Array[BulletStats]
## Whether the bullet will be destroyed on hitting something or just phase through
@export var has_physics_collision: bool = false
## How fast the bullet will travel
@export_range(0.0, 1600.0, 50.0) var speed: float = 200.0
## Number of enemies a bullet can pass through before being destroyed
@export_range(0, 9999, 1) var max_pierce: int = 1
## Random variation, in degrees
@export_range(0.0, 30.0, 5.0) var inaccuracy: float = 10.0
## Scaled dampening coefficient. Closer to 0 = bullet persists longer / goes farther before speed is damped to 0
@export_range(0.0, 0.1, 0.01) var dampening_ratio: float = 0.05
## Flat dampening coefficient. Only takes effect when speed is very low
@export_range(0.0, 100.0, 10.0) var dampening: float = 50.0
## If nonzero, bullet will spiral at this speed instead of going in a straight line
@export_range(0.0, 10.0, 1.0) var spiral_speed: float = 0.0

@export_group("Gun or Food Stats")
## Type of ammo required, if applicable
@export var ammo_type: Item.AMMO_TYPE = Item.AMMO_TYPE.NONE

@export_group("Food-Only Stats")
## How much HP is recovered when eating this food
@export_range(0, 50, 1) var hp_recovered: int = 0


## Get the label to show for the active weapon display
## @param ammo_amount How much ammo of required type (-1 for NONE/infinite)
## @return text to display
func get_display_label(ammo_amount: int) -> String:
	if type == WEAPON_TYPE.MELEE:
		return self.display_name
	elif self.ammo_type == Item.AMMO_TYPE.NONE:
		return self.display_name + " x 󰛤  "
	elif ammo_amount == -1:
		assert(false, "Illegal: -1 ammo only valid for ammo type NONE")
		return self.display_name + " x 󰛤  "
	else:
		return self.display_name + " x " + str(ammo_amount)


func _ready() -> void:
	assert(display_name and !display_name.is_empty(), "Must set display_name")
	assert(bullet_variants and !bullet_variants.is_empty(), "Must set at least one bullet variant")
	assert(firing_cooldown > 0)
	# enforce unique bulley keys
	var used_keys: Array[String] = []
	# init all weapons, and disable them by default
	for bs: BulletStats in bullet_variants:
		assert(bs.key not in used_keys, "Bullet variants for " + display_name + " has repeated key " + bs.key)
		used_keys.append(bs.key)


## Check if this weapon is currently usable
## @return bool
func usable() -> bool:
	if not unlocked:
		return false
	elif dev_only:
		return GlobalSettings.DEVELOPER_MODE
	else:
		return true
