class_name GeneratedLevel
extends Level
## Generic scene for levels built procedurally by its WorldGeneration child (the overworld island, the
## caves, ...). What makes each level different comes from its LevelStats (see res://Resources/Levels/).
## While the player is elsewhere, the level is freed; its seed and the player's changes
## (broken/emptied objects, loot left on the ground) are kept so it's rebuilt the way they left it.
## Enemies are re-spawned fresh each visit.

@onready var world_generation: WorldGeneration = $WorldGeneration


func _enter_tree() -> void:
	super()
	if not stats:
		stats = LevelStats.new() # e.g. scene run on its own: default settings
	# before the children's _ready (which generates the world)
	($WorldGeneration as WorldGeneration).level_stats = stats
	$CanvasModulate_DayNightCycle.always_night = stats.always_night
	$CanvasModulate_DayNightCycle.darkness = stats.darkness


func save_state() -> Dictionary:
	return world_generation.get_saved_state()


func restore_state(state: Dictionary) -> void:
	# called before _ready, so set it on the node directly (before it generates the world)
	($WorldGeneration as WorldGeneration).restore_saved_state(state)


## Arrive next to whatever leads to the level we came from (e.g. the well), else at the spawn clearing
func get_spawn_position(from_level: String) -> Vector2:
	return world_generation.get_arrival_position(from_level)


func get_biome_at(pos: Vector2) -> BiomeStats:
	var cell: Vector2i = world_generation.world_grid.world_to_cell(pos)
	return world_generation.get_biome_stats(cell) if world_generation.world_grid.is_in_bounds(cell) else null
