class_name ItemDrop
extends Node2D

@export var randomize_color: bool = false
## Target node (e.g., the player) to move towards
var target: Node2D = null
## Speed used while being pulled into a target for collection.
## Negative init value adds a small bounce animation
var current_pickup_speed: float = -0.4

@onready var item_sprite: Sprite2D = $ItemSprite
@onready var detection_hitbox: Area2D = $DetectionHitbox
@onready var collection_hitbox: Area2D = $CollectionHitbox
@onready var count_label: Label = $CountLabel
@onready var overhead_label: Label = $OverheadLabel

## The particular item this is, as well as how many of it there are
var stack: ItemStack
## Whether to fling the item out from where it spawned; off for loot restored where it was left
var fling_on_spawn: bool = true
## Whether the player is picking this up right now
var is_being_collected: bool = false
## Speed vector of the item while being dropped by an enemy
var velocity: Vector2
## Tween to handle deceleration during drop
var velocity_tween: Tween


func _ready() -> void:
	if UpgradeManager.is_used_up(stack.item):
		queue_free() # e.g. left on the ground in this level, but since gotten elsewhere
		return
	add_to_group("loot")
	UpgradeManager.unique_item_acquired.connect(_on_unique_item_acquired)
	if stack.item.type == Item.TYPE.UPGRADE:
		# must be much closer to attract upgrades
		detection_hitbox.scale = Vector2(0.4, 0.4)
	detection_hitbox.body_entered.connect(on_body_entered_detection_range)
	collection_hitbox.body_entered.connect(on_body_entered_collection_range)
	update_display()
	if not fling_on_spawn:
		return
	# Fling the item out randomly from the spawn point
	var speed: float = randf_range(75, 100)
	velocity = Vector2.RIGHT.rotated(deg_to_rad(randf_range(0.0, 360.0))) * speed
	velocity_tween = create_tween()
	velocity_tween.tween_property(self, "velocity", Vector2.ZERO, 0.75)
	velocity_tween.set_trans(Tween.TRANS_BOUNCE)
	velocity_tween.set_ease(Tween.EASE_OUT)


## The player got a unique item somewhere else: remove any others of it lying around
func _on_unique_item_acquired(item: Item) -> void:
	if item == stack.item and not is_being_collected:
		queue_free()


func update_display() -> void:
	item_sprite.texture = stack.item.sprite
	match stack.item.type:
		Item.TYPE.UPGRADE:
			count_label.text = ""
			if stack.item.item_name != "":
				overhead_label.text = stack.item.item_name
			else:
				overhead_label.text = stack.item.upgrade_strategy.upgrade_text
		_: # collectible, any ammo
			count_label.text = str(stack.count) if stack.count != 1 else ""
			overhead_label.text = ""

	if randomize_color:
		item_sprite.modulate = Color(randf_range(0, 1), randf_range(0, 1), randf_range(0, 1))


func on_body_entered_detection_range(body: Node2D) -> void:
	if body is Player:
		# TODO check if inventory has room for any item in this drop.
		# if not, don't set the body. Would prevent flying to player just to not be collectable.
		target = body


func on_body_entered_collection_range(body: Node2D) -> void:
	if body is not Player:
		return
	is_being_collected = true
	match stack.item.type:
		Item.TYPE.AMMO:
			assert(stack.item.ammo_type != Item.AMMO_TYPE.NONE, "Item type set to AMMO, but you forgot to set the Ammo-Only AMMO_TYPE")
			body.acquire_ammo.emit(stack.item.ammo_type, stack.count)
			collect()
		Item.TYPE.COLLECTIBLE:
			stack = body.inventory.add_item(stack)
			if stack.is_empty():
				collect()
			else:
				update_display()
				# some items are left, which cannot be picked up.
				# so purge the target so it stops following the player
				target = null
				is_being_collected = false
		Item.TYPE.UPGRADE:
			# Add upgrade to player, and run collect() to play sound and free this instance
			UpgradeManager.acquire_upgrade(stack.item)
			collect()


func _physics_process(delta: float) -> void:
	global_position += velocity * delta
	if target != null:
		global_position = global_position.move_toward(target.global_position, current_pickup_speed)
		current_pickup_speed += 2 * delta


## Partially free this instance to prevent any more detection/collection,
## and play the collection audio, which will free the node on completion.
func collect() -> void:
	visible = false
	detection_hitbox.get_child(0).set_deferred("disabled", true)
	collection_hitbox.get_child(0).set_deferred("disabled", true)
	# NOTE: cannot queue_free until the sound has finished playing, or it will stop
	if stack.item.pickup_sound_key:
		await SoundManager.play_sound(stack.item.pickup_sound_key).finished

	self.call_deferred("queue_free")
