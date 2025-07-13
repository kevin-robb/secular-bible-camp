extends Node2D
class_name WeaponGun

var fire_button: String
var stats : WeaponStats

@onready var player : Player = get_tree().get_first_node_in_group("player")

var bullet_scene : PackedScene = preload("res://Objects/Scenes/bullet.tscn")
var shoot_sound : AudioStream = preload("res://Sound/hitHurt.wav")

var is_cooldown := false
var cooldown_timer : Timer

@warning_ignore("shadowed_variable")
func _init(stats: WeaponStats, fire_button:String = "primary_fire") -> void:
	self.stats = stats
	self.fire_button = fire_button


func _ready():
	cooldown_timer = Timer.new()
	cooldown_timer.name = "Cooldown Timer"
	cooldown_timer.wait_time = stats.firing_cooldown
	cooldown_timer.timeout.connect(on_cooldown_timer_finished)
	add_child(cooldown_timer)


func _physics_process(_delta: float) -> void:
	if !player.alive || player.crafting:
		return
	
	if Input.is_action_pressed(fire_button) && !is_cooldown:
		
		# Spawn a bullet and give it a rotation based on the angle between
		# the firing position and the cursor's position.
		# The bullet will use this rotation to decide its direction.
		var spawned_bullet : Bullet = bullet_scene.instantiate()
		var mouse_angle := (get_global_mouse_position() - player.global_position).angle() + deg_to_rad(randf_range(-stats.inaccuracy, stats.inaccuracy))
		
		# Assign attack information to bullet
		spawned_bullet.speed = stats.speed
		spawned_bullet.damage = stats.damage
		spawned_bullet.max_pierce = stats.max_pierce
		spawned_bullet.knockback_force = stats.knockback_force
		
		spawned_bullet.lifetime = stats.lifetime
		spawned_bullet.dampening = stats.dampening
		spawned_bullet.dampening_ratio = stats.dampening_ratio
		
		spawned_bullet.global_position = player.global_position + Vector2(15, 0).rotated(mouse_angle)
		spawned_bullet.rotation = mouse_angle
		
		##################################################
		# Strategy Relevant Code:
		# Here, we loop over all of the upgrades currently
		# on the player, and apply their upgrade to the
		# spawned bullet.
		##################################################
		for strategy in player.upgrades:
			strategy.apply_upgrade(spawned_bullet)
		
		get_tree().root.add_child(spawned_bullet)
		
		is_cooldown = true
		cooldown_timer.wait_time = stats.firing_cooldown
		cooldown_timer.start()
		
		SoundManager.play_sound_pitched(shoot_sound, 0.1, 0.1)
		
		CameraShake.add_trauma(stats.camera_shake_amount)


func on_cooldown_timer_finished():
	is_cooldown = false
