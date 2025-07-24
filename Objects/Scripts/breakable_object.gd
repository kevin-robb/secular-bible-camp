extends StaticBody2D
class_name BreakableObject

signal damaged(attack: Attack)

## Whether the object can be broken by player's attacks
@export var breakable: bool = true
## Whether the object can be interacted with by the player
@export var interactible: bool = false
## Loot to drop when broken / interacted with
@export var loot_table: LootTable
## Health of object (if breakable)
@export var max_health: float = 10.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var health: Health = $Health

var alive := true

var item_drop : PackedScene = preload("res://Objects/Scenes/item_drop.tscn")

# TODO change sprite2d to animatedsprite2d.
# see enemy_animation.gd.
# should require 'idle' animation (which may be just 1 frame if there's not actually an animation)
# then optional 'death' animation, if interactable then other special animations.
# this is leading up to supporting chest-opening animation


func _ready():
	randomize()
	if breakable:
		health.max_health = max_health
		# for some reason the hitboxes started being disabled by default, so this fixes them
		$Hitbox/CollisionShape2D.disabled = false
		$HealthBar.self_modulate = Color(0.0, 1.0, 0.0)  # make the health bar green if friendly
	else:
		## Not breakable, don't need some components
		$Hitbox.queue_free()
		$Health.queue_free()
		$HealthBar.queue_free()

	if interactible:
		$InteractionArea.interact = Callable(self, "_on_interact")
	else:
		$InteractionArea.queue_free()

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

func _on_interact() -> void:
	print("Interacted!!!")
	#DialogManager.start_dialog(global_position, lines, speech_sound)
	#sprite.flip_h = interaction_area.get_overlapping_bodies()[0].global_position.x < global_position.x
	#await DialogManager.dialog_finished  # wait here for dialog to finish before re-enabling InteractionManager
