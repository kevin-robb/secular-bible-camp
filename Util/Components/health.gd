class_name Health
extends Node

##########################################
# Health Component for enemies and player
##########################################

signal health_changed(health: float)
signal max_health_changed(max_health: float)
signal died()

@export var hitbox : Hitbox
## Set ONLY ONE of animated sprite or animation player
@export var animated_sprite_2d: AnimatedSprite2D
@export var animation_player : AnimationPlayer
@export var hurt_sound : AudioStream

@export var invincibility_time: float = 0.0 #1.5
var invincible := false
var inv_timer : Timer

@export var max_health := 10.0 :
	set(val):
		max_health = val
		max_health_changed.emit(max_health)
		health = max_health
@onready var health := max_health:
	set(val):
		health = val
		health_changed.emit(health)

@onready var player_or_enemy_or_object : PhysicsBody2D = get_owner()

func _ready():
	health = max_health
	if hitbox:
		hitbox.damaged.connect(on_damaged)
	
	max_health_changed.emit(max_health)
	health_changed.emit(health)
	
	if invincibility_time > 0.0:
		inv_timer = Timer.new()
		inv_timer.wait_time = invincibility_time
		inv_timer.timeout.connect(on_inv_timer_timeout)
		add_child(inv_timer)


func on_damaged(attack: Attack):
	if !player_or_enemy_or_object.alive or invincible:
		return
	if player_or_enemy_or_object is BreakableObject:
		player_or_enemy_or_object.on_damaged(attack)
	
	health -= attack.damage
	health = max(0, health)

	if hurt_sound:
		SoundManager.play_sound(hurt_sound)

	if health <= 0:
		died.emit()
		if hitbox:  # don't need to detect collisions anymore
			hitbox.set_deferred("disabled", true)
		if animation_player:
			animation_player.play("death")
		if animated_sprite_2d:
			animated_sprite_2d.play("death")
		if player_or_enemy_or_object is BreakableObject:
			player_or_enemy_or_object.on_death()
	else:
		if inv_timer:
			inv_timer.start()
			invincible = true
			if hitbox:
				hitbox.set_deferred("disabled", true)


func on_inv_timer_timeout():
	invincible = false
	if hitbox:
		hitbox.set_deferred("disabled", false)
