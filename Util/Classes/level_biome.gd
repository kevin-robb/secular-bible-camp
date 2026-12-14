class_name LevelBiome
extends Resource
## A biome a level can have, and how often (an entry in LevelStats.biomes).
## The level is divided into regions; each region gets one of the level's biomes at random, by weight.

@export var biome: BiomeStats
## How likely each region is to be this biome, relative to the level's other biomes
@export_range(0.0, 10.0, 0.05, "or_greater") var weight: float = 1.0
## Regions guaranteed to be this biome (if the level has enough regions)
@export_range(0, 10, 1, "or_greater") var min_regions: int = 0
## Most regions this biome can have; -1 = no limit (e.g. 1 for a biome that appears at most once)
@export_range(-1, 10, 1, "or_greater") var max_regions: int = -1
