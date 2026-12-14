class_name LevelStats
extends Resource
## Everything that defines a level (overworld, caves, ...). Each level is one of these resources in
## res://Resources/Levels/; all generated levels share the generic scene below, so a new level only needs a new
## LevelStats .tres (no scene to copy).
##
## Levels are referenced by the path of their LevelStats (or just its file name, e.g. "caves").
## Only the active level's resources are loaded: MainGame loads a level's stats and scene when the
## player enters it, and frees them when they leave.

## Directory level resources live in; lets levels be referenced by short name (e.g. "overworld")
const LEVELS_DIR: String = "res://Resources/Levels/"
## Generic scene for procedurally generated levels
const GENERATED_LEVEL_SCENE: String = "res://Scenes/generated_level.tscn"

## Player-facing name (e.g. in "Go to Caves" prompts); empty = from the file name ("caves.tres" -> "Caves")
@export var display_name: String = ""
## Scene that builds this level. Its root must use a script extending Level.
## The default generic scene builds the level with WorldGeneration, using the settings below.
@export_file("*.tscn") var scene: String = GENERATED_LEVEL_SCENE

@export_group("Environment")
## Whether this level is outside: weather (rain) and the outdoor ambience (birds, crickets, rain sounds)
## only happen in outdoor levels
@export var outdoors: bool = true
## Always use the darkest (midnight) tint instead of following the time of day, e.g. underground
@export var always_night: bool = false

@export_group("Transitions")
## Objects that take the player somewhere when interacted with (e.g. the Well leads to the caves,
## the Boat resets the world). Objects with no entry here are not transitions in this level.
@export var transitions: Array[LevelTransition] = []

@export_group("World Generation")
## Half-extents of the natural island landmass, in tiles
@export var island_radius_tls: Vector2i = Vector2i(38, 30)
## Overall map size (rectangle of water around the island), in tiles;
## expected to be at least 4x the camera viewport size
@export var water_area_tls: Vector2i = Vector2i(160, 140)
## If not empty, every land cell gets one of these biomes (e.g. the caves only use ROCKY);
## empty = the natural mix of meadow, forest, rocky and clearing
@export var allowed_biomes: Array[WorldGrid.Biome] = []
## Object keys (see WorldGeneration.OBJECT_STATS_PATHS) never spawned as biome objects, e.g. "Tree" in the caves
@export var excluded_objects: Array[String] = []
## Whether to place the surface landmarks: chicken coop, picnic blanket, workbench, and boat
## (the well is always placed)
@export var spawn_surface_landmarks: bool = true
## Number of enemies to spawn on walkable land tiles
@export var num_enemies: int = 20
## Fraction of free land cells that get a decoration sprite (flowers, grass tufts)
@export_range(0.0, 1.0, 0.01) var land_decoration_density: float = 0.12
## Density of decoration sprites (lily pads, ...) on free water cells
@export_range(0.0, 1.0, 0.01) var water_decoration_density: float = 0.08


## The transition for objects with this key (e.g. "Well") in this level, or null if they aren't one
func get_transition(object_key: String) -> LevelTransition:
	for t in transitions:
		if t and t.object_key == object_key:
			return t
	return null


func get_display_name() -> String:
	if display_name:
		return display_name
	return resource_path.get_file().get_basename().capitalize()


## Resolve a level name ("caves"), path ("res://Resources/Levels/caves.tres") or uid ("uid://...")
## to the res:// path of its LevelStats, so each level has one key (e.g. for its saved state)
static func resolve_path(name_or_path: String) -> String:
	if name_or_path.begins_with("uid://"):
		var id: int = ResourceUID.text_to_id(name_or_path)
		return ResourceUID.get_id_path(id) if ResourceUID.has_id(id) else name_or_path
	if name_or_path.begins_with("res://"):
		return name_or_path
	return LEVELS_DIR + name_or_path.trim_suffix(".tres") + ".tres"


## Player-facing name of a level from its name/path. Loads its (small) LevelStats if needed.
static func get_display_name_of(name_or_path: String) -> String:
	var path: String = resolve_path(name_or_path)
	var stats := load(path) as LevelStats if ResourceLoader.exists(path) else null
	return stats.get_display_name() if stats else path.get_file().get_basename().capitalize()
