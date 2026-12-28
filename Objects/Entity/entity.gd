@tool
class_name Entity
extends CharacterBody2D
## Unified scene script for mobile creatures/enemies and static/interactive world objects.

## The main stats for this entity.
## Setter allows live editing of Entity instances in the editor.
@export var stats: EntityStats:
	set(value):
		if stats and stats.changed.is_connected(update_from_stats):
			stats.changed.disconnect(update_from_stats)
		stats = value
		if stats:
			stats.changed.connect(update_from_stats)
		if is_inside_tree() and _is_ready:
			update_from_stats()

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
## Hitbox *for this entity to take damage*
@onready var hitbox: Hitbox = $Hitbox
## Collision area *for the player to take damage*
@onready var hitbox_collision: CollisionShape2D = $Hitbox/CollisionShape2D
# (some of these are removed if the stats say they aren't needed, see _remove_unused_nodes())
@onready var health: Health = get_node_or_null(^"Health")
@onready var floor_collision: CollisionShape2D = get_node_or_null(^"FloorCollision")
@onready var interaction_area: InteractionArea = get_node_or_null(^"InteractionArea")
@onready var interaction_area_collision: CollisionShape2D = get_node_or_null(^"InteractionArea/CollisionShape2D")
## Hurtbox *for the player to take damage*
@onready var hurtbox: Hurtbox = get_node_or_null(^"Hurtbox")
## Collision area *for the player to take damage*
@onready var hurtbox_collision: CollisionShape2D = get_node_or_null(^"Hurtbox/CollisionShape2D")
## Hurts the player during melee attacks (see EntityStats.melee_attack_area and the Attacking state)
@onready var melee_hurtbox: Hurtbox = get_node_or_null(^"MeleeHurtbox")
@onready var melee_hurtbox_collision: CollisionShape2D = get_node_or_null(^"MeleeHurtbox/CollisionShape2D")
@onready var entity_animation: EntityAnimation = get_node_or_null(^"EntityAnimation")
@onready var state_machine: EntityStateMachine = get_node_or_null(^"EntityStateMachine")

## Whether this entity is "alive"; set to false after killed, broken, or disappeared on interaction
var alive: bool = true
var stunned: bool = false
var aggro: bool = false
var talking: bool = false
## Set while in the Attacking state, which then controls the sprite instead of EntityAnimation
var attacking: bool = false
## Whether the sprite is mirrored from the way it faces in the editor (see set_sprite_mirrored)
var sprite_mirrored: bool = false
var current_speed: float = 0.0

## Offset to apply to the death animation sprite, if applicable; copied outside of stats to allow modification
var death_anim_offset: Vector2
## Flag set once interaction is done to prevent its loot table from triggering again
var interact_loot_table_triggered: bool = false

## Optional grid footprint assigned by WorldGeneration so occupancy updates on death
var world_grid: WorldGrid
var grid_cell: Vector2i = Vector2i.ZERO
var grid_size: Vector2i = Vector2i.ZERO
## Id assigned by WorldGeneration to objects it spawns (-1 otherwise), used to remember player changes
## (broken, emptied) when the level is unloaded and rebuilt
var world_object_id: int = -1
## Set by WorldGeneration before spawning: this object's one-time interaction already happened
## on an earlier visit (e.g. chest already opened), so start in that state without dropping loot again
var restore_interacted: bool = false
## Set by WorldGeneration for objects listed in the level's LevelStats.transitions (e.g. the Well):
## interacting takes the player to another level (or resets this one), overriding stats.interact_behavior
var level_transition: LevelTransition

## Entities that have a light_occluder
const LIGHT_BLOCKERS_GROUP: StringName = &"light_blockers"
## Physics layers: "Enemy" (so it can be hit), "Walls" (blocks the player), and "Light Blockers"
const LAYER_ENEMY: int = 4
const LAYER_WALLS: int = 128
const LAYER_LIGHT_BLOCKERS: int = 256
## Blocks the player's light, for solid objects (see PlayerLight)
var light_occluder: LightOccluder2D
const HEALTH_BAR_SCENE: PackedScene = preload("res://UI/Scenes/health_bar.tscn")
## Added when first hurt, since most entities never are
var health_bar: HealthBar
var health_bar_color: Color = Color.GREEN:
	set(value):
		health_bar_color = value
		if is_instance_valid(health_bar):
			health_bar.self_modulate = value
