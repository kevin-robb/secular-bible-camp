class_name BiomeStats
extends Resource
## A kind of area in a generated level (meadow, forest, rocky, ...):
## what ground it has, and which objects, enemies and decorations spawn in it.
## Biome resources live in res://Resources/Biomes/; a level picks the biomes it uses in its LevelStats.

## Player/dev-facing name; empty = from the file name ("chicken_zone.tres" -> "Chicken Zone")
@export var display_name: String = ""
## Color of this biome in the dev map image (console command "mapimage")
@export var map_color: Color = Color.MAGENTA

@export_group("Ground")
## Main ground material of the biome (GRASS, DARK_GRASS, SOIL or STONE)
@export var ground: WorldGrid.GroundMaterial = WorldGrid.GroundMaterial.GRASS
## Fraction of the biome covered by the main ground, in noisy patches (never in the ground_border strip,
## so a wide border can make it less)
@export_range(0.0, 1.0, 0.01) var ground_coverage: float = 1.0
## Ground for the rest of the biome (the uncovered patches and the border)
@export var secondary_ground: WorldGrid.GroundMaterial = WorldGrid.GroundMaterial.GRASS
## Width in tiles of the strip along the biome's edge (where it meets a different biome) that only
## gets the secondary ground, e.g. a rim of grass around a stony area
@export_range(0, 10, 1) var ground_border: int = 0

@export_group("Regions")
## Relative size of this biome's regions (1 = the level's biome_region_size; 0.5 = about half as wide)
@export_range(0.2, 3.0, 0.05) var region_size_scale: float = 1.0

@export_group("Spawns")
## Chance for each free land cell to get one of these objects (chances add up; the rest stays empty)
@export var objects: Dictionary[Registry.EntityID, float] = { }
## Chance for each free land cell to get one of these enemies (scaled by LevelStats.enemy_spawn_multiplier)
@export var enemies: Dictionary[Registry.EntityID, float] = { }
## Objects placed once *per instance of this biome*, at the middle (e.g. the chicken coop)
@export var landmarks: Array[Registry.EntityID] = []
## Fraction of free cells that get a decoration sprite (flowers, grass tufts; never on stone)
@export_range(0.0, 1.0, 0.01) var decoration_density: float = 0.0


@export_group("Audio")
## Tracks to play while the player is in this biome. For each kind (music, ambience, weather) that has any here for
## the current time and weather, they play instead of the level's.
@export var tracks: Array[LevelTrack] = []


func get_display_name() -> String:
	if display_name:
		return display_name
	return resource_path.get_file().get_basename().capitalize() if resource_path else "Biome"
