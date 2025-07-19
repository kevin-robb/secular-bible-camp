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

var item_drop : PackedScene = preload("res://Objects/Scenes/item_drop.tscn")

const LINES: Array[String] = [
	"Mooooo",
	"Wait...",
	"Hey, knock it off!",
	"Well, see you later"
]

func _ready():
	randomize()
	stats = stats.duplicate()  # <-- makes any changes to stats at runtime affect only one individual enemy
	# Distribute stats where they need to be
	health.max_health = stats.max_health
	# Compute randomized stats for this entity
	stats.chase_speed = stats.chase_speed_mean + randf_range(-stats.chase_speed_variation, stats.chase_speed_variation)
	stats.wander_speed = stats.wander_speed_mean + randf_range(-stats.wander_speed_variation, stats.wander_speed_variation)
	
	animated_sprite_2d.sprite_frames = stats.sprite_frames
	#sprite.texture = stats.texture
	animated_sprite_2d.modulate = Color("ffffff")
	animated_sprite_2d.rotation = 0.0
	animated_sprite_2d.position = Vector2.ZERO
	#animated_sprite_2d.frame = 0
	
	# Setup aggro group
	if stats.aggro_group:
		stats.aggro_group = "enemy_" + stats.aggro_group
		add_to_group(stats.aggro_group)
	
	aggro = not stats.friendly and not stats.ignore_player
	
	# for some reason the hitboxes started being disabled by default, so this fixes them
	$Hitbox/CollisionShape2D.disabled = false
	$"Hurtbox/Hurt Collision".disabled = false
	
	if stats.friendly:
		$HealthBar.self_modulate = Color(0.0, 1.0, 0.0)  # make the health bar green if friendly
		$Hurtbox.disabled = true  # can't hurt the player, don't need a hurtbox
	else:
		stats.follow_radius = 0.0
		$Hurtbox.disabled = false
		$Hitbox.disabled = false
	
	if not stats.interactible:
		$InteractionArea.queue_free()
	else:
		# now that we're ready, setup callback for initial state's interact
		$InteractionArea.interact = Callable($EnemyStateMachine.current_state, "on_interact")


## Make this enemy aggressive to the player, unless it is too far away from the originally damaged enemy "aggressor"
func enable_aggro(aggressor_position: Vector2) -> void:
	if aggro or global_position.distance_to(aggressor_position) > stats.aggro_radius: return
	aggro = true
	stats.friendly = false
	stats.ignore_player = false
	$HealthBar.self_modulate = $HealthBar.color  # set back to red
	$Hurtbox.disabled = false
	stats.follow_radius = 0.0  # no following for baddies :/
	stats.chase_radius = 1.5 * stats.aggro_radius  # immediately start chasing after detection
	stats.detection_radius = stats.aggro_radius


func on_damaged(attack: Attack) -> void:
	if stats.aggro_group:
		get_tree().call_group(stats.aggro_group, "enable_aggro", global_position)
	elif (stats.friendly or stats.ignore_player) and stats.can_aggro:
		enable_aggro(global_position)
	damaged.emit(attack)


func on_death() -> void:
	alive = false
	$"Hurtbox/Hurt Collision".set_deferred("disabled", true)  # don't damage the player any more
	if stats.loot_table:
		for stack: ItemStack in stats.loot_table.roll_loot():
			var spawned_item : ItemDrop = item_drop.instantiate()
			spawned_item.stack = stack
			spawned_item.global_position = global_position
			get_tree().current_scene.add_child.call_deferred(spawned_item)
	# TODO replace some parts of the animation player with tweens to make it more generalizable


func _on_animated_sprite_2d_animation_finished() -> void:
	#print("finished animation ", animated_sprite_2d.get_animation())
	if animated_sprite_2d.get_animation() == "death":
		self.call_deferred("queue_free")
