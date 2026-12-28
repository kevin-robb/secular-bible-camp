class_name WorldGrid
extends RefCounted
## Underlying 2D world grid tracking ground materials, object occupancy, pseudo-biomes,
## and AStarGrid2D walkability for entity pathfinding.

enum GroundMaterial {
	WATER = 0,
	GRASS = 1,
	DARK_GRASS = 2,
	SOIL = 3,
	STONE = 4,
	PATH = 5,
}

## Biomes are stored per cell as an index into the generating level's list of biomes
## (see WorldGeneration.get_biome_stats()); this one means no biome (water)
const NO_BIOME: int = 0

enum OccupancyType {
	FREE = 0,
	SOFT = 1, # Non-colliding objects/decor/spawn buffer; blocks object overlap, walkable for pathfinding
	SOLID = 2, # Colliding objects/fences; blocks both object spawning and pathfinding
}

var bounds: Rect2i
var tile_size: Vector2i
var _ground: PackedByteArray
var _biome: PackedByteArray
var _occupancy: PackedByteArray
var _astar: AStarGrid2D

## Cached lists of cells generated for quick sampling
var land_cells: Array[Vector2i] = []
var inland_cells: Array[Vector2i] = []
var shore_cells: Array[Vector2i] = [] # land next to water


func _init(p_bounds: Rect2i, p_tile_size: Vector2i = Vector2i(16, 16)) -> void:
	bounds = p_bounds
	tile_size = p_tile_size
	var total: int = bounds.size.x * bounds.size.y
	_ground = PackedByteArray()
	_ground.resize(total)
	_biome = PackedByteArray()
	_biome.resize(total)
	_occupancy = PackedByteArray()
	_occupancy.resize(total)

	_astar = AStarGrid2D.new()
	_astar.region = bounds
	_astar.cell_size = Vector2(tile_size)
	_astar.offset = Vector2(tile_size) * 0.5
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.update()
	reset()


## Reset all cells back to WATER / FREE and clear cached cell lists.
func reset() -> void:
	_ground.fill(GroundMaterial.WATER)
	_biome.fill(NO_BIOME)
	_occupancy.fill(OccupancyType.FREE)
	land_cells.clear()
	inland_cells.clear()
	shore_cells.clear()
	_astar.fill_solid_region(bounds, true)


func is_in_bounds(cell: Vector2i) -> bool:
	return bounds.has_point(cell)


func _cell_index(cell: Vector2i) -> int:
	return (cell.y - bounds.position.y) * bounds.size.x + (cell.x - bounds.position.x)


func get_ground(cell: Vector2i) -> GroundMaterial:
	if not is_in_bounds(cell):
		return GroundMaterial.WATER
	return _ground[_cell_index(cell)] as GroundMaterial


func set_ground(cell: Vector2i, material: GroundMaterial) -> void:
	if not is_in_bounds(cell):
		return
	_ground[_cell_index(cell)] = material
	_sync_astar_cell(cell)


## Biome index of a cell (NO_BIOME for water / out of bounds)
func get_biome(cell: Vector2i) -> int:
	if not is_in_bounds(cell):
		return NO_BIOME
	return _biome[_cell_index(cell)]


func set_biome(cell: Vector2i, biome: int) -> void:
	if not is_in_bounds(cell):
		return
	_biome[_cell_index(cell)] = biome


func get_occupancy(cell: Vector2i) -> OccupancyType:
	if not is_in_bounds(cell):
		return OccupancyType.SOLID
	return _occupancy[_cell_index(cell)] as OccupancyType


func is_land(cell: Vector2i) -> bool:
	return get_ground(cell) != GroundMaterial.WATER


func is_water(cell: Vector2i) -> bool:
	return get_ground(cell) == GroundMaterial.WATER


func is_walkable(cell: Vector2i) -> bool:
	return is_land(cell) and get_occupancy(cell) != OccupancyType.SOLID


func is_free(cell: Vector2i) -> bool:
	return is_in_bounds(cell) and get_occupancy(cell) == OccupancyType.FREE


func _sync_astar_cell(cell: Vector2i) -> void:
	if is_in_bounds(cell):
		_astar.set_point_solid(cell, not is_walkable(cell))


