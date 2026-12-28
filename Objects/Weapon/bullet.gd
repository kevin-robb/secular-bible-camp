class_name Bullet
# NOTE we use CharacterBody2D for Bullet's superclass to make use of inbuilt collision, velocity, and movement features
extends CharacterBody2D

@export var hurtbox: Hurtbox

## Stats for the weapon that shot this bullet
var stats: WeaponStats
## Individual stats for this bullet (selected randomly from WeaponStats.bullet_variants at ready-time)
var bullet_stats: BulletStats

var current_lifetime: float = 0.0
var current_pierce_count: float = 0
var current_speed: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
var overlay_color: Color # may be set by upgrades
## CCW radians to rotate the sprite so that "forwards" points to the right
var sprite_rotation_offset_rad: float = PI / 2


func _ready() -> void:
	assert(stats)
	current_speed = stats.speed
	if hurtbox:
		hurtbox.hit_enemy.connect(on_enemy_hit)
	if not stats.has_physics_collision:
		$"Floor Collision".call_deferred("queue_free")
	if overlay_color:
		sprite.self_modulate = overlay_color

	# Init bullet variant
	bullet_stats = stats.bullet_variants.pick_random()
	sprite.texture = bullet_stats.texture
	sprite_rotation_offset_rad = deg_to_rad(bullet_stats.sprite_rotation_offset)
	sprite.rotation = sprite_rotation_offset_rad
	# Apply extra damage from bullet variant to overall stats
	stats.damage += bullet_stats.extra_damage
	assert(stats.damage >= 0)


func _process(delta: float) -> void:
	current_lifetime += delta
	if current_lifetime >= stats.lifetime:
		remove()
	var lifetime_ratio: float = (current_lifetime / stats.lifetime)
	sprite.modulate.a = 1 - lifetime_ratio ** 3


func _physics_process(delta: float) -> void:
	var direction := Vector2.RIGHT.rotated(rotation + stats.spiral_speed * current_lifetime)
	sprite.rotation = stats.spiral_speed * current_lifetime + sprite_rotation_offset_rad
	# apply deceleration via damping (the ratio is per 1/240 s)
	var flat_dampen: float = stats.dampening * delta
	var scaled_dampen: float = (1.0 - pow(1.0 - stats.dampening_ratio, delta * 240.0)) * current_speed
	var previous_speed: float = current_speed
	current_speed = move_toward(current_speed, 0, maxf(flat_dampen, scaled_dampen))
	# update bullet velocity vector
	velocity = direction * (previous_speed + current_speed) / 2.0 * delta
	# die on physics collision
	var collision: KinematicCollision2D = move_and_collide(velocity)
	if stats.has_physics_collision and collision:
		remove()
	# die on stopping
	if stats.speed <= 0 or current_speed <= 10:
		remove()


## Callback from bullet's hurtbox when hitting an enemy
func on_enemy_hit(attack: Attack) -> void:
	current_pierce_count += 1
	HitPause.slow_down_timer(DevSettings.current.hit_pause_speed, DevSettings.current.hit_pause_time)
	# die on reaching max targets pierced
	if current_pierce_count >= stats.max_pierce or attack.weapon_breaks:
		remove()

## Signal emitted when the bullet has reached end of life and is about to be deleted
signal expired()


## Called when bullet should be freed, e.g., after collision, hit, lifespan timeout, etc
func remove() -> void:
	expired.emit()
	queue_free()
