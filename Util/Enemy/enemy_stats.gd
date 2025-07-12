class_name EnemyStats
extends Resource

## Sprite sheet texture expected format: 24 rows  x 576 columns
## Where animation sprites have the following index-wise correspondence:
## Reset: 0
## Idle: 0, 1, 2, 1, 2,  1, 2, 1, 0
## Walk: 4, 5, 6, 7, 8, 9
## Run: 18, 19, 20, 21, 22, 23
## Stun: 14, 15(all white), 16, 14, 13a
## Death: 14, 15, 16
@export var texture: Texture2D
# TODO animation speed? better would be to just actually generalize the animation player

@export var loot_table : LootTable
@export var max_health := 10.0
## Damage dealt on contact with the player
@export var contact_damage := 1.0
## Knockback dealt to the player on dealing contact damage
@export var knockback := 10.0

@export_group("Behavior")
## Whether the enemy will hurt the player
@export var friendly := false
## Whether the enemy will ignore the player, or chase/follow
@export var ignore_player := false
## If damaged by the player, disable friendly/ignore_player and become aggro
@export var can_aggro := false
## If can_aggro, and a group is set, ALL enemies with this group will aggro!
@export var aggro_group: String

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
