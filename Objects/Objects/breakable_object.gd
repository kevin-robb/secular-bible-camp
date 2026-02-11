extends StaticBody2D
class_name BreakableObject

signal damaged(attack: Attack)
signal interaction_triggered()

@export var stats: ObjectStats

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var health: Health = $Health
@onready var health_bar: HealthBar = $HealthBar
@onready var hitbox: Hitbox = $Hitbox
@onready var floor_collision: CollisionShape2D = $FloorCollision

var alive := true

func _ready():
	assert(stats, "Must set ObjectStats")
	randomize()

	if stats.sprite_frames:  # makes it easier to omit it here when copying the scene itself to make new objects
		animated_sprite_2d.sprite_frames = stats.sprite_frames
	
	if stats.flip_sprite_randomly and randf() < 0.5:
		animated_sprite_2d.flip_h = true
		animated_sprite_2d.offset.x *= -1
	# Check all required animations are present.
	var anims: PackedStringArray = animated_sprite_2d.sprite_frames.get_animation_names()
	assert("idle" in anims, "Missing 'idle' animation")  # default animation, fine if only one frame
	
	# for some reason the hitboxes started being disabled by default, so this fixes them
	$Hitbox/CollisionShape2D.disabled = false

	if stats.breakable:
		#assert("death" in anims, "Missing 'death' animation")
		health.max_health = stats.max_health
		# make the health bar green if friendly, red if not
		if stats.do_contact_damage:
			health_bar.self_modulate = Color(1.0, 0.0, 0.0)
		else:
			health_bar.self_modulate = Color(0.0, 1.0, 0.0)
	else:
		## Not breakable, don't need some components
		#hitbox.queue_free()  # still need it for bullets to break on contact
		$Health.queue_free()
		health_bar.queue_free()

	if stats.interactible:
		if not stats.trigger_level_transition:
			assert("interact" in anims, "Missing 'interact' animation")
		$InteractionArea.interact = Callable(self, "_on_interact")
		if stats.interact_text:
			$InteractionArea.action_name = stats.interact_text
	elif stats.trigger_level_transition:
		pass # use interact area to automatically send interact signal
		assert(false, "non-interactive object that triggers level transition is not yet implemented")
	else:
		$InteractionArea.queue_free()
		
	if not stats.has_collision:
		floor_collision.queue_free()
	
	if not stats.do_contact_damage:
		# can't deal damage, don't need hurtbox
		$Hurtbox.queue_free()
	
	# start idle animation, always run
	animated_sprite_2d.play("idle")

func on_damaged(attack: Attack) -> void:
	# show health bar on taking any damage
	if health_bar:
		health_bar.visible = true
	if stats.breakable:
		damaged.emit(attack)


func on_death() -> void:
	alive = false
	if stats.trigger_level_transition:
		interaction_triggered.emit()
		return  # will be culled along with everything else
	# disable getting hit and physics collision
	if hitbox:
		hitbox.set_deferred("disabled", true)
	if floor_collision:
		floor_collision.set_deferred("disabled", true)
	if stats.loot_table:
		stats.loot_table.roll_and_spawn_loot(global_position, get_tree().current_scene)
	# death animation
	if animated_sprite_2d and animated_sprite_2d.sprite_frames.has_animation("death"):
		animated_sprite_2d.play("death")
		await animated_sprite_2d.animation_finished
	# fade out then queue_free
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_OUT)
	tween.tween_callback(queue_free)  # free when done
	#tween.tween_callback(queue_free).set_delay(2)  # free after 2 seconds
	tween.play()

func _on_interact() -> void:
	# interact to open chest is same as breaking it
	if animated_sprite_2d and animated_sprite_2d.sprite_frames.has_animation("interact"):
		animated_sprite_2d.play("interact")
	on_death()
	
	#DialogManager.start_dialog(global_position, lines, speech_sound)
	#sprite.flip_h = interaction_area.get_overlapping_bodies()[0].global_position.x < global_position.x
	#await DialogManager.dialog_finished  # wait here for dialog to finish before re-enabling InteractionManager
