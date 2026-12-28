class_name WorldGeneration
extends Node
## Procedurally generates a level (island landmass, biomes, terrain, objects, enemies) from a seed.
## Used by the generic GeneratedLevel scene; each level's LevelStats (res://Resources/Levels/) makes it different.
##
## Changes the player makes (broken/emptied objects, loot left on the ground) are recorded in
## get_saved_state() and re-applied when the level is rebuilt from the same seed.

## Settings for the level being generated (biomes, sizes, transitions, ...); set by GeneratedLevel
## before _ready. Defaults to a plain LevelStats if not set.
var level_stats: LevelStats

@onready var canvas_modulate_day_night_cycle: CanvasModulate = $"../CanvasModulate_DayNightCycle"
@onready var enemy_spawner: EnemySpawner = $"../EnemySpawner"

##### TILE MAP LAYERS #####
@onready var sprout_lands_tile_map: Node2D = $"../Background/SproutLandsTileMap"
@onready var tile_map_layer_grass: TileMapLayer = $"../Background/SproutLandsTileMap/Grass"
@onready var tile_map_layer_dark_grass: TileMapLayer = $"../Background/SproutLandsTileMap/DarkGrass"
@onready var tile_map_layer_fences: TileMapLayer = $"../Background/SproutLandsTileMap/Fence"
@onready var tile_map_layer_stone: TileMapLayer = $"../Background/SproutLandsTileMap/Stone"
@onready var water_surface: WaterSurface = $"../Background/WaterSurface"
@onready var tile_map_layer_soil: TileMapLayer = $"../Background/SproutLandsTileMap/Soil"
@onready var tile_map_layer_path: TileMapLayer = $"../Background/SproutLandsTileMap/Path"
@onready var tile_map_layer_bush: TileMapLayer = $"../Background/SproutLandsTileMap/Bush"
@onready var tile_map_layer_objects: TileMapLayer = $"../Background/SproutLandsTileMap/Objects"

## Shorthand for the registry's entity IDs
const ID := Registry.EntityID
## No object (e.g. an empty roll in _sample_weighted_object)
const NONE: int = -1

## World content is load()ed per instance rather than preload()ed: a preload() lives as long as the script
## stays cached, which can outlast the level, whereas these are released when the level is freed.
## Main scene for an entity
var entity_scene: PackedScene = load("res://Objects/Entity/entity.tscn")
## EntityStats of the objects spawned so far, by Registry.EntityID (see _get_stats())
var object_stats: Dictionary[int, EntityStats] = { }

## Objects are added to the level root (y-sorted together with the Player), so they're freed with the level
@onready var main_game_node: Node2D = $".."

## Location of camera center, in pixel coordinates (i.e., half screen size)
var CAMERA_CENTER_PX: Vector2i
## Size of tileset tiles in pixels, e.g., 16x16
var TILESIZE_PX: Vector2i
## Location of camera center, in tiles
var CAMERA_CENTER_TLS: Vector2i

## Unified world grid storing ground materials, object occupancy, biomes, and A* walkability
var world_grid: WorldGrid
## StaticBody2D holding shoreline water colliders (the water itself is purely visual) so the player/entities cannot walk onto water
var _water_collision_body: StaticBody2D

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Seed the current world was generated from. Set before _ready (via Level.restore_state) to rebuild
## the same world when the player returns to it; 0 = pick a new random seed.
var world_seed: int = 0
## World position of each spawned object that leads to another level, keyed by target level path,
## so the player arrives next to it when coming back from that level
var transition_points: Dictionary[String, Vector2] = { }

## ItemDrop scene, for re-spawning loot that was left on the ground
var item_drop_scene: PackedScene = load("res://Util/Items/item_drop.tscn")

## Each object spawned by spawn_obj_at_pos() gets the next id. Generation is deterministic for a seed,
## so the same object gets the same id every time the level is rebuilt.
var _next_object_id: int = 0
## Ids of objects the player has removed (broken, harvested); not re-spawned when rebuilding
var _removed_object_ids: Dictionary[int, bool] = { }
## Ids of objects whose one-time interaction has happened (chest opened, tree shaken)
var _interacted_object_ids: Dictionary[int, bool] = { }
## Loot left on the ground when the level was last unloaded: [{item, count, position}]
var _saved_loot: Array[Dictionary] = []
## Footprints of removed solid objects, freed in the grid once generation is done
var _removed_footprints: Array[Rect2i] = []

## Biomes in this level, indexed by the biome index stored in the WorldGrid (index 0 = WorldGrid.NO_BIOME)
var _biomes: Array[BiomeStats] = [null]
## Center cell of each biome region, and the biome index of each region
var _region_centers: Array[Vector2i] = []
var _region_biomes: Array[int] = []
## Region index of each land cell
var _cell_regions: Dictionary[Vector2i, int] = { }