## Plays the sounds in stats that aren't tied to an event here; null if there are none
var entity_sounds: EntitySounds

var _is_ready: bool = false
var _stats_initialized: bool = false
var _setup_done: bool = false


func _enter_tree() -> void:
	# Prepare per-instance stats and visual/audio fields before child _ready() runs
	if not Engine.is_editor_hint() and stats and not _stats_initialized:
		_initialize_runtime_stats()


func _initialize_runtime_stats() -> void:
	# not a deep copy: shapes, sprites, loot tables, etc. are never changed, so all entities can share them
	# ...and those that stay in place don't change their stats either
	if stats.can_move or level_transition or stats.interact_behavior == EntityStats.INTERACT_BEHAVIOR.TRIGGER_LEVEL_TRANSITION:
		var runtime_stats: EntityStats = stats.duplicate()
		runtime_stats.id = stats.id # the copy has no resource_path to look it up from
		runtime_stats.setup()
		stats = runtime_stats
		_apply_level_transition()
	else:
		stats = stats.get_shared_runtime_stats()
	_stats_initialized = true
	_remove_unused_nodes()
	var sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite and stats.sprite_frames:
		sprite.sprite_frames = stats.sprite_frames
	var health_node := get_node_or_null("Health") as Health
	if health_node:
		health_node.hurt_sound = stats.hurt_sound


## Free the parts this entity doesn't use before they enter the tree. There are hundreds of trees, rocks, etc. in
## a level, so this matters for how long it takes to load and how much memory it needs.
func _remove_unused_nodes() -> void:
	var unused: Array[NodePath] = []
	if not stats.breakable:
		unused.append_array([^"Health"])
	if not stats.interactible:
		unused.append(^"InteractionArea")
	if not stats.has_collision:
		unused.append(^"FloorCollision")
	var can_aggro: bool = stats.aggro_on_hit or stats.respond_aggro_group != "None"
	if not stats.do_contact_damage and not (can_aggro and stats.hurtbox_area != null):
		unused.append(^"Hurtbox")
	if not (stats.can_move and stats.has_melee_attack and stats.melee_attack_area):
		unused.append(^"MeleeHurtbox")
	if not stats.can_move:
		unused.append(^"EntityAnimation")
		if not stats.interactible or stats.interact_behavior != EntityStats.INTERACT_BEHAVIOR.TALK:
			unused.append(^"EntityStateMachine")
	for path in unused:
		var node: Node = get_node_or_null(path)
		if node:
			node.free()


func _ready() -> void:
	assert(stats or Engine.is_editor_hint(), "Must set EntityStats")
	_is_ready = true
	if stats:
		update_from_stats()


## Apply the current stats to this scene instance
func update_from_stats() -> void:
	if not stats:
		return
	if is_instance_valid(animated_sprite_2d) and stats.sprite_frames:
		animated_sprite_2d.sprite_frames = stats.sprite_frames
		if stats.sprite_frames.has_animation("idle"):
			animated_sprite_2d.animation = &"idle" # editor preview (base scene has no frames of its own)
	if is_instance_valid(floor_collision):
		floor_collision.shape = stats.floor_collision_area
		floor_collision.position = stats.floor_collision_area_position
	if is_instance_valid(hitbox_collision):
		hitbox_collision.shape = stats.hitbox_area
		hitbox_collision.position = stats.hitbox_area_position
	if is_instance_valid(interaction_area_collision):
		interaction_area_collision.shape = stats.interaction_area
		interaction_area_collision.position = stats.interaction_area_position
	if is_instance_valid(hurtbox_collision):
		hurtbox_collision.shape = stats.hurtbox_area
		hurtbox_collision.position = stats.hurtbox_area_position
	if is_instance_valid(melee_hurtbox_collision):
		melee_hurtbox_collision.shape = stats.melee_attack_area
		melee_hurtbox_collision.position = stats.melee_attack_area_position
	if is_instance_valid(animated_sprite_2d):
		animated_sprite_2d.position = stats.sprite_frames_position
		if not Engine.is_editor_hint():
			# Draw it in the same place, but with its position on the ground, which is what y-sorting goes by
			animated_sprite_2d.position.y = stats.ground_y
			animated_sprite_2d.offset.y = stats.sprite_frames_position.y - stats.ground_y

	if not Engine.is_editor_hint() and not _setup_done:
		setup_from_stats()


