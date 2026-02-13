@tool
extends StaticBody2D
class_name BreakableObject

signal damaged(attack: Attack)
signal interaction_triggered()

## The main stats for a particular object.
## This setter allows editing object instances in the editor for this scene.
@export var stats: ObjectStats:
	set(value):
		## NOTE the method of connecting/disconnecting the changed signal doesn't seem to recognize simple changes like sprite position...
		# Disconnect from the old resource so we don't leak memory
		#if stats and stats.changed.is_connected(update_from_stats):  stats.changed.disconnect(update_from_stats)
		stats = value
		# Connect to the new resource
		#if stats:  stats.changed.connect(update_from_stats)
		# Check if the node exists before trying to update it
		if is_inside_tree(): 
			update_from_stats()

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var health: Health = $Health
@onready var hitbox_collision: CollisionShape2D = $Hitbox/CollisionShape2D
@onready var health_bar: HealthBar = $HealthBar
@onready var hitbox: Hitbox = $Hitbox
@onready var floor_collision: CollisionShape2D = $FloorCollision
@onready var interaction_area: InteractionArea = $InteractionArea
@onready var interaction_area_collision: CollisionShape2D = $InteractionArea/CollisionShape2D
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hurtbox_collision: CollisionShape2D = $Hurtbox/CollisionShape2D

## Whether this object is "alive"; set to false after broken or interaction
var alive := true

## Apply the current stats to this scene instance
func update_from_stats():
	# TODO Use get_node instead of @onready if the setter runs early
	if not stats:  return
	# Update the SpriteFrames
	if animated_sprite_2d and stats.sprite_frames:
		animated_sprite_2d.sprite_frames = stats.sprite_frames
		animated_sprite_2d.position = stats.sprite_position
	# Update collision areas
	if floor_collision:  floor_collision.shape = stats.floor_collision_area
	if hitbox_collision: hitbox_collision.shape = stats.hitbox_area
	if interaction_area_collision: interaction_area_collision.shape = stats.interaction_area
	if hurtbox_collision: hurtbox_collision.shape = stats.hurtbox_area
	# Finish setup of other fields (skip for editor)
	if animated_sprite_2d and not Engine.is_editor_hint():
		setup_from_stats()
#
## This ensures that any edits in inside the resource cause the
## change to be reflected in the editor viewport instantly.
func _process(_delta):
	if Engine.is_editor_hint():
		update_from_stats()

func _ready():
	assert(stats, "Must set ObjectStats")
	randomize()
	update_from_stats()

## One-time setup after setting stats, skipped for editor-only
func setup_from_stats():
	if stats.flip_sprite_randomly and randf() < 0.5:
		animated_sprite_2d.flip_h = true
		animated_sprite_2d.offset.x *= -1
	# Check all required animations are present.
	var anims: PackedStringArray = animated_sprite_2d.sprite_frames.get_animation_names()
	assert("idle" in anims, "Missing 'idle' animation")  # default animation, fine if only one frame
	# for some reason the hitboxes started being disabled by default, so this fixes them
	hitbox_collision.disabled = false

	if stats.breakable:
		#assert("death" in anims, "Missing 'death' animation")
		health.max_health = stats.max_health
		# make the health bar green if friendly, red if not
		if stats.do_contact_damage:  health_bar.self_modulate = Color(1.0, 0.0, 0.0)
		else:  health_bar.self_modulate = Color(0.0, 1.0, 0.0)
	else:
		## Not breakable, don't need some components
		#hitbox.queue_free()  # still need it for bullets to break on contact
		health.queue_free()
		health_bar.queue_free()

	if stats.interactible:
		if not stats.trigger_level_transition:
			assert("interact" in anims, "Missing 'interact' animation")
		interaction_area.interact = Callable(self, "_on_interact")
		if stats.interact_text:
			interaction_area.action_name = stats.interact_text
	elif stats.trigger_level_transition:
		pass # use interact area to automatically send interact signal
		assert(false, "non-interactive object that triggers level transition is not yet implemented")
	else:
		interaction_area.queue_free()
		
	if not stats.has_collision:
		floor_collision.queue_free()
	
	if not stats.do_contact_damage:
		# can't deal damage, don't need hurtbox
		hurtbox.queue_free()
	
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