func _ready() -> void:
	add_to_group("world_generation")
	if not level_stats:
		level_stats = LevelStats.new()
	Console.add_command("mapimage", console_map_image, ["open"], 0,
			"Save an image of the current level's biomes and ground (\"mapimage open\" also opens it)")

	# Set physics collision layer 8 (Walls) for any tile layers that use physics
	for c in sprout_lands_tile_map.get_children(true):
		if c is TileMapLayer and c.tile_set.get_physics_layers_count() > 0:
			c.tile_set.set_physics_layer_collision_layer(0, 128)
			c.tile_set.set_physics_layer_collision_mask(0, 0)

	# Ensure ground overlay layers (DarkGrass, Soil, Stone) draw above base Grass and below Path
	sprout_lands_tile_map.move_child(tile_map_layer_dark_grass, tile_map_layer_grass.get_index() + 1)
	sprout_lands_tile_map.move_child(tile_map_layer_soil, tile_map_layer_grass.get_index() + 1)
	sprout_lands_tile_map.move_child(tile_map_layer_stone, tile_map_layer_grass.get_index() + 1)

	_water_collision_body = StaticBody2D.new()
	_water_collision_body.name = "WaterCollision"
	_water_collision_body.collision_layer = 128
	_water_collision_body.collision_mask = 0
	sprout_lands_tile_map.add_child(_water_collision_body)

	canvas_modulate_day_night_cycle.reset()

	CAMERA_CENTER_PX = get_viewport().get_visible_rect().get_center()
	TILESIZE_PX = tile_map_layer_grass.tile_set.tile_size
	@warning_ignore("integer_division")
	CAMERA_CENTER_TLS = CAMERA_CENTER_PX / TILESIZE_PX
	var water_area_tls: Vector2i = level_stats.water_area_tls
	if water_area_tls < CAMERA_CENTER_TLS * 4:
		Console.print_warning("Total map size %s < 4x camera size %s" % [water_area_tls, CAMERA_CENTER_TLS])

	@warning_ignore("integer_division")
	var half_water: Vector2i = water_area_tls / 2
	var world_bounds := Rect2i(-half_water, water_area_tls + Vector2i.ONE)
	world_grid = WorldGrid.new(world_bounds, TILESIZE_PX)
	add_child(WorldGridVisualizer.new(world_grid))
	# beyond the edges of the map too, in case the camera sees that far
	water_surface.area = Rect2(world_bounds.position * TILESIZE_PX, world_bounds.size * TILESIZE_PX).grow(CAMERA_CENTER_PX.x)

	clear_world()
	_seed_rng(world_seed)
	generate_world()
	_apply_saved_changes()
	# (MainGame handles fading the screen back in once the level is ready)


func _exit_tree() -> void:
	Console.remove_command("mapimage")


## Console command: save a WorldMapImage of this level to user://maps/ and print where it went
func console_map_image(open_param: String) -> void:
	var image: Image = WorldMapImage.render(self)
	DirAccess.make_dir_recursive_absolute("user://maps")
	var level_name: String = level_stats.resource_path.get_file().get_basename() if level_stats.resource_path else "level"
	var path: String = "user://maps/%s_%s_%s.png" % [level_name, world_seed, Time.get_datetime_string_from_system().replace(":", "-")]
	var err: Error = image.save_png(path)
	if err != OK:
		Console.print_error("Couldn't save map image to %s (%s)" % [path, error_string(err)])
		return
	var abs_path: String = ProjectSettings.globalize_path(path)
	Console.print_line("Saved map image: " + abs_path)
	for line in WorldMapImage.legend(self):
		Console.print_line("    " + line)
	if open_param in ["open", "o", "1", "true"]:
		OS.shell_open(abs_path)


## Seed the generator; 0 picks a new random seed. The seed is kept in world_seed (see Level.save_state).
func _seed_rng(p_seed: int) -> void:
	while p_seed == 0:
		p_seed = randi() # global RNG is randomized at startup
	world_seed = p_seed
	rng.seed = p_seed # resets the sequence, so the same seed always builds the same world


## Everything needed to rebuild this level as the player left it: its seed and the player's changes
func get_saved_state() -> Dictionary:
	var alive_ids: Dictionary[int, bool] = { }
	var interacted: Dictionary[int, bool] = _interacted_object_ids.duplicate()
	var loot: Array[Dictionary] = []
	for c in main_game_node.get_children():
		if c is Entity and c.world_object_id >= 0:
			if c.alive and not c.is_queued_for_deletion():
				alive_ids[c.world_object_id] = true
			if c.interact_loot_table_triggered:
				interacted[c.world_object_id] = true
		elif c is ItemDrop and c.stack and not c.is_queued_for_deletion():
			loot.append({ "item": c.stack.item, "count": c.stack.count, "position": c.global_position })
	# anything spawned that's no longer alive was removed by the player (or was already removed)
	var removed: Dictionary[int, bool] = { }
	for id in range(_next_object_id):
		if not alive_ids.has(id):
			removed[id] = true
	return {
		"world_seed": world_seed,
		"removed_objects": removed,
		"interacted_objects": interacted,
		"loot": loot,
	}