## Set fields in current EntityStats based on changes in this scene (editor only)
func update_stats_from_editor() -> void:
	if not stats:
		return
	if is_instance_valid(animated_sprite_2d):
		stats.sprite_frames_position = animated_sprite_2d.position
	if is_instance_valid(floor_collision):
		stats.floor_collision_area_position = floor_collision.position
	if is_instance_valid(hitbox_collision):
		stats.hitbox_area_position = hitbox_collision.position
	if is_instance_valid(interaction_area_collision):
		stats.interaction_area_position = interaction_area_collision.position
	if is_instance_valid(hurtbox_collision):
		stats.hurtbox_area_position = hurtbox_collision.position
	if is_instance_valid(melee_hurtbox_collision):
		stats.melee_attack_area_position = melee_hurtbox_collision.position


func _process(_delta: float) -> void:
	if stats and Engine.is_editor_hint():
		update_stats_from_editor()


## One-time runtime setup after setting stats, skipped in editor
func setup_from_stats() -> void:
	if _setup_done:
		return
	if not _stats_initialized:
		_initialize_runtime_stats()
	_setup_done = true

	z_index = stats.z_index
	collision_layer = LAYER_ENEMY | LAYER_WALLS if stats.blocks_player else LAYER_ENEMY
	if not stats.can_move:
		snap_to_pixel()
	death_anim_offset = stats.death_anim_offset

	if stats.sprite_frames:
		if animated_sprite_2d.sprite_frames.has_animation("idle"):
			animated_sprite_2d.play("idle")
	animated_sprite_2d.modulate = Color("ffffff")
	animated_sprite_2d.rotation = 0.0

	if not stats.can_move and stats.flip_sprite_randomly and randf() < 0.5:
		set_sprite_mirrored(true)
		animated_sprite_2d.offset.x *= -1
		death_anim_offset.x *= -1

	if is_instance_valid(hitbox_collision):
		hitbox_collision.disabled = false

	health_bar_color = Color.RED if stats.do_contact_damage else Color.GREEN
	if is_instance_valid(health):
		health.health_changed.connect(_on_health_changed)

	if stats.respond_aggro_group != "None":
		add_to_group(stats.respond_aggro_group)

	aggro = stats.can_move and (stats.do_contact_damage or stats.has_melee_attack) and stats.player_response == EntityStats.PLAYER_RESPONSE.CHASE
	if aggro and stats.has_melee_attack:
		stats.follow_radius = 0.0 # keep closing in until within melee range
		health_bar_color = Color.RED

	if stats.interactible:
		interaction_area.interact = Callable(self, "_on_interact")
		if stats.interact_text:
			interaction_area.action_name = stats.interact_text
		if level_transition:
			interaction_area.action_name = level_transition.get_interact_text()
		if stats.interact_behavior == EntityStats.INTERACT_BEHAVIOR.OPEN_CRAFTING_MENU:
			var player_hud: PlayerHUD = get_tree().get_first_node_in_group("player_hud")
			interaction_area.area_registered.connect(player_hud.toggle_crafting_menu)
			interaction_area.use_only_for_proximity = true

	if stats.has_collision and stats.blocks_player and stats.blocks_light and not stats.can_move and stats.floor_collision_area:
		_add_light_occluder()

	if stats.do_contact_damage:
		stats.follow_radius = 0.0
	if is_instance_valid(hurtbox):
		hurtbox.disabled = not stats.do_contact_damage # may be turned on later, by enable_aggro()

	if is_instance_valid(melee_hurtbox):
		melee_hurtbox.damage_override = stats.melee_attack_damage
		melee_hurtbox.knockback_override = stats.melee_attack_knockback
		set_melee_hurtbox_active(false)

	if not stats.can_move:
		var frame_count: int = animated_sprite_2d.sprite_frames.get_frame_count("idle")
		if stats.pick_random_static_idle_frame:
			animated_sprite_2d.frame = randi() % maxi(frame_count, 1)
		if stats.pick_random_static_idle_frame or frame_count <= 1:
			animated_sprite_2d.pause() # nothing to animate
	_fit_on_screen_rect()

	if EntitySounds.is_needed(stats):
		entity_sounds = EntitySounds.new(self)
		add_child(entity_sounds)

	if restore_interacted:
		_restore_interacted_state()


