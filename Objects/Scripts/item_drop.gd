class_name ItemDrop
extends Node2D

#@export var audio_collect: AudioStream = preload("res://Sound/collectgem.mp3")
@export var randomize_color := false
## Target node (e.g., the player) to move towards
var target: Node2D = null
## Current speed, which will increase over time. Negative init value adds a small bounce animation
var current_pickup_speed: float = -0.4

@onready var item_sprite: Sprite2D = $ItemSprite
@onready var detection_hitbox: Area2D = $DetectionHitbox
@onready var collection_hitbox: Area2D = $CollectionHitbox
@onready var count_label: Label = $CountLabel
@onready var audio_stream_player: AudioStreamPlayer = $AudioStreamPlayer

var stack : ItemStack
var velocity : Vector2

var velocity_tween : Tween


func _ready():
	add_to_group("loot")
	#audio_stream_player.volume_db = -10.0
	#audio_stream_player.stream = audio_collect
	audio_stream_player.finished.connect(on_audio_collect_finished)

	detection_hitbox.body_entered.connect(on_body_entered_detection_range)
	collection_hitbox.body_entered.connect(on_body_entered_collection_range)
	item_sprite.texture = stack.item.sprite
	if randomize_color:
		item_sprite.modulate = Color(randf_range(0,1), randf_range(0,1), randf_range(0,1))
	count_label.text = str(stack.count)
	
	var speed = randf_range(75, 100)
	velocity = Vector2.RIGHT.rotated(deg_to_rad(randf_range(0.0, 360.0))) * speed
	
	velocity_tween = create_tween()
	
	velocity_tween.tween_property(self, "velocity", Vector2.ZERO, 0.75)
	velocity_tween.set_trans(Tween.TRANS_BOUNCE)
	velocity_tween.set_ease(Tween.EASE_OUT)


func update_display():
	item_sprite.texture = stack.item.sprite
	count_label.text = str(stack.count)


func on_body_entered_detection_range(body: Node2D) -> void:
	if body is Player:
		# TODO check if inventory has room for any item in this drop.
		# if not, don't set the body. Would prevent flying to player just to not be collectable.
		target = body

func on_body_entered_collection_range(body: Node2D) -> void:
	if body is Player:
		stack = body.inventory.add_item(stack)
		if stack.is_empty():
			collect()
		else:
			update_display()
			# some items are left, which cannot be picked up. 
			# so purge the target so it stops following the player
			target = null


func _physics_process(delta: float) -> void:
	global_position += velocity * delta

	if target != null:
		global_position = global_position.move_toward(target.global_position, current_pickup_speed)
		current_pickup_speed += 2 * delta


## Partially free this instance to prevent any more detection/collection,
## and play the collection audio, which will free the node on completion.
func collect() -> void:
	audio_stream_player.play()
	visible = false
	detection_hitbox.get_child(0).set_deferred("disabled", true)
	collection_hitbox.get_child(0).set_deferred("disabled", true)
	# NOTE: cannot queue_free until the sound has finished playing, or it will stop

## When the collected sound finishes, delete this node
func on_audio_collect_finished() -> void:
	queue_free()