## Restore a get_saved_state() result. Call before _ready (see GeneratedLevel.restore_state).
func restore_saved_state(state: Dictionary) -> void:
	world_seed = state.get("world_seed", 0)
	_removed_object_ids.assign(state.get("removed_objects", { }))
	_interacted_object_ids.assign(state.get("interacted_objects", { }))
	_saved_loot.assign(state.get("loot", []))


## After (re)generating from the saved seed: free the grid cells of removed objects and put loot back.
## Removed objects still reserve their cells *during* generation, so later random placement
## (decorations, enemies) comes out exactly the same as the first time.
func _apply_saved_changes() -> void:
	for r in _removed_footprints:
		world_grid.free_area(r.position, r.size)
	_removed_footprints.clear()
	for entry in _saved_loot:
		var drop: ItemDrop = item_drop_scene.instantiate()
		drop.stack = ItemStack.new(entry["item"], entry["count"])
		drop.global_position = entry["position"]
		drop.fling_on_spawn = false # it's already where it landed
		main_game_node.add_child.call_deferred(drop)
	_saved_loot.clear()


## Where the player should appear when arriving from another level: the nearest walkable cell
## just below the object that leads to that level (e.g. the well, coming up from the caves).
## Returns Vector2.ZERO (the spawn clearing) if nothing here leads to that level.
func get_arrival_position(from_level: String) -> Vector2:
	if not transition_points.has(from_level):
		return Vector2.ZERO
	var start: Vector2i = world_grid.world_to_cell(transition_points[from_level]) + Vector2i(0, 2)
	for radius in range(0, 6):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue # only check the ring at this radius
				var cell: Vector2i = start + Vector2i(dx, dy)
				if world_grid.is_in_bounds(cell) and world_grid.is_walkable(cell):
					return world_grid.cell_to_world_center(cell)
	return Vector2.ZERO


## Reset all tile layers, world grid, water colliders, and spawned entities
func clear_world() -> void:
	for c in $"..".get_children(true):
		if c is TileMapLayer:
			c.clear()
	for c in sprout_lands_tile_map.get_children(true):
		if c is TileMapLayer:
			c.clear()
	for c in _water_collision_body.get_children():
		c.queue_free()
	for c in main_game_node.get_children():
		if c is Entity or c is ItemDrop or c is AoEDamage:
			c.call_deferred("queue_free")
	transition_points.clear()
	_next_object_id = 0
	_removed_footprints.clear()
	world_grid.reset()
	enemy_spawner.reset(main_game_node)


## Generate a natural landmass, pseudo-biomes, terrain tiles, non-overlapping objects, and enemies
func generate_world() -> void:
	_generate_landmass()
	_assign_biomes()
	_paint_terrain_layers()
	_build_water_collision()

	# Reserve a 3x3 area around player spawn (0, 0) as soft-occupied so objects never spawn on the player,
	# while remaining walkable for pathfinding.
	world_grid.occupy_area(Vector2i(-1, -1), Vector2i(3, 3), WorldGrid.OccupancyType.SOFT)

	###### LANDMARKS ######
	_spawn_region_landmarks()
	_spawn_level_landmarks()

	###### BIOME OBJECTS ######
	var shuffled_land: Array[Vector2i] = world_grid.land_cells.duplicate()
	_shuffle_cells(shuffled_land)
	for cell in shuffled_land:
		_spawn_biome_object_at(cell)

	###### DECORATIONS ######
	_spawn_land_decorations()
	_spawn_water_decorations()

	###### ENEMIES ######
	_spawn_enemies()


func _create_noise(frequency: float, octaves: int) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	return noise


