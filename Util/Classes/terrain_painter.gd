class_name TerrainPainter
extends RefCounted
## Fills cells of a TileMapLayer with a terrain, connecting them to each other like set_cells_terrain_connect() but much
## faster, which matters for a whole level. It looks up the tile for each cell by which of its neighbors have the terrain,
## so it needs a "Match Corners and Sides" terrain that has a tile for every combination (else it uses the slow way).

## Neighbors, as [offset, peering bit]
const SIDES: Array[Array] = [
	[Vector2i.RIGHT, TileSet.CELL_NEIGHBOR_RIGHT_SIDE],
	[Vector2i.DOWN, TileSet.CELL_NEIGHBOR_BOTTOM_SIDE],
	[Vector2i.LEFT, TileSet.CELL_NEIGHBOR_LEFT_SIDE],
	[Vector2i.UP, TileSet.CELL_NEIGHBOR_TOP_SIDE],
]
const CORNERS: Array[Array] = [
	[Vector2i(1, 1), TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER],
	[Vector2i(-1, 1), TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER],
	[Vector2i(-1, -1), TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER],
	[Vector2i(1, -1), TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER],
]


## A tile that can be used
class Tile:
	var source_id: int
	var atlas_coords: Vector2i
	var alternative: int
	var probability: float


## @param tile_seed Decides which tile is used where there are several that fit
static func paint(layer: TileMapLayer, cells: Array[Vector2i], terrain_set: int, terrain: int, tile_seed: int) -> void:
	if cells.is_empty():
		return
	var tiles: Dictionary[int, Array] = _get_tiles(layer.tile_set, terrain_set, terrain)
	var lookup: Dictionary[Vector2i, bool] = { }
	for cell in cells:
		lookup[cell] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = tile_seed
	for cell in cells:
		var mask: int = 0
		for side in SIDES:
			if lookup.has(cell + side[0]):
				mask |= 1 << side[1]
		for i in 4:
			# a corner only counts if both sides next to it do; CORNERS[i] is between SIDES[i] and the next one
			if (
					lookup.has(cell + CORNERS[i][0])
					and mask & (1 << SIDES[i][1]) and mask & (1 << SIDES[(i + 1) % 4][1])
			):
				mask |= 1 << CORNERS[i][1]
		if not tiles.has(mask):
			push_warning("%s has no tile for neighbors %d of terrain %d" % [layer.name, mask, terrain])
			layer.set_cells_terrain_connect(cells, terrain_set, terrain)
			return
		var tile: Tile = _pick(tiles[mask], rng)
		layer.set_cell(cell, tile.source_id, tile.atlas_coords, tile.alternative)


static func _pick(options: Array, rng: RandomNumberGenerator) -> Tile:
	if options.size() == 1:
		return options[0]
	var total: float = 0.0
	for tile: Tile in options:
		total += tile.probability
	var roll: float = rng.randf() * total
	for tile: Tile in options:
		roll -= tile.probability
		if roll < 0.0:
			return tile
	return options[0]


## The tiles of a terrain, by the peering bits that are set to it
static func _get_tiles(tile_set: TileSet, terrain_set: int, terrain: int) -> Dictionary[int, Array]:
	var tiles: Dictionary[int, Array] = { }
	for source_index in tile_set.get_source_count():
		var source_id: int = tile_set.get_source_id(source_index)
		var source := tile_set.get_source(source_id) as TileSetAtlasSource
		if not source:
			continue
		for tile_index in source.get_tiles_count():
			var coords: Vector2i = source.get_tile_id(tile_index)
			for alternative_index in source.get_alternative_tiles_count(coords):
				var alternative: int = source.get_alternative_tile_id(coords, alternative_index)
				var data: TileData = source.get_tile_data(coords, alternative)
				if data.terrain_set != terrain_set or data.terrain != terrain:
					continue
				var mask: int = 0
				for neighbor: Array in SIDES + CORNERS:
					if data.get_terrain_peering_bit(neighbor[1]) == terrain:
						mask |= 1 << neighbor[1]
				var tile := Tile.new()
				tile.source_id = source_id
				tile.atlas_coords = coords
				tile.alternative = alternative
				tile.probability = data.probability
				tiles.get_or_add(mask, []).append(tile)
	return tiles
