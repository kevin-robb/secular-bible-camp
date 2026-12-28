class_name Weapon
extends Node2D

const BULLET_SCENE: PackedScene = preload("res://Objects/Weapon/bullet.tscn")
const MELEE_WEAPON_AREA_SCENE: PackedScene = preload("res://Objects/Weapon/melee_weapon_area.tscn")
## Close enough to the end of the cooldown to ignore, so rounding errors don't add a whole tick [s]
const COOLDOWN_TOLERANCE: float = 0.0001

## Stats for this weapon
var stats: WeaponStats
## Whether the weapon has a (non-negligible) cooldown. Used to skip stopping/starting animation if there is no cooldown
var has_cooldown: bool
## Time until the weapon can be used again [s]; negative if it could have been already, earlier in this tick
var cooldown_left: float = 0.0
## Reference to the Player
@onready var player: Player = get_tree().get_first_node_in_group("player")
## Reference to the weapon manager, so we can check ammo amounts
@onready var weapon_manager: WeaponManager


@warning_ignore("shadowed_variable")
func _init(stats: WeaponStats) -> void:
	self.stats = stats
	self.has_cooldown = stats.firing_cooldown > 0.01


func _ready() -> void:
	assert(stats)
	weapon_manager = player.find_children("*", "WeaponManager") as Array[WeaponManager][0]
	assert(weapon_manager)


# func _input(event: InputEvent) -> void:  # does not allow holding the button
func _physics_process(delta: float) -> void:
	if cooldown_left > 0.0:
		cooldown_left -= delta
		if cooldown_left <= COOLDOWN_TOLERANCE and has_cooldown:
			# For a weapon with non-negligible cooldown, prevent telling other classes we're
			# using an action when we press the button before it's off cooldown.
			player.using_action = false
	if DisplayManager.console_is_open:
		return
	if !player.alive: # || player.crafting:
		return
	# Check fire from any input scheme
	# var fire_mouse = event.is_action_pressed("primary_fire_to_mouse_cursor")
	# var fire_non_mouse = event.is_action_pressed("primary_fire_non_mouse")
	var fire_mouse: bool = Input.is_action_pressed("primary_fire_to_mouse_cursor")
	var fire_non_mouse: bool = Input.is_action_pressed("primary_fire_non_mouse")
	player.fire_button_held = fire_mouse or fire_non_mouse

	# For a weapon with negligible cooldown time, constantly advertise when the action is pressed.
	if !has_cooldown:
		player.using_action = player.fire_button_held

	# If the cooldown ended partway through this tick (or several times), make up for the rest of it,
	# so the firing rate doesn't depend on the tick rate.
	# If weapon has non-infinite-ammo, deduct one; action is skipped if no ammo left
	while player.fire_button_held and cooldown_left <= COOLDOWN_TOLERANCE and weapon_manager.spend_ammo(stats.ammo_type):
		cooldown_left += stats.firing_cooldown
		_fire(fire_mouse)
	# no making up for time that wasn't spent firing
	cooldown_left = maxf(cooldown_left, 0.0)


func _fire(fire_mouse: bool) -> void:
	# For a weapon with non-negligible cooldown, prevent telling other classes we're
	# using an action when we press the button before it's off cooldown.
	if has_cooldown:
		player.using_action = true

	if stats.type == WeaponStats.WEAPON_TYPE.FOOD:
		assert(stats.hp_recovered > 0, "Missing hp_recovered of FOOD weapon: " + stats.display_name)
		player.gain_hp_from_food.emit(stats.hp_recovered)
	else:
		# Spawn a bullet and give it a rotation based on the angle between the firing position and the cursor's position.
		# The bullet will use this rotation to decide its direction.
		var angle_to_cursor: float = player.get_aim_angle(fire_mouse)
		# Apply angular innacuracy of weapon
		angle_to_cursor += deg_to_rad(randf_range(-stats.inaccuracy, stats.inaccuracy))

		@warning_ignore("untyped_declaration")
		var spawned_bullet # might not actually be a bullet
		match stats.type:
			WeaponStats.WEAPON_TYPE.GUN:
				spawned_bullet = BULLET_SCENE.instantiate()
			WeaponStats.WEAPON_TYPE.MELEE:
				spawned_bullet = MELEE_WEAPON_AREA_SCENE.instantiate()
			_:
				assert(false, "Unkown weapon type")

		# Assign attack information to bullet
		spawned_bullet.stats = stats.duplicate()
		# start at player; angle sprite & travel direction towards mouse
		spawned_bullet.global_position = player.global_position + Vector2(stats.spawn_dist_from_player, 0).rotated(angle_to_cursor)
		spawned_bullet.rotation = angle_to_cursor

		# Apply all built-in weapon effects to the spawned bullet/melee-area
		for strategy: BaseBulletStrategy in stats.starting_upgrades:
			strategy.apply_upgrade(spawned_bullet)

		if spawned_bullet is Bullet:
			# Apply all currently-held upgrades to the spawned bullet
			for strategy: BaseBulletStrategy in UpgradeManager.bullet_upgrades:
				strategy.apply_upgrade(spawned_bullet)

		Level.get_object_parent(get_tree()).add_child(spawned_bullet) # freed with the level

	if stats.sound_effect:
		SoundManager.play(stats.sound_effect)
	else:
		SoundManager.play_name(AudioRegistry.PLAYER_SHOOT)
	if stats.camera_shake_amount > 0.0:
		CameraShake.add_trauma(stats.camera_shake_amount)
