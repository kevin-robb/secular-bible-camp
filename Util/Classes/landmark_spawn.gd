class_name LandmarkSpawn
extends Resource
## A one-off object placed in a level (an entry in LevelStats.landmarks), e.g. the well or the boat.
## For objects that belong in every region of a biome (e.g. the chicken coop), use BiomeStats.landmarks.

enum Location {
	LAND, ## A free spot on land, preferably in one of `biomes`
	SHORELINE, ## In the water next to the shore, with a path tile leading to it (e.g. the boat)
}

@export var object: Registry.EntityID = Registry.EntityID.WELL
@export var location: Location = Location.LAND
## For LAND: biomes to place it in if possible (empty = anywhere)
@export var biomes: Array[BiomeStats] = []
## How many to place
@export_range(1, 10, 1, "or_greater") var count: int = 1
## Chance of placing each one
@export_range(0.0, 1.0, 0.01) var chance: float = 1.0
## For LAND: free tiles to keep around it
@export_range(0, 5, 1) var margin: int = 1
