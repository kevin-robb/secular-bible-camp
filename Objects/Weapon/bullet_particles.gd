extends GPUParticles2D

var target: Node2D
var aoe_stats: AoEStats

const AOE_DAMAGE = preload("res://Objects/Weapon/aoe_damage.tscn")

var last_aoe_spawn_pos: Vector2


func _ready() -> void:
	z_index = 2 # in between other things, depending on how far down the screen it is
	# Here, we reparent the node to the level (not the bullet) but store the parent as our follow target
	# We do this because if the parent gets freed, all of the particles disappear immediately.
	target = get_parent()
	finished.connect(on_finished)
	call_deferred("reparent", Level.get_object_parent(get_tree()))


func spawn_aoe_damage() -> void:
	if not aoe_stats:
		return
	# don't spawn AOE zones too close together
	# TODO how to enforce this between bullets too?
	if last_aoe_spawn_pos and last_aoe_spawn_pos.distance_to(global_position) < aoe_stats.area_radius:
		return
	var aoe: AoEDamage = AOE_DAMAGE.instantiate()
	aoe.stats = aoe_stats
	aoe.global_position = global_position
	last_aoe_spawn_pos = aoe.global_position
	Level.get_object_parent(get_tree()).add_child(aoe)


func _physics_process(_delta: float) -> void:
	if target && is_instance_valid(target):
		global_position = target.global_position
		spawn_aoe_damage()
	else:
		emitting = false


# Finished is called when all particles have disappeared
func on_finished() -> void:
	queue_free()
