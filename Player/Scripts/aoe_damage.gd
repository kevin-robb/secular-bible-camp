extends Node2D

class_name AoEDamage

@export var stats: AoEStats

@onready var proc_timer: Timer = $ProcTimer
@onready var effect_area: Area2D = $EffectArea
@onready var effect_shape: CollisionShape2D = $EffectArea/CollisionShape2D

var current_lifetime: float = 0.0


func _ready() -> void:
	# Set layers based on who this will damage
	effect_area.collision_mask = 0 # clear to 0
	if stats.hurt_enemies:
		effect_area.collision_mask += 4 # bit 2, value 4 = ENEMY
	if stats.hurt_player:
		effect_area.collision_mask += 1 # bit 0, value 1 = PLAYER

	global_position = global_position.round() # see Entity.snap_to_pixel
	proc_timer.wait_time = stats.cooldown_time
	proc_timer.timeout.connect(on_proc_timer)

	var circle_shape: CircleShape2D = effect_shape.shape as CircleShape2D
	circle_shape.radius = stats.area_radius

	if stats.random_small_textures and not stats.random_small_textures.is_empty():
		fill_textures()


func _process(delta: float) -> void:
	current_lifetime += delta
	if current_lifetime >= stats.lifetime:
		remove()


func on_proc_timer() -> void:
	var areas: Array = effect_area.get_overlapping_areas()

	var attack: Attack = Attack.new(stats)

	for area: Area2D in areas:
		if area is Hitbox:
			area.damage(attack)


func fill_textures() -> void:
	for n: int in range(stats.num_random_textures_to_add):
		var sp: Sprite2D = Sprite2D.new()
		sp.texture = stats.random_small_textures.pick_random()
		# position is relative to aoe center
		sp.position = (randf() * 1.3 * stats.area_radius * Vector2.RIGHT.rotated(randf_range(0.0, 2 * PI))).round()
		sp.scale = Vector2.ZERO
		add_child(sp)
		var tween: Tween = get_tree().create_tween()
		tween.tween_property(sp, "scale", Vector2.ONE, 0.8)
		tween.play()


func remove() -> void:
	var tween: Tween = get_tree().create_tween().set_parallel(true)
	for sp: Node in self.get_children():
		if sp is Sprite2D:
			tween.tween_property(sp, "scale", Vector2.ZERO, 0.5)
	await tween.finished
	self.call_deferred("queue_free")