## Build an organic connected landmass around (0, 0) using radial falloff + noise
func _generate_landmass() -> void:
	var island_noise: FastNoiseLite = _create_noise(0.055, 3)
	var island_radius: Vector2i = level_stats.island_radius_tls
	var pad := Vector2i(8, 8)
	var min_x: int = max(world_grid.bounds.position.x + 2, -island_radius.x - pad.x)
	var max_x: int = min(world_grid.bounds.end.x - 3, island_radius.x + pad.x)
	var min_y: int = max(world_grid.bounds.position.y + 2, -island_radius.y - pad.y)
	var max_y: int = min(world_grid.bounds.end.y - 3, island_radius.y + pad.y)

	var raw_land: Dictionary = { }
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var nx: float = float(x) / float(island_radius.x)
			var ny: float = float(y) / float(island_radius.y)
			var radial_dist: float = sqrt(nx * nx + ny * ny)
			var elevation: float = 1.0 - radial_dist + island_noise.get_noise_2d(x, y) * 0.45
			if radial_dist < 0.25 or elevation > 0.0:
				raw_land[Vector2i(x, y)] = true

	# Smooth 1-tile jagged protrusions and tiny interior puddles for clean auto-tiling
	var smoothed: Dictionary = raw_land.duplicate()
	for cell: Vector2i in raw_land.keys():
		if cell.length_squared() <= 4:
			continue
		if _count_ortho_neighbors(raw_land, cell) < 2:
			smoothed.erase(cell)
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var cell := Vector2i(x, y)
			if not smoothed.has(cell) and _count_ortho_neighbors(smoothed, cell) >= 3:
				smoothed[cell] = true

	# Keep only the main island connected to (0, 0) via BFS
	var visited: Dictionary = { }
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	visited[Vector2i.ZERO] = true
	var head: int = 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		for dir: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var nxt: Vector2i = cur + dir
			if smoothed.has(nxt) and not visited.has(nxt):
				visited[nxt] = true
				queue.append(nxt)

	for cell: Vector2i in visited.keys():
		world_grid.set_ground(cell, WorldGrid.GroundMaterial.GRASS)
		world_grid.land_cells.append(cell)

	# Cache inland cells (all 8 neighbors are land) to keep biome overlays & large landmarks off the shoreline
	for cell in world_grid.land_cells:
		if _are_all_neighbors_land(visited, cell):
			world_grid.inland_cells.append(cell)
		else:
			world_grid.shore_cells.append(cell)


func _count_ortho_neighbors(cell_set: Dictionary, cell: Vector2i) -> int:
	var count: int = 0
	for dir: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if cell_set.has(cell + dir):
			count += 1
	return count


