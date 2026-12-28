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

@export_subgroup("Darkness")
## Pitch black, at all times of day, except for the light around the player
@export var darkness: bool = false
## Radius of the light around the player, before lanterns [px; a tile is 16]. Outside of darkness levels
## this only applies (at night) once the player has a lantern.
@export_range(0.0, 300.0, 1.0, "or_greater") var light_radius: float = 56.0
## Tone and brightness of the light around the player, until they get a lantern (which has its own color).
## White shows the world in its normal colors; darker is dimmer.
@export_color_no_alpha var light_color: Color = Color(0.62, 0.5, 0.36)
## How the player's lights fade out, from their center (left) to their edge (right). Only the alpha matters:
## opaque = fully lit, transparent = dark. There are soft and hard-edged ones in res://Resources/Lighting/;
## empty = the soft one.
@export var light_falloff: Gradient

@export_group("Audio")
## Music, ambience, and weather tracks that can play here. For each kind, a random one of those that fit the time
## of day and weather plays, and they fade into each other. Drop audio files onto this to add them.
@export var tracks: Array[LevelTrack] = []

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

@export_subgroup("Biomes")
## Biomes this level can have, and how often. The land is divided into regions (around randomly
## scattered centers), and each region gets one of these biomes.
@export var biomes: Array[LevelBiome] = []
## Biome of the region at the spawn point (the center of the level); empty = the first in biomes
@export var start_biome: BiomeStats
## Typical distance between region centers, in tiles (bigger = fewer, larger regions)
@export_range(4, 64, 1) var biome_region_size: int = 14
## How wavy the borders between regions are, in tiles (0 = straight-edged regions)
@export_range(0.0, 16.0, 0.5) var biome_edge_noise: float = 3.0

@export_subgroup("Spawns")
## Objects to place once *per level*, e.g. the well and the boat
## (*per-biome* ones are in BiomeStats.landmarks)
@export var landmarks: Array[LandmarkSpawn] = []
## Multiplier for every biome's enemy spawn chances (0 = no enemies)
@export_range(0.0, 5.0, 0.05, "or_greater") var enemy_spawn_multiplier: float = 1.0
## Density of decoration sprites (lily pads, ...) on free water cells
@export_range(0.0, 1.0, 0.01) var water_decoration_density: float = 0.08


## The transition for this kind of object (e.g. WELL) in this level, or null if it isn't one here
func get_transition(object: Registry.EntityID) -> LevelTransition:
	for t in transitions:
		if t and t.object == object:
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
