@tool
extends StaticBody2D

class_name BreakableObject

signal interaction_triggered()

## The main stats for a particular object.
## This setter allows editing object instances in the editor for this scene.
@export var stats: ObjectStats:
	set(value):
		## NOTE the method of connecting/disconnecting the changed signal doesn't seem to recognize simple changes like position...
		# Disconnect from the old resource so we don't leak memory
		if stats and stats.changed.is_connected(update_from_stats):
			stats.changed.disconnect(update_from_stats)
		stats = value
		# Connect to the new resource
		if stats:
			stats.changed.connect(update_from_stats)
		# Check if the node exists before trying to update it
		if is_inside_tree():
			update_from_stats()

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox_collision: CollisionShape2D = $Hitbox/CollisionShape2D
@onready var health_bar: HealthBar = $HealthBar
@onready var hitbox: Hitbox = $Hitbox
@onready var floor_collision: CollisionShape2D = $FloorCollision
@onready var interaction_area: InteractionArea = $InteractionArea
@onready var interaction_area_collision: CollisionShape2D = $InteractionArea/CollisionShape2D
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hurtbox_collision: CollisionShape2D = $Hurtbox/CollisionShape2D

## Whether this object is "alive"; set to false after broken or interaction
var alive: bool = true
## Offset to apply to the death animation sprite, if applicable; copied outside of stats to allow modification
var death_anim_offset: Vector2
## Flag set once interaction is done to prevent its loot table from triggering again
var interact_loot_table_triggered: bool = false


## Apply the current stats to this scene instance
func update_from_stats() -> void:
	# TODO Use get_node instead of @onready if the setter runs early
	if not stats:
		return
	# Update the SpriteFrames
	if animated_sprite_2d and stats.sprite_frames:
		animated_sprite_2d.sprite_frames = stats.sprite_frames
	# Update collision areas
	if floor_collision:
		floor_collision.shape = stats.floor_collision_area
	if hitbox_collision:
		hitbox_collision.shape = stats.hitbox_area
	if interaction_area_collision:
		interaction_area_collision.shape = stats.interaction_area
	if hurtbox_collision:
		hurtbox_collision.shape = stats.hurtbox_area

	# do the inverse of update_stats_from_editor
	if animated_sprite_2d:
		animated_sprite_2d.position = stats.sprite_frames_position
	if floor_collision:
		floor_collision.position = stats.floor_collision_area_position
	if hitbox_collision:
		hitbox_collision.position = stats.hitbox_area_position
	if interaction_area_collision:
		interaction_area_collision.position = stats.interaction_area_position
	if hurtbox_collision:
		hurtbox_collision.position = stats.hurtbox_area_position

	# Finish setup of other fields (skip for editor)
	if animated_sprite_2d and not Engine.is_editor_hint():
		setup_from_stats()


## Set fields in current ObjectStats based on changes in this scene
func update_stats_from_editor() -> void:
	if not stats:
		return
	if animated_sprite_2d:
		stats.sprite_frames_position = animated_sprite_2d.position
	if floor_collision:
		stats.floor_collision_area_position = floor_collision.position
	if hitbox_collision:
		stats.hitbox_area_position = hitbox_collision.position
	if interaction_area_collision:
		stats.interaction_area_position = interaction_area_collision.position
	if hurtbox_collision:
		stats.hurtbox_area_position = hurtbox_collision.position


## This ensures that any edits in inside the resource cause the
## change to be reflected in the editor viewport instantly.
func _process(_delta: float) -> void:
	if stats and Engine.is_editor_hint():
		#update_from_stats()  # handled with signals
		update_stats_from_editor()


func _ready() -> void:
	assert(stats, "Must set ObjectStats")
	randomize()
	update_from_stats()


