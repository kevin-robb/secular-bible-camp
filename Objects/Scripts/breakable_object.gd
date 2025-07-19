extends StaticBody2D
class_name BreakableObject

signal damaged(attack: Attack)

@export var loot_table: LootTable
@export var max_health: float = 10.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var health: Health = $Health

var alive := true

var item_drop : PackedScene = preload("res://Objects/Scenes/item_drop.tscn")


func _ready():
	randomize()
	health.max_health = max_health
	# for some reason the hitboxes started being disabled by default, so this fixes them
	$Hitbox/CollisionShape2D.disabled = false
	$Hitbox.disabled = false
	$HealthBar.self_modulate = Color(0.0, 1.0, 0.0)  # make the health bar green if friendly


func on_damaged(attack: Attack) -> void:
	damaged.emit(attack)


func on_death() -> void:
	alive = false
	if loot_table:
		for stack: ItemStack in loot_table.roll_loot():
			var spawned_item : ItemDrop = item_drop.instantiate()
			spawned_item.stack = stack
			spawned_item.global_position = global_position
			get_tree().current_scene.add_child.call_deferred(spawned_item)
	# death animation
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.5).set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_OUT)
	tween.tween_callback(queue_free)  # free when done
	#tween.tween_callback(queue_free).set_delay(2)  # free after 2 seconds
	tween.play()