## Stand exactly on a pixel. Otherwise things that aren't moving are rounded to the pixels of the screen differently
## as the camera moves, and seem to wobble against each other.
func snap_to_pixel() -> void:
	position = position.round()


## Everything about this entity stops while it's off-screen, so make sure that's when all of it is
func _fit_on_screen_rect() -> void:
	var texture: Texture2D = animated_sprite_2d.sprite_frames.get_frame_texture("idle", 0)
	if texture:
		var rect := Rect2(stats.sprite_frames_position - texture.get_size() / 2.0, texture.get_size())
		if stats.can_move: # may be mirrored
			rect = rect.merge(Rect2(Vector2(-rect.end.x, rect.position.y), rect.size))
		($VisibleOnScreenEnabler2D as VisibleOnScreenEnabler2D).rect = rect


## Block the player's light with the same shape that blocks the player (see PlayerLight)
func _add_light_occluder() -> void:
	light_occluder = LightOccluder2D.new()
	light_occluder.occluder = OccluderPolygon2D.new()
	light_occluder.occluder.polygon = _get_shape_outline(floor_collision.shape)
	light_occluder.transform = floor_collision.transform
	add_child(light_occluder)
	collision_layer |= LAYER_LIGHT_BLOCKERS
	add_to_group(LIGHT_BLOCKERS_GROUP)
	animated_sprite_2d.light_mask = PlayerLight.MASK_BLOCKERS


## How much of the player's light reaches this, from 0 to 1. Only for things that block light themselves: their
## sprites ignore shadows, or they'd be blacked out by their own, so PlayerLight works out whether they're behind
## something else.
func set_light_exposure(exposure: float) -> void:
	animated_sprite_2d.light_mask = PlayerLight.MASK_BLOCKERS if exposure > 0.0 else 0
	SpriteEffects.set_parameter(animated_sprite_2d, SpriteEffects.EXPOSURE, exposure if exposure > 0.0 else 1.0)


## Approximate a collision shape as a polygon
static func _get_shape_outline(shape: Shape2D) -> PackedVector2Array:
	var half: Vector2 = shape.get_rect().size / 2.0
	var radius: float = 0.0 # of the corners
	if shape is CapsuleShape2D:
		radius = (shape as CapsuleShape2D).radius
	elif shape is CircleShape2D:
		radius = (shape as CircleShape2D).radius
	var points := PackedVector2Array()
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		if radius == 0.0:
			points.append(corner * half)
			continue
		var center: Vector2 = corner * (half - Vector2(radius, radius))
		for i in 4:
			points.append(center + Vector2(radius, 0).rotated(corner.angle() - PI / 4 + i * PI / 6))
	return points


## Make this a transition object if the level gave it a level_transition; level transitions are defined
## per level (LevelStats.transitions), so without one this object has nothing to do when interacted with.
## Called on the per-instance copy of the stats, before they're applied.
func _apply_level_transition() -> void:
	if not level_transition:
		if stats.interact_behavior == EntityStats.INTERACT_BEHAVIOR.TRIGGER_LEVEL_TRANSITION:
			stats.interactible = false
		return
	stats.interactible = true
	stats.interact_behavior = EntityStats.INTERACT_BEHAVIOR.TRIGGER_LEVEL_TRANSITION
	if not stats.interaction_area:
		var shape := CircleShape2D.new()
		shape.radius = maxf(stats.size_in_tiles.x, stats.size_in_tiles.y) * 8.0 + 12.0
		stats.interaction_area = shape


## Skip straight to the end state of the one-time interaction (see restore_interacted)
func _restore_interacted_state() -> void:
	interact_loot_table_triggered = true
	if stats.interact_behavior == EntityStats.INTERACT_BEHAVIOR.DROP_LOOT and is_instance_valid(interaction_area):
		interaction_area.queue_free()
	if animated_sprite_2d.sprite_frames.has_animation("interact_done"):
		animated_sprite_2d.play("interact_done")


