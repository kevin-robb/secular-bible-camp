class_name Enemy
extends CharacterBody2D

signal damaged(attack: Attack)

@export var stats: EnemyStats

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var health: Health = $Health
@onready var interaction_area: InteractionArea = $InteractionArea

var alive := true
var stunned := false
var aggro := false  # whether currently aggressive towards player
var talking := false  # whether currently has a dialog box

var current_speed := 0.0

func _ready():
	randomize()
	stats = stats.duplicate(true)  # <-- makes any changes to stats at runtime affect only one individual enemy
	stats.setup()  # randomly set speeds from parameters
	# Distribute stats where they need to be
	health.max_health = stats.max_health
	
	animated_sprite_2d.sprite_frames = stats.sprite_frames
	#sprite.texture = stats.texture
	animated_sprite_2d.modulate = Color("ffffff")
	animated_sprite_2d.rotation = 0.0
	animated_sprite_2d.position = Vector2.ZERO
	#animated_sprite_2d.frame = 0
	
	# Setup aggro group
	if stats.respond_aggro_group != EnemyStats.AGGRO_GROUP.NONE:
		#print("Adding enemy to aggro response group: ", stats.respond_aggro_group_str)
		add_to_group(stats.respond_aggro_group_str)
	
	aggro = stats.do_contact_damage and stats.player_response == EnemyStats.PLAYER_RESPONSE.CHASE
	
	# for some reason the hitboxes started being disabled by default, so this fixes them
	$Hitbox/CollisionShape2D.disabled = false
	$"Hurtbox/Hurt Collision".disabled = false
	
	if not stats.do_contact_damage:
		$HealthBar.self_modulate = Color(0.0, 1.0, 0.0)  # make the health bar green if friendly
		$Hurtbox.disabled = true  # can't hurt the player, don't need a hurtbox
	else:
		stats.follow_radius = 0.0
		$Hurtbox.disabled = false
	
	if not stats.interactible:
		$InteractionArea.queue_free()
	else:
		# now that we're ready, setup callback for initial state's interact
		$InteractionArea.interact = Callable($EnemyStateMachine.current_state, "on_interact")


## Make this enemy aggressive to the player, unless it is too far away from the originally damaged enemy "aggressor"
func enable_aggro(aggressor_position: Vector2) -> void:
	if aggro or global_position.distance_to(aggressor_position) > stats.aggro_radius: return
	aggro = true
	stats.do_contact_damage = true
	stats.player_response = EnemyStats.PLAYER_RESPONSE.CHASE
	$HealthBar.self_modulate = $HealthBar.color  # set back to red
	$Hurtbox.disabled = false
	stats.follow_radius = 0.0  # no following for baddies :/
	stats.chase_radius = 1.5 * stats.aggro_radius  # immediately start chasing after detection
	stats.detection_radius = stats.aggro_radius


func on_damaged(attack: Attack) -> void:
	if stats.trigger_aggro_group != EnemyStats.AGGRO_GROUP.NONE:
		#print("Triggering aggro group: ", stats.trigger_aggro_group_str)
		get_tree().call_group(stats.trigger_aggro_group_str, "enable_aggro", global_position)
	elif stats.aggro_on_hit and (not stats.do_contact_damage or stats.player_response == EnemyStats.PLAYER_RESPONSE.IGNORE):
		enable_aggro(global_position)
	damaged.emit(attack)


func on_death() -> void:
	alive = false
	$"Hurtbox/Hurt Collision".set_deferred("disabled", true)  # don't damage the player any more
	if stats.loot_table:
		stats.loot_table.roll_and_spawn_loot(global_position, get_tree().current_scene)
	# TODO replace some parts of the animation player with tweens to make it more generalizable


func _on_animated_sprite_2d_animation_finished() -> void:
	if animated_sprite_2d.get_animation() == "death":
		self.call_deferred("queue_free")
