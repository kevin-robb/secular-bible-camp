class_name Bullet
extends CharacterBody2D

@export var hurtbox : Hurtbox

var stats : WeaponStats

var current_lifetime := 0.0
var current_pierce_count := 0
var current_speed := 0.0

@onready var sprite: Sprite2D = $Sprite2D

func _ready():
	current_speed = stats.speed
	if hurtbox:
		hurtbox.hit_enemy.connect(on_enemy_hit)
	if not stats.has_physics_collision:
		$"Floor Collision".call_deferred("queue_free")

func _process(delta: float) -> void:
	current_lifetime += delta
	if current_lifetime >= stats.lifetime:
		queue_free()
	var lifetime_ratio = (current_lifetime / stats.lifetime)
	sprite.modulate.a = 1 - lifetime_ratio**3

func _physics_process(delta: float) -> void:
	var direction = Vector2.RIGHT.rotated(rotation + stats.rotation_speed * current_lifetime)
	sprite.rotation = stats.rotation_speed * current_lifetime + PI/2
	# apply deceleration via damping
	var flat_dampen = stats.dampening*delta
	var scaled_dampen = stats.dampening_ratio * current_speed
	if flat_dampen > scaled_dampen:
		scaled_dampen = flat_dampen
	current_speed = move_toward(current_speed, 0, scaled_dampen)
	# update bullet velocity vector
	velocity = direction * current_speed * delta
	# die on physics collision
	var collision := move_and_collide(velocity)
	if stats.has_physics_collision and collision:
		queue_free()
	# die on stopping
	if stats.speed <= 0 or current_speed <= 0:
		queue_free()

## Callback from bullet's hurtbox when hitting an enemy
func on_enemy_hit():
	current_pierce_count += 1
	HitPause.slow_down_timer(0.75, 0.05)
	# die on reaching max targets pierced
	if current_pierce_count >= stats.max_pierce:
		queue_free()