## Turn the melee attack area on/off (no-op if this entity has no melee attack).
## follow_up: this is a later hit of the same swing, so it ignores the player's invincibility.
func set_melee_hurtbox_active(active: bool, follow_up: bool = false) -> void:
	if is_instance_valid(melee_hurtbox_collision) and not melee_hurtbox.is_queued_for_deletion():
		melee_hurtbox.ignores_invincibility = follow_up
		melee_hurtbox_collision.set_deferred("disabled", not active)


## Face the sprite the opposite way from how it was set up in the editor (or back again).
## The x offsets of the sprite (stats.sprite_frames_position) and the melee area are reflected about
## the entity's origin, so a character drawn off-center in its frames stays in place when it turns.
func set_sprite_mirrored(mirrored: bool) -> void:
	sprite_mirrored = mirrored
	if not is_instance_valid(animated_sprite_2d):
		return
	var default_facing_left: bool = entity_animation.default_facing_left if is_instance_valid(entity_animation) else false
	animated_sprite_2d.flip_h = mirrored != default_facing_left
	if stats:
		var x: float = stats.sprite_frames_position.x
		animated_sprite_2d.position.x = -x if mirrored else x
	set_melee_hurtbox_mirrored(mirrored)


## Mirror the melee attack area horizontally (it's drawn for the unflipped sprite)
func set_melee_hurtbox_mirrored(mirrored: bool) -> void:
	if is_instance_valid(melee_hurtbox_collision):
		melee_hurtbox_collision.position = _melee_area_offset(mirrored)


## Whether the melee area must be mirrored to face a point (it's drawn for the unflipped sprite)
func melee_mirrored_toward(target: Vector2) -> bool:
	var default_facing_left: bool = entity_animation.default_facing_left if is_instance_valid(entity_animation) else false
	return (target.x < global_position.x) != default_facing_left


## Whether the melee area (facing the target) would cover the target shape from where this entity is now
func melee_area_overlaps(target: CollisionShape2D) -> bool:
	if not stats.melee_attack_area or not is_instance_valid(target) or not target.shape:
		return false
	var mirrored: bool = melee_mirrored_toward(target.global_position)
	var area_xform := Transform2D(0.0, global_position + _melee_area_offset(mirrored))
	return stats.melee_attack_area.collide(area_xform, target.shape, target.global_transform)


## Where this entity could stand so its melee area is centered on a target point:
## [spot to attack it unmirrored, spot to attack it mirrored] (e.g. one on each side of the player)
func get_melee_attack_spots(target: Vector2) -> Array[Vector2]:
	return [target - _melee_area_offset(false), target - _melee_area_offset(true)]


func _melee_area_offset(mirrored: bool) -> Vector2:
	var pos: Vector2 = stats.melee_attack_area_position
	return Vector2(-pos.x if mirrored else pos.x, pos.y)


## Make this entity aggressive to the player, unless it is too far away from the originally damaged aggressor
func enable_aggro(aggressor_position: Vector2) -> void:
	if aggro or global_position.distance_to(aggressor_position) > stats.aggro_radius:
		return
	aggro = true
	stats.do_contact_damage = true
	stats.player_response = EntityStats.PLAYER_RESPONSE.CHASE
	health_bar_color = HealthBar.DEFAULT_COLOR
	if is_instance_valid(hurtbox):
		hurtbox.disabled = false
	stats.follow_radius = 0.0
	stats.chase_radius = DevSettings.current.provoked_chase_radius_mult * stats.aggro_radius
	stats.detection_radius = stats.aggro_radius
	if entity_sounds:
		entity_sounds.play_aggro()


func _on_health_changed(new_health: float) -> void:
	if is_instance_valid(health_bar) or new_health >= health.max_health:
		return
	health_bar = HEALTH_BAR_SCENE.instantiate()
	health_bar.health = health
	health_bar.color = health_bar_color
	health_bar.max_health = health.max_health
	add_child(health_bar)
	health_bar.on_health_changed(new_health)


## Called by Hitbox when damaged
func on_damaged(_attack: Attack) -> void:
	if stats.trigger_aggro_group != "None":
		get_tree().call_group(stats.trigger_aggro_group, "enable_aggro", global_position)
	elif stats.aggro_on_hit and (not stats.do_contact_damage or stats.player_response == EntityStats.PLAYER_RESPONSE.IGNORE):
		enable_aggro(global_position)

	if stats.interact_behavior in [
		EntityStats.INTERACT_BEHAVIOR.NONE,
		EntityStats.INTERACT_BEHAVIOR.DROP_LOOT,
		EntityStats.INTERACT_BEHAVIOR.DROP_LOOT_AND_DISAPPEAR,
	]:
		_play_interact_anim()


