## Health Component for enemies and player
class_name Health
extends Node

## Signal emitted when current health changes
signal health_changed(health: float)
## Signal emitted when max health changes
signal max_health_changed(max_health: float)
## Signal emitted when health reaches o
signal died()

## Signal that anyone can emit to start invincibility for given time (seconds)
signal set_invincible(inv_time: float)

## Reference to owner's Hitbox
@export var hitbox: Hitbox
## Reference to owner's AnimatedSprite2D
@export var animated_sprite_2d: AnimatedSprite2D

## Material used for flash effect shader (when taking damage). If AnimatedSprite2D.material is set, that takes priority
const FLASH_EFFECT_SHADER_MATERIAL: ShaderMaterial = preload("res://Objects/Shaders/flash_effect_shader_material.tres")

## Relative position for center of damage numbers to entity global position.
var damage_numbers_position: Vector2

## Sound to play when hurt (optional)
@export var hurt_sound: SoundEffect

## Invincibility time (sec) after taking any damage (for the player: see DevSettings)
@export var invincibility_time: float = 0.0
var invincible: bool = false
var inv_timer: Timer

@export var max_health: float = 10.0:
	set(val):
		max_health = val
		max_health_changed.emit(max_health)
		#health = max_health
@onready var health: float = max_health:
	set(val):
		health = val
		health_changed.emit(health)


func _ready() -> void:
	assert(animated_sprite_2d, "Must set animated_sprite_2d")
	if "material" in animated_sprite_2d and not animated_sprite_2d.material:
		animated_sprite_2d.material = FLASH_EFFECT_SHADER_MATERIAL.duplicate()
	damage_numbers_position = Vector2(0, -animated_sprite_2d.sprite_frames.get_frame_texture("idle", 0).get_height() * 0.4)

	if "stats" in owner:
		max_health = owner.stats.max_health
	if owner is Player:
		max_health = DevSettings.current.player_max_health

	health = max_health
	if hitbox:
		hitbox.damaged.connect(_on_hitbox_damaged)
	died.connect(owner.on_death)

	if "gain_hp_from_food" in owner:
		owner.gain_hp_from_food.connect(_on_health_gained)

	max_health_changed.emit(max_health)
	health_changed.emit(health)

	if owner is Player:
		# signal emitted from upgrade_manager.gd when max health is upgraded
		UpgradeManager.change_max_health.connect(on_max_health_change)

	# other nodes can emit a signal to start i-frames too
	set_invincible.connect(on_start_invincibility)
	inv_timer = Timer.new()
	inv_timer.one_shot = true
	inv_timer.timeout.connect(on_inv_timer_timeout)
	add_child(inv_timer)


## Triggered when gaining HP from eating food
func _on_health_gained(amount: int) -> void:
	if !owner.alive:
		return
	health += amount
	health = min(max_health, health)


## Triggered by Hitbox when it is damaged
func _on_hitbox_damaged(attack: Attack) -> void:
	if !owner.alive or (invincible and not attack.ignores_invincibility):
		return

	health -= attack.damage
	health = max(0, health)

	if damage_numbers_position:
		@warning_ignore("narrowing_conversion")
		DamageNumbers.display_number(attack.damage, owner.global_position + damage_numbers_position, attack.is_critical)

	if owner is Player:
		SoundManager.play(hurt_sound)
	else:
		SoundManager.play_at(hurt_sound, owner.global_position, SoundManager.GROUP_ENTITY)

	# Flash the sprite white using shader
	if "material" in animated_sprite_2d and animated_sprite_2d.material:
		var tween: Tween = get_tree().create_tween()
		# should start out at 0 (no white overlay)
		tween.tween_property(animated_sprite_2d.material, "shader_parameter/flashState", 1.0, 0.2).set_trans(Tween.TRANS_BACK)
		tween.tween_property(animated_sprite_2d.material, "shader_parameter/flashState", 0.0, 0.2).set_trans(Tween.TRANS_BACK)
		tween.play()

	if health <= 0:
		death()
	else:
		var inv_time: float = DevSettings.current.player_invincibility_time if owner is Player else invincibility_time
		if inv_time > 0:
			on_start_invincibility(inv_time)


func death() -> void:
	died.emit()
	if hitbox: # don't need to detect collisions anymore
		hitbox.set_deferred("disabled", true)
	if animated_sprite_2d and animated_sprite_2d.sprite_frames.has_animation("death"):
		animated_sprite_2d.play("death")


## Enter invincible state
func on_start_invincibility(inv_time: float) -> void:
	if invincible: # i-frames are already active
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
func on_inv_timer_timeout() -> void:
	invincible = false
	if hitbox:
		hitbox.set_deferred("disabled", false)


## Use negative input to lower max health, positive input to increase it
func on_max_health_change(max_health_increase: float) -> void:
	max_health += max_health_increase
	if max_health_increase > 0:
		health += max_health_increase # only ever increase current health
	if max_health <= 0:
		death()
	# bring current health down to max health if it's lower
	health = min(health, max_health)