func _are_all_neighbors_land(cell_set: Dictionary, cell: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			if not cell_set.has(Vector2i(cell.x + dx, cell.y + dy)):
				return false
	return true


## Divide the land into biome regions and set each cell's biome and ground material (see LevelStats.biomes).
## Regions are grown around randomly scattered centers (a noise-warped Voronoi diagram); the region at
## the spawn point gets the level's start biome, and the others are picked by weight.
func _assign_biomes() -> void:
	_setup_level_biomes()
	_place_region_centers()
	_pick_region_biomes()

	var warp_x: FastNoiseLite = _create_noise(0.06, 2)
	var warp_y: FastNoiseLite = _create_noise(0.06, 2)
	var ground_noise: FastNoiseLite = _create_noise(0.09, 2)
	var warp: float = level_stats.biome_edge_noise * 2.0 # noise is mostly within -0.5..0.5

	var inland_lookup: Dictionary[Vector2i, bool] = { }
	for cell in world_grid.inland_cells:
		inland_lookup[cell] = true

	# distance of each cell to the edge of its biome (where it meets a different biome)
	var edge_dists: Dictionary[Vector2i, float] = { }
	_cell_regions.clear()
	for cell in world_grid.land_cells:
		var p := Vector2(cell) + Vector2(warp_x.get_noise_2dv(Vector2(cell)), warp_y.get_noise_2dv(Vector2(cell))) * warp
		var region: int = 0
		var best: float = INF
		for r in _region_centers.size():
			var d: float = p.distance_to(_region_centers[r]) / _region_scale(r)
			if d < best:
				best = d
				region = r
		if Vector2(cell).length() <= 3.5:
			region = 0 # keep the spawn point in the start biome
		var biome: int = _region_biomes[region]
		var other: float = INF
		for r in _region_centers.size():
			if _region_biomes[r] != biome:
				other = minf(other, p.distance_to(_region_centers[r]) / _region_scale(r))
		_cell_regions[cell] = region
		world_grid.set_biome(cell, biome)
		edge_dists[cell] = (other - best) * 0.5 * _region_scale(region)

	# ground: the shoreline rim stays grass (the overlay terrains need a grass edge); the main ground goes
	# on the cells with the highest noise, outside the biome's border strip, until it covers the
	# ground_coverage fraction of the biome (or all of the biome's interior, if that's less)
	var interior_cells: Dictionary[int, Array] = { }
	var inland_counts: Dictionary[int, int] = { }
	for cell in world_grid.land_cells:
		var biome: int = world_grid.get_biome(cell)
		var stats: BiomeStats = _biomes[biome]
		if not inland_lookup.has(cell):
			world_grid.set_ground(cell, WorldGrid.GroundMaterial.GRASS)
			continue
		world_grid.set_ground(cell, _land_ground(stats.secondary_ground))
		inland_counts[biome] = inland_counts.get(biome, 0) + 1
		if edge_dists[cell] >= stats.ground_border:
			if not interior_cells.has(biome):
				interior_cells[biome] = []
			interior_cells[biome].append(cell)
	for biome: int in interior_cells:
		var stats: BiomeStats = _biomes[biome]
		var cells: Array = interior_cells[biome]
		var values: Array[float] = []
		for cell: Vector2i in cells:
			values.append(ground_noise.get_noise_2dv(Vector2(cell)))
		var sorted_values: Array[float] = values.duplicate()
		sorted_values.sort()
		var covered: int = mini(int(round(stats.ground_coverage * inland_counts[biome])), sorted_values.size())
		var cut_index: int = sorted_values.size() - covered
		if covered <= 0:
			continue # no coverage
		var threshold: float = sorted_values[cut_index]
		for i in cells.size():
			if values[i] >= threshold:
				world_grid.set_ground(cells[i], _land_ground(stats.ground))


## Fill _biomes with the level's biomes (index 0 is reserved for "no biome")
func _setup_level_biomes() -> void:
	_biomes = [null]
	for entry in level_stats.biomes:
		if entry and entry.biome and entry.biome not in _biomes:
			_biomes.append(entry.biome)
	if level_stats.start_biome and level_stats.start_biome not in _biomes:
		_biomes.append(level_stats.start_biome)
	if _biomes.size() == 1:
		push_warning("Level %s has no biomes; using plain grass" % level_stats.resource_path)
		_biomes.append(BiomeStats.new())


## Biome index of a BiomeStats in this level (NO_BIOME if the level doesn't have it)
func _biome_index(stats: BiomeStats) -> int:
	var i: int = _biomes.find(stats)
	return i if i > 0 else WorldGrid.NO_BIOME


## The biome of a cell, or null for water
func get_biome_stats(cell: Vector2i) -> BiomeStats:
	return _biomes[world_grid.get_biome(cell)]


## Scatter region centers over the inland cells, about biome_region_size apart; the first is the spawn point
func _place_region_centers() -> void:
	_region_centers = [Vector2i.ZERO]
	var spacing_sq: float = pow(float(level_stats.biome_region_size), 2)
	var candidates: Array[Vector2i] = world_grid.inland_cells.duplicate()
	_shuffle_cells(candidates)
	for cell in candidates:
		var ok: bool = true
		for c in _region_centers:
			if Vector2(cell).distance_squared_to(c) < spacing_sq:
				ok = false
				break
		if ok:
			_region_centers.append(cell)


## Give each region a biome: the start biome at the spawn point, then each biome's min_regions,
## then the rest at random by weight (respecting max_regions)
func _pick_region_biomes() -> void:
	var entries: Array[LevelBiome] = []
	for entry in level_stats.biomes:
		if entry and entry.biome:
			entries.append(entry)
	var counts: Dictionary[BiomeStats, int] = { }
	var start: BiomeStats = level_stats.start_biome if level_stats.start_biome else _biomes[1]
	_region_biomes = [_biome_index(start)]
	counts[start] = 1

	for entry in entries:
		while counts.get(entry.biome, 0) < entry.min_regions and _region_biomes.size() < _region_centers.size():
			_region_biomes.append(_biome_index(entry.biome))
			counts[entry.biome] = counts.get(entry.biome, 0) + 1

	while _region_biomes.size() < _region_centers.size():
		var total: float = 0.0
		var available: Array[LevelBiome] = []
		for entry in entries:
			if entry.weight > 0.0 and (entry.max_regions < 0 or counts.get(entry.biome, 0) < entry.max_regions):
				available.append(entry)
				total += entry.weight
		var picked: BiomeStats = start
		var roll: float = rng.randf() * total
		for entry in available:
			roll -= entry.weight
			if roll < 0.0:
				picked = entry.biome
				break
		_region_biomes.append(_biome_index(picked))
		counts[picked] = counts.get(picked, 0) + 1
	# min_regions took the first centers after the spawn point; they're in random order, so mix them in
	var order: Array[int] = []
	for r in range(1, _region_biomes.size()):
		order.append(r)
	for i in range(order.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = _region_biomes[order[i]]
		_region_biomes[order[i]] = _region_biomes[order[j]]
		_region_biomes[order[j]] = tmp


func _region_scale(region: int) -> float:
	return maxf(_biomes[_region_biomes[region]].region_size_scale, 0.05)


## Ground materials that can be painted on land (WATER/PATH aren't biome ground)
func _land_ground(material: WorldGrid.GroundMaterial) -> WorldGrid.GroundMaterial:
	if material == WorldGrid.GroundMaterial.WATER or material == WorldGrid.GroundMaterial.PATH:
		return WorldGrid.GroundMaterial.GRASS
	return material


## Paint TileMapLayers from the underlying WorldGrid ground materials (other than water, see WaterSurface)
func _paint_terrain_layers() -> void:
	var dark_grass_cells: Array[Vector2i] = []
	var soil_cells: Array[Vector2i] = []
	var stone_cells: Array[Vector2i] = []

	for y in range(world_grid.bounds.position.y, world_grid.bounds.end.y):
		for x in range(world_grid.bounds.position.x, world_grid.bounds.end.x):
			var cell := Vector2i(x, y)
			match world_grid.get_ground(cell):
				WorldGrid.GroundMaterial.DARK_GRASS:
					dark_grass_cells.append(cell)
				WorldGrid.GroundMaterial.SOIL:
					soil_cells.append(cell)
				WorldGrid.GroundMaterial.STONE:
					stone_cells.append(cell)

	TerrainPainter.paint(tile_map_layer_grass, world_grid.land_cells, 0, 0, world_seed)
	TerrainPainter.paint(tile_map_layer_dark_grass, dark_grass_cells, 0, 1, world_seed)
	TerrainPainter.paint(tile_map_layer_soil, soil_cells, 0, 1, world_seed)
	TerrainPainter.paint(tile_map_layer_stone, stone_cells, 0, 1, world_seed)


## Build merged rectangle colliders for water cells near the shoreline (within 3 tiles of land)
func _build_water_collision() -> void:
	# for each row, the water cells that are close enough; land cells mark the ones around them
	var bounds: Rect2i = world_grid.bounds
	var near_land := PackedByteArray()
	near_land.resize(bounds.size.x * bounds.size.y)
	for cell in world_grid.shore_cells:
		var area: Rect2i = Rect2i(cell - Vector2i(3, 3), Vector2i(7, 7)).intersection(bounds)
		for y in range(area.position.y, area.end.y):
			var row: int = (y - bounds.position.y) * bounds.size.x - bounds.position.x
			for x in range(area.position.x, area.end.x):
				near_land[row + x] = 1
	for y in range(bounds.position.y, bounds.end.y):
		var row: int = (y - bounds.position.y) * bounds.size.x - bounds.position.x
		var run_start: int = bounds.end.x # of the current span; none yet
		for x in range(bounds.position.x, bounds.end.x + 1):
			var is_near: bool = x < bounds.end.x and near_land[row + x] and world_grid.is_water(Vector2i(x, y))
			if is_near and run_start > x:
				run_start = x
			elif not is_near and run_start < x:
				_add_water_span_collider(run_start, x - 1, y)
				run_start = bounds.end.x


func _add_water_span_collider(x_start: int, x_end: int, y: int) -> void:
	var span_tiles: int = x_end - x_start + 1
	var shape := RectangleShape2D.new()
	shape.size = Vector2(span_tiles * TILESIZE_PX.x, TILESIZE_PX.y)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(
		(x_start + span_tiles * 0.5) * TILESIZE_PX.x,
		(y + 0.5) * TILESIZE_PX.y,
	)
	_water_collision_body.add_child(col)


## Spawn an object of the given type at top-left cell pos_tls, registering its occupancy in WorldGrid.
func spawn_obj_at_pos(obj_key: Registry.EntityID, pos_tls: Vector2i, register_occupancy: bool = true) -> Entity:
	var stats: EntityStats = _get_stats(obj_key)
	var size_tls: Vector2i = stats.size_in_tiles
	var occ_type: WorldGrid.OccupancyType = WorldGrid.OccupancyType.SOLID if stats.has_collision else WorldGrid.OccupancyType.SOFT

	if register_occupancy:
		world_grid.occupy_area(pos_tls, size_tls, occ_type)

	var object_id: int = _next_object_id
	_next_object_id += 1
	var pos_px: Vector2 = world_grid.footprint_to_world_center(pos_tls, size_tls)
	# Small visual jitter within the tile footprint for 1x1 objects so grid occupancy stays accurate
	# (always rolled, even for removed objects, so the rest of the generation stays the same)
	if size_tls == Vector2i.ONE:
		pos_px += Vector2(rng.randf_range(-2.0, 2.0), rng.randf_range(-2.0, 2.0))

	if _removed_object_ids.has(object_id):
		# the player removed this one on a previous visit; its cells are freed after generation
		if register_occupancy and occ_type == WorldGrid.OccupancyType.SOLID:
			_removed_footprints.append(Rect2i(pos_tls, size_tls))
		if obj_key == ID.PICNIC_BLANKET:
			_spawn_picnic_basket(pos_tls, size_tls)
		return null

	var obj: Entity = entity_scene.instantiate()
	obj.stats = stats
	obj.world_object_id = object_id
	obj.restore_interacted = _interacted_object_ids.has(object_id)
	obj.global_position = pos_px
	if occ_type == WorldGrid.OccupancyType.SOLID:
		obj.world_grid = world_grid
		obj.grid_cell = pos_tls
		obj.grid_size = size_tls

	var transition: LevelTransition = level_stats.get_transition(obj_key)
	if transition:
		obj.level_transition = transition # the entity asks MainGame to change/reset the level
		if transition.action == LevelTransition.Action.GO_TO_LEVEL and transition.target_level:
			# remember where it is, so the player arrives next to it when coming back from that level
			transition_points[LevelStats.resolve_path(transition.target_level)] = obj.global_position
	main_game_node.add_child.call_deferred(obj)

	if obj_key == ID.PICNIC_BLANKET:
		_spawn_picnic_basket(pos_tls, size_tls)

	return obj


## EntityStats for an object, loaded from the Registry on first use
func _get_stats(id: Registry.EntityID) -> EntityStats:
	if not object_stats.has(id):
		object_stats[id] = Registry.get_entity_stats(id)
	return object_stats[id]


func _spawn_picnic_basket(blanket_pos_tls: Vector2i, blanket_size_tls: Vector2i) -> void:
	@warning_ignore("integer_division")
	var basket_cell: Vector2i = blanket_pos_tls + (blanket_size_tls - Vector2i.ONE) / 2
	spawn_obj_at_pos(ID.PICNIC_BASKET, basket_cell, true)


## Place each region's biome landmarks (e.g. the chicken coop) as close to the region's center as possible
func _spawn_region_landmarks() -> void:
	for region in _region_centers.size():
		var stats: BiomeStats = _biomes[_region_biomes[region]]
		for obj_key in stats.landmarks:
			var size_tls: Vector2i = _get_stats(obj_key).size_in_tiles
			var pos_tls: Vector2i = _find_free_cell_near(_region_centers[region], size_tls, region, 1)
			if pos_tls != world_grid.invalid_cell():
				spawn_obj_at_pos(obj_key, pos_tls)


## Nearest cell (searching outward in rings) in the region where an object of this size fits
func _find_free_cell_near(center: Vector2i, size_tls: Vector2i, region: int, margin: int) -> Vector2i:
	for radius in range(0, level_stats.biome_region_size):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var cell: Vector2i = center + Vector2i(dx, dy)
				if _cell_regions.get(cell, -1) == region and world_grid.can_place_area(cell, size_tls, true, margin):
					return cell
	return world_grid.invalid_cell()


## Place the level's one-off landmarks (LevelStats.landmarks), e.g. the well and the boat
func _spawn_level_landmarks() -> void:
	for landmark in level_stats.landmarks:
		if not landmark:
			continue
		for _i in landmark.count:
			if landmark.chance < 1.0 and rng.randf() >= landmark.chance:
				continue
			match landmark.location:
				LandmarkSpawn.Location.LAND:
					var preferred: Array[int] = []
					for b in landmark.biomes:
						if _biome_index(b) != WorldGrid.NO_BIOME:
							preferred.append(_biome_index(b))
					_spawn_object_in_biomes(landmark.object, preferred, landmark.margin)
				LandmarkSpawn.Location.SHORELINE:
					_spawn_on_shoreline(landmark.object)


## Spawn a landmark object in one of the preferred biomes (biome indices) with non-overlapping margin
func _spawn_object_in_biomes(obj_key: Registry.EntityID, preferred_biomes: Array[int], margin: int = 0) -> void:
	var size_tls: Vector2i = _get_stats(obj_key).size_in_tiles
	var pos_tls: Vector2i = world_grid.get_random_free_land_cell(size_tls, rng, preferred_biomes, margin)
	if pos_tls == world_grid.invalid_cell():
		pos_tls = world_grid.get_random_free_land_cell(size_tls, rng, [], 0)
	if pos_tls != world_grid.invalid_cell():
		spawn_obj_at_pos(obj_key, pos_tls)


## Put an object (e.g. the boat) on a coastal water tile next to land, with a wooden dock tile leading to it
func _spawn_on_shoreline(obj_key: Registry.EntityID) -> void:
	var obj_size: Vector2i = _get_stats(obj_key).size_in_tiles
	var best_water_cell: Vector2i = world_grid.invalid_cell()
	var best_shore_cell: Vector2i = world_grid.invalid_cell()
	var best_score: float = -1e9

	for land_cell in world_grid.land_cells:
		var water_cell := Vector2i(land_cell.x + 1, land_cell.y + 1)
		if not world_grid.can_place_area(water_cell, obj_size, false):
			continue
		# Prefer southern coastline near center-east for familiar placement
		var score: float = float(land_cell.y) * 2.0 - abs(float(land_cell.x)) * 0.25 + rng.randf() * 2.0
		if score > best_score:
			best_score = score
			best_water_cell = water_cell
			best_shore_cell = land_cell

	if best_water_cell == world_grid.invalid_cell():
		return

	spawn_obj_at_pos(obj_key, best_water_cell)
	if world_grid.is_land(best_shore_cell):
		world_grid.set_ground(best_shore_cell, WorldGrid.GroundMaterial.PATH)
		tile_map_layer_path.set_cells_terrain_connect([best_shore_cell], 0, 0)


## Sample a biome-appropriate object at cell, guaranteeing zero overlap via WorldGrid
func _spawn_biome_object_at(cell: Vector2i) -> bool:
	if not world_grid.is_free(cell):
		return false
	var stats: BiomeStats = get_biome_stats(cell)
	if not stats:
		return false
	var obj_key: int = _sample_weighted_object(stats.objects)
	if obj_key == NONE:
		return false

	var size_tls: Vector2i = _get_stats(obj_key).size_in_tiles
	if not world_grid.can_place_area(cell, size_tls, true):
		return false

	spawn_obj_at_pos(obj_key, cell)
	return true


## Pick one of the keys by chance (the values; the remaining chance up to 1.0 gives NONE)
func _sample_weighted_object(weights_dict: Dictionary, multiplier: float = 1.0) -> int:
	var roll: float = rng.randf()
	var accum: float = 0.0
	for key: int in weights_dict.keys():
		accum += float(weights_dict[key]) * multiplier
		if roll < accum:
			return key
	return NONE


## Decoration sprites (flowers, grass tufts) on free land cells, by each biome's decoration_density
func _spawn_land_decorations() -> void:
	var cells: Array[Vector2i] = world_grid.land_cells.duplicate()
	_shuffle_cells(cells)
	for pos_tls in cells:
		var stats: BiomeStats = get_biome_stats(pos_tls)
		if not stats or stats.decoration_density <= 0.0 or rng.randf() >= stats.decoration_density:
			continue
		if not world_grid.can_place_area(pos_tls, Vector2i.ONE, true):
			continue
		var ground := world_grid.get_ground(pos_tls)
		# Skip stone/path tiles for grass flower decor
		if ground == WorldGrid.GroundMaterial.STONE or ground == WorldGrid.GroundMaterial.PATH:
			continue
		world_grid.occupy_area(pos_tls, Vector2i.ONE, WorldGrid.OccupancyType.SOFT)
		var atlas_coord := Vector2i(rng.randi_range(0, 6), rng.randi_range(0, 16))
		tile_map_layer_objects.set_cell(pos_tls, 0, atlas_coord)


func _spawn_water_decorations() -> void:
	@warning_ignore("narrowing_conversion")
	var target_count: int = level_stats.water_decoration_density * world_grid.bounds.get_area() * 0.25
	var attempts: int = 0
	var spawned: int = 0
	while spawned < target_count and attempts < target_count * 3:
		attempts += 1
		var x: int = rng.randi_range(world_grid.bounds.position.x + 2, world_grid.bounds.end.x - 3)
		var y: int = rng.randi_range(world_grid.bounds.position.y + 2, world_grid.bounds.end.y - 3)
		var pos_tls := Vector2i(x, y)
		if not world_grid.can_place_area(pos_tls, Vector2i.ONE, false, 1):
			continue
		world_grid.occupy_area(pos_tls, Vector2i.ONE, WorldGrid.OccupancyType.SOFT)
		var atlas_coord := Vector2i(rng.randi_range(0, 13), rng.randi_range(0, 2))
		tile_map_layer_objects.set_cell(pos_tls, 3, atlas_coord)
		spawned += 1


## Enemies on free land cells, by each biome's enemy chances (times LevelStats.enemy_spawn_multiplier)
func _spawn_enemies() -> void:
	var multiplier: float = level_stats.enemy_spawn_multiplier
	if multiplier <= 0.0:
		return
	var cells: Array[Vector2i] = world_grid.land_cells.duplicate()
	_shuffle_cells(cells)
	for pos_tls in cells:
		var stats: BiomeStats = get_biome_stats(pos_tls)
		if not stats or stats.enemies.is_empty() or not world_grid.is_free(pos_tls):
			continue
		var enemy: int = _sample_weighted_object(stats.enemies, multiplier)
		if enemy != NONE:
			enemy_spawner.spawn_enemy(_get_stats(enemy), world_grid.cell_to_world_center(pos_tls))


func _shuffle_cells(arr: Array[Vector2i]) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2i = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