## Called by Health when hp reaches 0, OR on interact if set to disappear after interaction
func on_death() -> void:
	if not alive:
		return
	alive = false
	SoundManager.play_at(stats.death_sound, global_position, SoundManager.GROUP_ENTITY)
	if is_instance_valid(hurtbox):
		hurtbox.disabled = true
	set_melee_hurtbox_active(false)
	if is_instance_valid(hitbox):
		hitbox.set_deferred("disabled", true)
	if is_instance_valid(hitbox_collision):
		hitbox_collision.set_deferred("disabled", true)
	if is_instance_valid(floor_collision):
		floor_collision.set_deferred("disabled", true)
	if light_occluder:
		light_occluder.queue_free()
		light_occluder = null
		remove_from_group(LIGHT_BLOCKERS_GROUP)
	if is_instance_valid(interaction_area):
		interaction_area.queue_free()
	if world_grid and grid_size != Vector2i.ZERO:
		world_grid.free_area(grid_cell, grid_size)
		grid_size = Vector2i.ZERO
	if stats.death_loot_table:
		stats.death_loot_table.roll_and_spawn_loot(global_position, Level.get_object_parent(get_tree()))
	if animated_sprite_2d and animated_sprite_2d.sprite_frames.has_animation("death"):
		animated_sprite_2d.speed_scale = 1.0
		animated_sprite_2d.offset += death_anim_offset
		animated_sprite_2d.play("death")
		await animated_sprite_2d.animation_finished
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_OUT)
	tween.tween_callback(queue_free)
	tween.play()
	if not is_inside_tree():
		return


## Trigger a one-time drop from the interact_loot_table (if exists)
func _trigger_interact_loot_table() -> void:
	if stats.interact_loot_table and not interact_loot_table_triggered:
		interact_loot_table_triggered = true
		stats.interact_loot_table.roll_and_spawn_loot(global_position, Level.get_object_parent(get_tree()))


## Play "interact" animation, wait for it to finish, and play "interact_done" if present
func _play_interact_anim() -> void:
	if animated_sprite_2d.animation == "interact_done":
		return
	if is_instance_valid(interaction_area):
		interaction_area.queue_free()
	elif stats.interactible:
		return
	_trigger_interact_loot_table()
	if animated_sprite_2d and animated_sprite_2d.sprite_frames.has_animation("interact"):
		animated_sprite_2d.play("interact")
		if (animated_sprite_2d.sprite_frames.get_animation_loop("interact")):
			Console.print_warning("%s 'interact' animation has looping enabled; not waiting for it" % stats.log_key)
		else:
			await animated_sprite_2d.animation_finished
		if animated_sprite_2d.sprite_frames.has_animation("interact_done"):
			animated_sprite_2d.play("interact_done")
	return


## Callback for interaction by player
func _on_interact() -> void:
	SoundManager.play_at(stats.interact_sound, global_position)
	match stats.interact_behavior:
		EntityStats.INTERACT_BEHAVIOR.OPEN_CRAFTING_MENU:
			var player_hud: PlayerHUD = get_tree().get_first_node_in_group("player_hud")
			player_hud.toggle_crafting_menu(true)
		EntityStats.INTERACT_BEHAVIOR.TRIGGER_LEVEL_TRANSITION:
			var main_game: MainGame = get_tree().get_first_node_in_group(MainGame.GROUP)
			await main_game.use_transition(level_transition)
		EntityStats.INTERACT_BEHAVIOR.DROP_LOOT:
			_trigger_interact_loot_table()
			await _play_interact_anim()
		EntityStats.INTERACT_BEHAVIOR.DROP_LOOT_AND_DISAPPEAR:
			_trigger_interact_loot_table()
			await _play_interact_anim()
			on_death()
			#queue_free()  # TODO ?
		EntityStats.INTERACT_BEHAVIOR.TALK:
			if is_instance_valid(state_machine) and state_machine.current_state and not talking:
				state_machine.current_state.on_interact()
		_:
			assert(false, "Unhandled interact_behavior: " + str(stats.interact_behavior))
