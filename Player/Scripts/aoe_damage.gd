extends Node2D
class_name AoEDamage

@export var area_radius := 25.0
@export var attack_damage := 0.1
@export var cooldown_time := 0.1
@export var knockback_value := 0.0
@export var lifetime := 5.0

## Area of effect will be randomly filled with these textures
@export var random_small_textures: Array[Texture2D]
@export var num_random_textures_to_add := 10

@onready var proc_timer: Timer = $ProcTimer
@onready var effect_area: Area2D = $EffectArea
@onready var effect_shape: CollisionShape2D = $EffectArea/CollisionShape2D

var current_lifetime := 0.0

func _ready() -> void:
	proc_timer.wait_time = cooldown_time
	proc_timer.timeout.connect(on_proc_timer)
	
	var circle_shape = effect_shape.shape as CircleShape2D
	circle_shape.radius = area_radius
	
	if random_small_textures and not random_small_textures.is_empty():
		fill_textures()

func _process(delta: float) -> void:
	current_lifetime += delta
	if current_lifetime >= lifetime:
		remove()

func on_proc_timer():
	var areas := effect_area.get_overlapping_areas()
	
	var attack := Attack.new()
	attack.damage = attack_damage
	attack.knockback = knockback_value
	
	for area in areas:
		if area is Hitbox:
			area.damage(attack)

func fill_textures() -> void:
	for n in range(num_random_textures_to_add):
		var sp: Sprite2D = Sprite2D.new()
		sp.texture = random_small_textures.pick_random()
		# position is relative to aoe center
		sp.global_position = randf() * 1.3 * area_radius * Vector2.RIGHT.rotated(randf_range(0.0, 2*PI))
		sp.scale = Vector2.ZERO
		add_child(sp)
		var tween: Tween = get_tree().create_tween()
		tween.tween_property(sp, "scale", Vector2.ONE, 0.8)
		tween.play()

func remove() -> void:
	var tween: Tween = get_tree().create_tween().set_parallel(true)
	for sp in self.get_children():
		if sp is Sprite2D:
			tween.tween_property(sp, "scale", Vector2.ZERO, 0.5)
	await tween.finished
	self.call_deferred("queue_free")
