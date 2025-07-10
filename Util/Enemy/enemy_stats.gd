class_name EnemyStats
extends Resource


@export var texture: Texture2D
@export var loot_table : LootTable
@export var max_health := 10.0

@export_group("Behavior")
## Whether the enemy will hurt the player
@export var friendly := false
## Whether the enemy will ignore the player, or chase/follow
@export var ignore_player := false

@export_group("Movement")
@export var acceleration_time := 2.5
@export var friction := 1.0
## On spawn, enemy will be assigned a random chase speed in range U(mean += variation)
@export var chase_speed_mean := 70.0
@export var chase_speed_variation := 10.0
## On spawn, enemy will be assigned a random wander speed in range U(mean += variation)
@export var wander_speed_mean := 5.0
@export var wander_speed_variation := 3.0
@export var min_wander_time := 2.5
@export var max_wander_time := 10.0

@export_group("Vision Ranges")
## Distance to see the player and enter chase/follow state
@export var detection_radius := 100.0
## Distance to lose sight of player end exit chase/follow state.
## Should be greater than detection_radius for smooth behavior.
@export var chase_radius := 200.0
## If friendly, try to get this close to the player (instead of attacking)
@export var follow_radius := 25.0
