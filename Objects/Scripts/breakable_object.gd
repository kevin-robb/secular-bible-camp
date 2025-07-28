extends StaticBody2D
class_name BreakableObject

signal damaged(attack: Attack)

@export var stats: ObjectStats

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var health: Health = $Health

var alive := true

var item_drop : PackedScene = preload("res://Objects/Scenes/item_drop.tscn")


func _ready():
	assert(stats, "Must set ObjectStats")
	randomize()

	if stats.sprite_frames:  # makes it easier to omit it here when copying the scene itself to make new objects
		animated_sprite_2d.sprite_frames = stats.sprite_frames
	
	if randf() < 0.5:
		animated_sprite_2d.flip_h = true
		animated_sprite_2d.offset.x *= -1
	# Check all required animations are present.
	var anims: PackedStringArray = animated_sprite_2d.sprite_frames.get_animation_names()
	assert("idle" in anims, "Missing 'idle' animation")  # default animation, fine if only one frame
	
	#$Hitbox/CollisionShape2D.shape.radius = 8.0
	#$Hitbox/CollisionShape2D.shape.height = 28.0
	#$Hitbox/CollisionShape2D.position = Vector2(0.0, -10.0)
	#
	#$FloorCollision.shape.radius = 4.0
	#$FloorCollision.shape.height = 8.0
	#$FloorCollision.position = Vector2(0.0, -2.0)
	#$FloorCollision.rotation_degrees = 90.0
	#
	#$AnimatedSprite2D.offset = Vector2(0.0, -10.0)

	
	if stats.breakable:
		#assert("death" in anims, "Missing 'death' animation")
		health.max_health = stats.max_health
		# for some reason the hitboxes started being disabled by default, so this fixes them
		$Hitbox/CollisionShape2D.disabled = false
		$HealthBar.self_modulate = Color(0.0, 1.0, 0.0)  # make the health bar green if friendly
	else:
		## Not breakable, don't need some components
		$Hitbox.queue_free()
		$Health.queue_free()
		$HealthBar.queue_free()

	if stats.interactible:
		assert("interact" in anims, "Missing 'interact' animation")
		$InteractionArea.interact = Callable(self, "_on_interact")
	else:
		$InteractionArea.queue_free()
		
	if not stats.has_collision:
		$FloorCollision.queue_free()
	
	# start idle animation, always run
	animated_sprite_2d.play("idle")

func on_damaged(attack: Attack) -> void:
	damaged.emit(attack)


func on_death() -> void:
	alive = false
	# disable getting hit and physics collision
	$Hitbox.set_deferred("disabled", true)
	$FloorCollision.set_deferred("disabled", true)
	if stats.loot_table:
		for stack: ItemStack in stats.loot_table.roll_loot():
			var spawned_item : ItemDrop = item_drop.instantiate()
			spawned_item.stack = stack
			spawned_item.global_position = global_position
			get_tree().current_scene.add_child.call_deferred(spawned_item)
	# death animation
	if animated_sprite_2d and animated_sprite_2d.sprite_frames.has_animation("death"):
		animated_sprite_2d.play("death")
		await animated_sprite_2d.animation_finished
	# fade out then queue_free
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.5).set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_OUT)
	tween.tween_callback(queue_free)  # free when done
	#tween.tween_callback(queue_free).set_delay(2)  # free after 2 seconds
	tween.play()

func _on_interact() -> void:
	# interact to open chest is same as breaking it
	if animated_sprite_2d and animated_sprite_2d.sprite_frames.has_animation("death"):
		animated_sprite_2d.play("death")
	on_death()
	
	#DialogManager.start_dialog(global_position, lines, speech_sound)
	#sprite.flip_h = interaction_area.get_overlapping_bodies()[0].global_position.x < global_position.x
	#await DialogManager.dialog_finished  # wait here for dialog to finish before re-enabling InteractionManager