## One-time setup after setting stats, skipped for editor-only
func setup_from_stats() -> void:
	z_index = stats.z_index
	# make local copies of some fields so we can freely modify them w/o affecting other objects of this type
	death_anim_offset = stats.death_anim_offset
	animated_sprite_2d.sprite_frames = stats.sprite_frames.duplicate(true)
	if stats.flip_sprite_randomly and randf() < 0.5:
		animated_sprite_2d.flip_h = true
		animated_sprite_2d.offset.x *= -1
		death_anim_offset.x *= -1
	# for some reason the hitboxes started being disabled by default, so this fixes them
	hitbox_collision.disabled = false

	if stats.breakable:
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
		interaction_area.interact = Callable(self, "_on_interact")
		if stats.interact_text:
			interaction_area.action_name = stats.interact_text

		if stats.interact_behavior == ObjectStats.INTERACT_BEHAVIOR.OPEN_CRAFTING_MENU:
			var player_hud: PlayerHUD = get_tree().get_first_node_in_group("player_hud")
			## Open/close crafting menu based on proximity to workbench
			interaction_area.area_registered.connect(player_hud.toggle_crafting_menu)
			interaction_area.use_only_for_proximity = true
	else:
		interaction_area.queue_free()

	if not stats.has_collision:
		floor_collision.queue_free()

	if not stats.do_contact_damage:
		# can't deal damage, don't need hurtbox
		hurtbox.queue_free()

	if stats.pick_random_static_idle_frame:
		# remove all "idle" frames other than one randomly chosen one
		while animated_sprite_2d.sprite_frames.get_frame_count("idle") > 1:
			var rmv_frame: int = randi_range(0, animated_sprite_2d.sprite_frames.get_frame_count("idle") - 1)
			animated_sprite_2d.sprite_frames.remove_frame("idle", rmv_frame)

	# start idle animation, always run
	animated_sprite_2d.play("idle")


## Called when Hitbox is triggered
func on_damaged(_attack: Attack) -> void:
	# Count a damage as an interact and try to play interact -> interact_done.
	# If anims not present, does nothing.
	_play_interact_anim()


## Called by HealthComponent when hp reaches 0, OR on interact if should disappear after interaction
func on_death() -> void:
	alive = false
	# disable getting hit and physics collision
	if hitbox:
		hitbox.set_deferred("disabled", true)
	if floor_collision:
		floor_collision.set_deferred("disabled", true)
	if stats.death_loot_table:
		stats.death_loot_table.roll_and_spawn_loot(global_position, get_tree().current_scene)
	# death animation
	if animated_sprite_2d and animated_sprite_2d.sprite_frames.has_animation("death"):
		animated_sprite_2d.offset += death_anim_offset
		animated_sprite_2d.play("death")
		await animated_sprite_2d.animation_finished
	# fade out then queue_free
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_OUT)
	tween.tween_callback(queue_free) # free when done
	#tween.tween_callback(queue_free).set_delay(2)  # free after 2 seconds
	tween.play()


## Trigger a one-time drop from the interact_loot_table (if exists)
func _trigger_interact_loot_table() -> void:
	if stats.interact_loot_table and not interact_loot_table_triggered:
		interact_loot_table_triggered = true
		stats.interact_loot_table.roll_and_spawn_loot(global_position, get_tree().current_scene)


## Play "interact" animation, wait for it to finish, and play "interact_done" if present
## @return whether "interact_done" was played at the end
func _play_interact_anim() -> bool:
	# only do this once
	if animated_sprite_2d.animation == "interact_done":
		return false
	if interaction_area:
		interaction_area.queue_free()
	elif stats.interactible:
		return false # already triggered
	# trigger the loot table drop (one-time)
	_trigger_interact_loot_table()
	# play the animation
	if animated_sprite_2d and animated_sprite_2d.sprite_frames.has_animation("interact"):
		animated_sprite_2d.play("interact")
		await animated_sprite_2d.animation_finished # wait for it to finish
		if animated_sprite_2d.sprite_frames.has_animation("interact_done"):
			animated_sprite_2d.play("interact_done")
			return true
	return false


func _on_interact() -> void:
	match (stats.interact_behavior):
		ObjectStats.INTERACT_BEHAVIOR.OPEN_CRAFTING_MENU:
			var player_hud: PlayerHUD = get_tree().get_first_node_in_group("player_hud")
			player_hud.toggle_crafting_menu(true)
		ObjectStats.INTERACT_BEHAVIOR.TRIGGER_LEVEL_TRANSITION:
			interaction_triggered.emit() # nothing else needed; node will be culled along with everything else
		ObjectStats.INTERACT_BEHAVIOR.DROP_LOOT:
			_trigger_interact_loot_table()
			await _play_interact_anim()
		ObjectStats.INTERACT_BEHAVIOR.DROP_LOOT_AND_DISAPPEAR:
			_trigger_interact_loot_table()
			await _play_interact_anim()
			on_death()
		_:
			assert(false, "Unhandled interact_behavior: " + str(stats.interact_behavior))
