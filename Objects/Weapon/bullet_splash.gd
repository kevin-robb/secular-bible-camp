extends CPUParticles2D

var target: Node2D

var aoe_stats: AoEStats

const AOE_DAMAGE: PackedScene = preload("res://Objects/Weapon/aoe_damage.tscn")


func _ready() -> void:
	z_index = 2 # in between other things, depending on how far down the screen it is
	# Here, we reparent the node to the level (not the bullet) but store the parent as our follow target
	# We do this because if the parent gets freed, all of the particles disappear immediately.
	target = get_parent()
	call_deferred("reparent", Level.get_object_parent(get_tree()))

	# this behavior doesn't do anything until the bullet dies, so wait until then
	one_shot = true
	emitting = false
	if "expired" in target:
		target.expired.connect(on_bullet_expired)


func spawn_aoe_damage() -> void:
	if not aoe_stats:
		return
	var aoe: AoEDamage = AOE_DAMAGE.instantiate()
	aoe.stats = aoe_stats
	aoe.global_position = global_position
	Level.get_object_parent(get_tree()).call_deferred("add_child", aoe)


## Called when bullet expires, so we can run one shot splash effect
func on_bullet_expired() -> void:
	global_position = target.global_position
	reset_physics_interpolation()
	spawn_aoe_damage()
	rotation = target.rotation
	emitting = true
	finished.connect(on_finished)


# Finished is called when all particles have disappeared
func on_finished() -> void:
	queue_free()