## Check if every cell in [top_left, top_left + size) is free and matches land requirement.
func can_place_area(top_left: Vector2i, size: Vector2i = Vector2i.ONE, require_land: bool = true, margin: int = 0) -> bool:
	for dy in range(-margin, size.y + margin):
		for dx in range(-margin, size.x + margin):
			var cell := Vector2i(top_left.x + dx, top_left.y + dy)
			if not is_in_bounds(cell):
				return false
			var in_footprint: bool = dx >= 0 and dx < size.x and dy >= 0 and dy < size.y
			if in_footprint:
				if require_land and not is_land(cell):
					return false
				if not require_land and not is_water(cell):
					return false
				if get_occupancy(cell) != OccupancyType.FREE:
					return false
			else:
				# Margin cells just need to not collide with solid objects
				if get_occupancy(cell) == OccupancyType.SOLID:
					return false
	return true


## Mark [top_left, top_left + size) with the given OccupancyType and sync AStarGrid2D.
func occupy_area(top_left: Vector2i, size: Vector2i = Vector2i.ONE, occ_type: OccupancyType = OccupancyType.SOLID) -> void:
	for dy in range(size.y):
		for dx in range(size.x):
			var cell := Vector2i(top_left.x + dx, top_left.y + dy)
			if not is_in_bounds(cell):
				continue
			# Never downgrade SOLID to SOFT if overlapping intentionally (e.g. basket on blanket)
			var existing := get_occupancy(cell)
			if existing == OccupancyType.SOLID and occ_type == OccupancyType.SOFT:
				continue
			_occupancy[_cell_index(cell)] = occ_type
			_sync_astar_cell(cell)


## Clear occupancy on [top_left, top_left + size) (e.g. when a destructible entity dies).
func free_area(top_left: Vector2i, size: Vector2i = Vector2i.ONE) -> void:
	for dy in range(size.y):
		for dx in range(size.x):
			var cell := Vector2i(top_left.x + dx, top_left.y + dy)
			if not is_in_bounds(cell):
				continue
			_occupancy[_cell_index(cell)] = OccupancyType.FREE
			_sync_astar_cell(cell)


## Find a random free land cell/rect. Returns bounds.position - Vector2i.ONE on failure.
func get_random_free_land_cell(size: Vector2i = Vector2i.ONE, rng: RandomNumberGenerator = null, preferred_biomes: Array[int] = [], margin: int = 0) -> Vector2i:
	if land_cells.is_empty():
		return bounds.position - Vector2i.ONE
	var candidates: Array[Vector2i] = land_cells
	if not preferred_biomes.is_empty():
		var filtered: Array[Vector2i] = []
		for c in land_cells:
			if get_biome(c) in preferred_biomes:
				filtered.append(c)
		if not filtered.is_empty():
			candidates = filtered

	var attempts: int = min(candidates.size(), 80)
	for _i in range(attempts):
		var idx: int = rng.randi_range(0, candidates.size() - 1) if rng else randi_range(0, candidates.size() - 1)
		var cell: Vector2i = candidates[idx]
		if can_place_area(cell, size, true, margin):
			return cell
	return bounds.position - Vector2i.ONE


func invalid_cell() -> Vector2i:
	return bounds.position - Vector2i.ONE


func world_to_cell(world_pos: Vector2) -> Vector2i:
	return Vector2i(floori(world_pos.x / float(tile_size.x)), floori(world_pos.y / float(tile_size.y)))


func cell_to_world_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * Vector2(tile_size)


func footprint_to_world_center(top_left: Vector2i, size: Vector2i) -> Vector2:
	return (Vector2(top_left) + Vector2(size) * 0.5) * Vector2(tile_size)


## Compute a world-space path from from_world to to_world using AStarGrid2D.
## Automatically snaps blocked start/end cells to nearest walkable neighbor.
func get_path_world(from_world: Vector2, to_world: Vector2) -> PackedVector2Array:
	var start_cell: Vector2i = _clamp_to_walkable(world_to_cell(from_world))
	var end_cell: Vector2i = _clamp_to_walkable(world_to_cell(to_world))
	if not is_in_bounds(start_cell) or not is_in_bounds(end_cell):
		return PackedVector2Array()
	if not is_walkable(start_cell) or not is_walkable(end_cell):
		return PackedVector2Array()
	return _astar.get_point_path(start_cell, end_cell, true)


func _clamp_to_walkable(cell: Vector2i) -> Vector2i:
	if is_walkable(cell):
		return cell
	var best_cell: Vector2i = cell
	var best_dist_sq: int = 999999
	for radius in range(1, 4):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var candidate := Vector2i(cell.x + dx, cell.y + dy)
				if is_walkable(candidate):
					var d_sq: int = dx * dx + dy * dy
					if d_sq < best_dist_sq:
						best_dist_sq = d_sq
						best_cell = candidate
		if best_dist_sq < 999999:
			return best_cell
	return cell
