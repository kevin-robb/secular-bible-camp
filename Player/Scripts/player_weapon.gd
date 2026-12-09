class_name Weapon
extends Node2D

const BULLET_SCENE: PackedScene = preload("res://Objects/Weapon/bullet.tscn")
const MELEE_WEAPON_AREA_SCENE: PackedScene = preload("res://Objects/Weapon/melee_weapon_area.tscn")

## Stats for this weapon
var stats: WeaponStats
## Whether the weapon has a (non-negligible) cooldown. Used to skip stopping/starting animation if there is no cooldown
var has_cooldown: bool
## Whether the weapon cooldown is currently active
var is_cooldown: bool = false
## Timer for tracking the weapon's cooldown between uses
var cooldown_timer: Timer
## Last angle used for weapon attack direction
var last_attack_angle: float = 0.0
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
	cooldown_timer = Timer.new()
	cooldown_timer.name = "Cooldown Timer"
	cooldown_timer.wait_time = stats.firing_cooldown
	cooldown_timer.timeout.connect(on_cooldown_timer_finished)
	add_child(cooldown_timer)
	weapon_manager = player.find_children("*", "WeaponManager") as Array[WeaponManager][0]
	assert(weapon_manager)


# func _input(event: InputEvent) -> void:  # does not allow holding the button
func _physics_process(_delta: float) -> void:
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

	# If weapon has non-infinite-ammo, deduct one; action is skipped if no ammo left
	if player.fire_button_held && !is_cooldown && weapon_manager.spend_ammo(stats.ammo_type):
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
			var angle_to_cursor: float
			if fire_mouse:
				# For Mouse+Keyboard, cursor = mouse position
				angle_to_cursor = (get_global_mouse_position() - player.global_position).angle()
			elif fire_non_mouse:
				# For Controller, need to project direction based on Right-stick aiming
				# Ref: https://gamedevartisan.com/tutorials/godot-fundamentals/controller-support
				var aim_vec: Vector2 = Input.get_vector("weapon_aim_left", "weapon_aim_right", "weapon_aim_up", "weapon_aim_down")
				if aim_vec != Vector2.ZERO:
					angle_to_cursor = aim_vec.angle()
				else:
					# Pressed fire button without holding right stick; use direction of motion instead
					var move_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
					if move_vec != Vector2.ZERO:
						angle_to_cursor = move_vec.angle()
					else:
						# Pressed fire button without holding left or right stick; use last known direction
						angle_to_cursor = last_attack_angle
				# _:
				#	assert(false, "Unsupported input scheme")
			# Save the angle in case we need it next time
			last_attack_angle = angle_to_cursor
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

		is_cooldown = true
		cooldown_timer.wait_time = stats.firing_cooldown
		cooldown_timer.start()

		SoundManager.play_sound(stats.sound_effect)
		if stats.camera_shake_amount > 0.0:
			CameraShake.add_trauma(stats.camera_shake_amount)


func on_cooldown_timer_finished() -> void:
	is_cooldown = false
	# For a weapon with non-negligible cooldown, prevent telling other classes we're
	# using an action when we press the button before it's off cooldown.
	if has_cooldown:
		player.using_action = false
