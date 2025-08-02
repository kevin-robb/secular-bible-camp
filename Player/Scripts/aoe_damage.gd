extends Node2D
class_name AoEDamage

@export var stats: AoEStats

@onready var proc_timer: Timer = $ProcTimer
@onready var effect_area: Area2D = $EffectArea
@onready var effect_shape: CollisionShape2D = $EffectArea/CollisionShape2D

var current_lifetime := 0.0

func _ready() -> void:
	proc_timer.wait_time = stats.cooldown_time
	proc_timer.timeout.connect(on_proc_timer)
	
	var circle_shape = effect_shape.shape as CircleShape2D
	circle_shape.radius = stats.area_radius
	
	if stats.random_small_textures and not stats.random_small_textures.is_empty():
		fill_textures()

func _process(delta: float) -> void:
	current_lifetime += delta
	if current_lifetime >= stats.lifetime:
		remove()

func on_proc_timer():
	var areas := effect_area.get_overlapping_areas()
	
	var attack := Attack.new()
	attack.damage = stats.attack_damage
	attack.knockback = stats.knockback_value
	
	for area in areas:
		if area is Hitbox:
			area.damage(attack)

func fill_textures() -> void:
	for n in range(stats.num_random_textures_to_add):
		var sp: Sprite2D = Sprite2D.new()
		sp.texture = stats.random_small_textures.pick_random()
		# position is relative to aoe center
		sp.global_position = randf() * 1.3 * stats.area_radius * Vector2.RIGHT.rotated(randf_range(0.0, 2*PI))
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
