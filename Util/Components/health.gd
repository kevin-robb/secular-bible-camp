class_name Health
extends Node

##########################################
# Health Component for enemies and player
##########################################

signal health_changed(health: float)
signal max_health_changed(max_health: float)
signal died()

## Signal that anyone can emit to start invincibility for given time (seconds)
signal set_invincible(inv_time: float)

@export var hitbox : Hitbox
## Set ONLY ONE of animated sprite or animation player
@export var animated_sprite_2d: AnimatedSprite2D
@export var animation_player: AnimationPlayer

## Normal sprite2d which only needs to be set if no animated_sprite_2d,
## used for the flash effect shader.
@export var sprite: Sprite2D
var flash_shader_material: ShaderMaterial

## Relative position for center of damage numbers to entity global position.
var damage_numbers_position: Vector2

## Optional key for sound to play when hurt. See SoundManager.db for keys
@export var hurt_sound_key : String

## Invincibility time (sec) after taking any damage
@export var invincibility_time: float = 0.0
var invincible := false
var inv_timer : Timer

@export var max_health := 10.0 :
	set(val):
		max_health = val
		max_health_changed.emit(max_health)
		#health = max_health
@onready var health := max_health:
	set(val):
		health = val
		health_changed.emit(health)

func _ready():
	if animated_sprite_2d and "material" in animated_sprite_2d and animated_sprite_2d.material:
		flash_shader_material = animated_sprite_2d.material
		damage_numbers_position = Vector2(0, -animated_sprite_2d.sprite_frames.get_frame_texture("idle", 0).get_height() * 0.4)
	elif sprite and "material" in sprite and sprite.material:
		flash_shader_material = sprite.material
		damage_numbers_position = Vector2(0, -sprite.texture.get_height() * 0.4)
	
	health = max_health
	if hitbox:
		hitbox.damaged.connect(on_damaged)
		#hitbox.damaged.connect(owner.on_damaged)  # done in hitbox._ready()
	died.connect(owner.on_death)
	
	max_health_changed.emit(max_health)
	health_changed.emit(health)
	
	if "change_max_health" in owner:
		# signal emitted from player.gd when max health is upgraded
		owner.change_max_health.connect(on_max_health_change)
	
	# other nodes can emit a signal to start i-frames too
	set_invincible.connect(on_start_invincibility)
	#if invincibility_time > 0.0:
	inv_timer = Timer.new()
	inv_timer.one_shot = true
	inv_timer.wait_time = invincibility_time
	inv_timer.timeout.connect(on_inv_timer_timeout)
	add_child(inv_timer)

func on_damaged(attack: Attack):
	if !owner.alive or invincible:
		return
	
	health -= attack.damage
	health = max(0, health)
	
	if damage_numbers_position:
		@warning_ignore("narrowing_conversion")
		DamageNumbers.display_number(attack.damage, owner.global_position + damage_numbers_position, attack.is_critical)

	if hurt_sound_key:
		SoundManager.play_sound(hurt_sound_key)

	
	# Flash the sprite white using shader
	if flash_shader_material:
		var tween: Tween = get_tree().create_tween()
		# should start out at 0 (no white overlay)
		tween.tween_property(flash_shader_material, "shader_parameter/flashState", 1.0, 0.2).set_trans(Tween.TRANS_BACK)
		tween.tween_property(flash_shader_material, "shader_parameter/flashState", 0.0, 0.2).set_trans(Tween.TRANS_BACK)
		tween.play()

	if health <= 0:
		death()
	else:
		if invincibility_time > 0:
			#set_invincible.emit(invincibility_time)
			on_start_invincibility(invincibility_time)

func death():
	died.emit()
	if hitbox:  # don't need to detect collisions anymore
		hitbox.set_deferred("disabled", true)
	if animated_sprite_2d and animated_sprite_2d.sprite_frames.has_animation("death"):
		animated_sprite_2d.play("death")
	if animation_player:
		animation_player.play("death")

## Enter invincible state
func on_start_invincibility(inv_time: float) -> void:
	if invincible:  # i-frames are already active
		if inv_timer.time_left >= inv_time:
			# i-frames already in-progress are longer than the newly requested, so ignoring
			return
		# replace the current timer with the new (longer) time, without triggering end of i-frames
		inv_timer.timeout.disconnect(on_inv_timer_timeout)
		inv_timer.stop()
		inv_timer.timeout.connect(on_inv_timer_timeout)
	# setup the new i-frame duration and start it
	inv_timer.wait_time = inv_time
	inv_timer.start()
	invincible = true
	if hitbox:
		hitbox.set_deferred("disabled", true)

## Exit invincible state
func on_inv_timer_timeout():
	invincible = false
	if hitbox:
		hitbox.set_deferred("disabled", false)

## Use negative input to lower max health, positive input to increase it
func on_max_health_change(max_health_increase: float):
	max_health += max_health_increase
	if max_health_increase > 0:
		health += max_health_increase  # only ever increase current health
	if max_health <= 0:
		death()
