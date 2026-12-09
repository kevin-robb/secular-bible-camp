class_name WorldGeneration
extends Node
## Procedurally generates a level (island landmass, biomes, terrain, objects, enemies) from a seed.
## Used by GeneratedLevel scenes (overworld, caves); the exported settings below make each level different.
##
## Changes the player makes (broken/emptied objects, loot left on the ground) are recorded in
## get_saved_state() and re-applied when the level is rebuilt from the same seed.

@export_group("Level Settings")
## If not empty, every land cell gets one of these biomes (e.g. the caves only use ROCKY);
## empty = the natural mix of meadow, forest, rocky and clearing
@export var allowed_biomes: Array[WorldGrid.Biome] = []
## Object keys (see object_stats) never spawned as biome objects, e.g. "Tree" in the caves
@export var excluded_objects: Array[String] = []
## Whether to place the surface landmarks: chicken coop, picnic blanket, workbench, and boat
@export var spawn_surface_landmarks: bool = true
## Level each object leads to, by object key, e.g. {"Well": "caves"} (a level name or scene path).
## Overrides EntityStats.transition_target_level for objects spawned in this level.
@export var transition_targets: Dictionary[String, String] = { }
## Number of enemies to spawn on walkable land tiles
@export var num_enemies: int = 20
## Fraction of free land cells that get a decoration sprite (flowers, grass tufts)
@export_range(0.0, 1.0, 0.01) var land_decoration_density: float = 0.12
@export_group("")

@onready var canvas_modulate_day_night_cycle: CanvasModulate = $"../CanvasModulate_DayNightCycle"
@onready var enemy_spawner: EnemySpawner = $"../EnemySpawner"

##### TILE MAP LAYERS #####
@onready var sprout_lands_tile_map: Node2D = $"../Background/SproutLandsTileMap"
@onready var tile_map_layer_grass: TileMapLayer = $"../Background/SproutLandsTileMap/Grass"
@onready var tile_map_layer_dark_grass: TileMapLayer = $"../Background/SproutLandsTileMap/DarkGrass"
@onready var tile_map_layer_fences: TileMapLayer = $"../Background/SproutLandsTileMap/Fence"
@onready var tile_map_layer_stone: TileMapLayer = $"../Background/SproutLandsTileMap/Stone"
@onready var tile_map_layer_water: TileMapLayer = $"../Background/SproutLandsTileMap/Water"
@onready var tile_map_layer_soil: TileMapLayer = $"../Background/SproutLandsTileMap/Soil"
@onready var tile_map_layer_path: TileMapLayer = $"../Background/SproutLandsTileMap/Path"
@onready var tile_map_layer_bush: TileMapLayer = $"../Background/SproutLandsTileMap/Bush"
@onready var tile_map_layer_objects: TileMapLayer = $"../Background/SproutLandsTileMap/Objects"

## World content is load()ed per instance rather than preload()ed: a preload() lives as long as the script
## stays cached, which can outlast the level, whereas these are released when the level is freed.
## Main scene for an entity
var entity_scene: PackedScene = load("res://Objects/Entity/entity.tscn")
## Entity resources to use when instantiating world objects
var object_stats: Dictionary[String, EntityStats] = {
	"Tree": load("res://Resources/EntityStats/tree.tres"),
	"ChestFront": load("res://Resources/EntityStats/chest_front.tres"),
	"ChestSide": load("res://Resources/EntityStats/chest_side.tres"),
	"Well": load("res://Resources/EntityStats/well.tres"),
	"ChickenCoop": load("res://Resources/EntityStats/chicken_coop.tres"),
	"RockPile": load("res://Resources/EntityStats/rock_pile.tres"),
	"Pebble": load("res://Resources/EntityStats/pebble.tres"),
	"SmallStump": load("res://Resources/EntityStats/small_stump.tres"),
	"Boat": load("res://Resources/EntityStats/boat.tres"),
	"PicnicBlanket": load("res://Resources/EntityStats/picnic_blanket.tres"),
	"PicnicBasket": load("res://Resources/EntityStats/picnic_basket.tres"),
	"OrangeTree": load("res://Resources/EntityStats/orange_tree.tres"),
	"Workbench": load("res://Resources/EntityStats/workbench.tres"),
}

## Objects are added to the level root (y-sorted together with the Player), so they're freed with the level
@onready var main_game_node: Node2D = $".."
## Reference to the player for resetting the world state
var player: Player

## Location of camera center, in pixel coordinates (i.e., half screen size)
var CAMERA_CENTER_PX: Vector2i
## Size of tileset tiles in pixels, e.g., 16x16
var TILESIZE_PX: Vector2i
## Location of camera center, in tiles
var CAMERA_CENTER_TLS: Vector2i
## Half-extents of the natural island landmass in tiles
const ISLAND_RADIUS_TLS: Vector2i = Vector2i(38, 30)
## Overall max map size (rectangle of water); expected size at least 4 * camera viewport size
const WATER_AREA_TLS: Vector2i = Vector2i(160, 140)

## Unified world grid storing ground materials, object occupancy, biomes, and A* walkability
var world_grid: WorldGrid
## StaticBody2D holding shoreline water colliders so the player/entities cannot walk onto water
var _water_collision_body: StaticBody2D

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Seed the current world was generated from. Set before _ready (via Level.restore_state) to rebuild
## the same world when the player returns to it; 0 = pick a new random seed.
var world_seed: int = 0
## World position of each spawned object that leads to another level, keyed by target level path,
## so the player arrives next to it when coming back from that level
var transition_points: Dictionary[String, Vector2] = { }

## Spawn density of non-interactive water decoration sprites on remaining free water cells
const WATER_DECORATION_DENSITY: float = 0.08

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

## Biome-specific object weights (remaining probability up to 1.0 leaves cell empty)
const BIOME_OBJECT_WEIGHTS: Dictionary = {
	WorldGrid.Biome.FOREST: {
		"Tree": 0.28,
		"OrangeTree": 0.05,
		"SmallStump": 0.04,
		"Pebble": 0.01,
		"ChestFront": 0.002,
		"ChestSide": 0.002,
	},
	WorldGrid.Biome.MEADOW: {
		"Tree": 0.012,
		"OrangeTree": 0.006,
		"SmallStump": 0.012,
		"Pebble": 0.015,
		"RockPile": 0.004,
		"ChestFront": 0.001,
		"ChestSide": 0.001,
	},
	WorldGrid.Biome.ROCKY: {
		"RockPile": 0.14,
		"Pebble": 0.14,
		"Tree": 0.005,
		"ChestFront": 0.003,
		"ChestSide": 0.003,
	},
	WorldGrid.Biome.CLEARING: {
		"SmallStump": 0.015,
		"Pebble": 0.015,
		"OrangeTree": 0.005,
		"ChestFront": 0.002,
	},
}


func _ready() -> void:
	add_to_group("world_generation")

	# Set physics collision layer 8 (Walls) for any tile layers that use physics
	for c in sprout_lands_tile_map.get_children(true):
		if c is TileMapLayer and c.tile_set.get_physics_layers_count() > 0:
			c.tile_set.set_physics_layer_collision_layer(0, 128)
			c.tile_set.set_physics_layer_collision_mask(0, 0)

	# Keep water purely visual because grass shoreline tiles overlap water edges;
	# _water_collision_body enforces physical shoreline boundaries on actual WATER cells.
	tile_map_layer_water.collision_enabled = false

	# Ensure ground overlay layers (DarkGrass, Soil, Stone) draw above base Grass and below Path
	sprout_lands_tile_map.move_child(tile_map_layer_dark_grass, tile_map_layer_grass.get_index() + 1)
	sprout_lands_tile_map.move_child(tile_map_layer_soil, tile_map_layer_grass.get_index() + 1)
	sprout_lands_tile_map.move_child(tile_map_layer_stone, tile_map_layer_grass.get_index() + 1)

	_water_collision_body = StaticBody2D.new()
	_water_collision_body.name = "WaterCollision"
	_water_collision_body.collision_layer = 128
	_water_collision_body.collision_mask = 0
	sprout_lands_tile_map.add_child(_water_collision_body)

	player = get_tree().get_first_node_in_group("player")
	canvas_modulate_day_night_cycle.reset()

	CAMERA_CENTER_PX = get_viewport().get_visible_rect().get_center()
	TILESIZE_PX = tile_map_layer_grass.tile_set.tile_size
	@warning_ignore("integer_division")
	CAMERA_CENTER_TLS = CAMERA_CENTER_PX / TILESIZE_PX
	#WATER_AREA_TLS = CAMERA_CENTER_TLS * 4
	if WATER_AREA_TLS < CAMERA_CENTER_TLS * 4:
		Console.print_warning("Total map size %s < 4x camera size %s" % [WATER_AREA_TLS, CAMERA_CENTER_TLS])

	@warning_ignore("integer_division")
	var half_water: Vector2i = WATER_AREA_TLS / 2
	var world_bounds := Rect2i(-half_water, WATER_AREA_TLS + Vector2i.ONE)
	world_grid = WorldGrid.new(world_bounds, TILESIZE_PX)
	add_child(WorldGridVisualizer.new(world_grid))

	clear_world()
	_seed_rng(world_seed)
	generate_world()
	_apply_saved_changes()
	# (MainGame handles fading the screen back in once the level is ready)


## Reset the world to a fresh random state
func clear_and_generate_world() -> void:
	var main_game: MainGame = get_tree().get_first_node_in_group(MainGame.GROUP)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	await main_game.fade_out()
	clear_world()
	clear_saved_changes() # a brand new world
	_seed_rng(0)
	generate_world()
	canvas_modulate_day_night_cycle.reset()
	player.global_position = Vector2.ZERO
	player.process_mode = Node.PROCESS_MODE_INHERIT
	main_game.fade_in()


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


## Forget all recorded player changes
func clear_saved_changes() -> void:
	_removed_object_ids.clear()
	_interacted_object_ids.clear()
	_saved_loot.clear()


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
	_spawn_object_in_biomes("Well", [WorldGrid.Biome.MEADOW, WorldGrid.Biome.CLEARING], 1)
	if spawn_surface_landmarks:
		if rng.randf() < 0.25:
			_spawn_object_in_biomes("ChickenCoop", [WorldGrid.Biome.MEADOW, WorldGrid.Biome.CLEARING], 1)
		_spawn_object_in_biomes("PicnicBlanket", [WorldGrid.Biome.MEADOW], 1)
		_spawn_object_in_biomes("Workbench", [WorldGrid.Biome.CLEARING, WorldGrid.Biome.MEADOW], 1)
		_spawn_shoreline_boat()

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
	var pad := Vector2i(8, 8)
	var min_x: int = max(world_grid.bounds.position.x + 2, -ISLAND_RADIUS_TLS.x - pad.x)
	var max_x: int = min(world_grid.bounds.end.x - 3, ISLAND_RADIUS_TLS.x + pad.x)
	var min_y: int = max(world_grid.bounds.position.y + 2, -ISLAND_RADIUS_TLS.y - pad.y)
	var max_y: int = min(world_grid.bounds.end.y - 3, ISLAND_RADIUS_TLS.y + pad.y)

	var raw_land: Dictionary = { }
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var nx: float = float(x) / float(ISLAND_RADIUS_TLS.x)
			var ny: float = float(y) / float(ISLAND_RADIUS_TLS.y)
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


## Assign pseudo-biomes and ground materials across land cells using 2D noise
func _assign_biomes() -> void:
	var moisture_noise: FastNoiseLite = _create_noise(0.075, 2)
	var rock_noise: FastNoiseLite = _create_noise(0.09, 2)

	var inland_lookup: Dictionary = { }
	for cell in world_grid.inland_cells:
		inland_lookup[cell] = true

	for cell in world_grid.land_cells:
		var dist_from_origin: float = Vector2(cell).length()
		var m: float = moisture_noise.get_noise_2d(cell.x, cell.y)
		var r: float = rock_noise.get_noise_2d(cell.x, cell.y)
		var biome: WorldGrid.Biome = WorldGrid.Biome.MEADOW
		var ground: WorldGrid.GroundMaterial = WorldGrid.GroundMaterial.GRASS
		if dist_from_origin <= 3.5 or not inland_lookup.has(cell):
			pass # keep spawn hub and coastal rim as meadow grass
		elif r > 0.22 and dist_from_origin > 5.0:
			biome = WorldGrid.Biome.ROCKY
			if r > 0.28:
				ground = WorldGrid.GroundMaterial.STONE
		elif m > 0.08:
			biome = WorldGrid.Biome.FOREST
			if m > 0.14:
				ground = WorldGrid.GroundMaterial.DARK_GRASS
		elif m < -0.22:
			biome = WorldGrid.Biome.CLEARING
			if m < -0.28:
				ground = WorldGrid.GroundMaterial.SOIL

		if not allowed_biomes.is_empty() and biome not in allowed_biomes:
			biome = allowed_biomes[0]
			ground = _forced_biome_ground(biome, m, r, inland_lookup.has(cell))
		world_grid.set_biome(cell, biome)
		world_grid.set_ground(cell, ground)


## Ground material for a cell forced into a biome by allowed_biomes. Covers more of the ground than the
## natural mix does, since the whole level is that biome (e.g. caves are mostly stone).
func _forced_biome_ground(biome: WorldGrid.Biome, moisture: float, rockiness: float, inland: bool) -> WorldGrid.GroundMaterial:
	if not inland:
		return WorldGrid.GroundMaterial.GRASS # overlay terrains need a grass rim at the shoreline
	match biome:
		WorldGrid.Biome.ROCKY:
			return WorldGrid.GroundMaterial.STONE if rockiness > -0.15 else WorldGrid.GroundMaterial.GRASS
		WorldGrid.Biome.FOREST:
			return WorldGrid.GroundMaterial.DARK_GRASS if moisture > 0.0 else WorldGrid.GroundMaterial.GRASS
		WorldGrid.Biome.CLEARING:
			return WorldGrid.GroundMaterial.SOIL if moisture < 0.0 else WorldGrid.GroundMaterial.GRASS
	return WorldGrid.GroundMaterial.GRASS


## Paint TileMapLayers from the underlying WorldGrid ground materials
func _paint_terrain_layers() -> void:
	var water_cells: Array[Vector2i] = []
	var dark_grass_cells: Array[Vector2i] = []
	var soil_cells: Array[Vector2i] = []
	var stone_cells: Array[Vector2i] = []

	for y in range(world_grid.bounds.position.y, world_grid.bounds.end.y):
		for x in range(world_grid.bounds.position.x, world_grid.bounds.end.x):
			var cell := Vector2i(x, y)
			water_cells.append(cell)
			match world_grid.get_ground(cell):
				WorldGrid.GroundMaterial.DARK_GRASS:
					dark_grass_cells.append(cell)
				WorldGrid.GroundMaterial.SOIL:
					soil_cells.append(cell)
				WorldGrid.GroundMaterial.STONE:
					stone_cells.append(cell)

	tile_map_layer_water.set_cells_terrain_connect(water_cells, 0, 0)
	if not world_grid.land_cells.is_empty():
		tile_map_layer_grass.set_cells_terrain_connect(world_grid.land_cells, 0, 0)
	if not dark_grass_cells.is_empty():
		tile_map_layer_dark_grass.set_cells_terrain_connect(dark_grass_cells, 0, 1)
	if not soil_cells.is_empty():
		tile_map_layer_soil.set_cells_terrain_connect(soil_cells, 0, 1)
	if not stone_cells.is_empty():
		tile_map_layer_stone.set_cells_terrain_connect(stone_cells, 0, 1)


## Build merged rectangle colliders for water cells near the shoreline (within 3 tiles of land)
func _build_water_collision() -> void:
	var near_water: Dictionary = { }
	for land_cell in world_grid.land_cells:
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				var candidate := Vector2i(land_cell.x + dx, land_cell.y + dy)
				if world_grid.is_in_bounds(candidate) and world_grid.is_water(candidate):
					near_water[candidate] = true

	var rows: Dictionary = { }
	for cell: Vector2i in near_water.keys():
		if not rows.has(cell.y):
			rows[cell.y] = []
		rows[cell.y].append(cell.x)

	for y: int in rows.keys():
		var xs: Array = rows[y]
		xs.sort()
		var run_start: int = xs[0]
		var run_prev: int = xs[0]
		for i in range(1, xs.size()):
			if xs[i] == run_prev + 1:
				run_prev = xs[i]
			else:
				_add_water_span_collider(run_start, run_prev, y)
				run_start = xs[i]
				run_prev = xs[i]
		_add_water_span_collider(run_start, run_prev, y)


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
func spawn_obj_at_pos(obj_key: String, pos_tls: Vector2i, register_occupancy: bool = true) -> Entity:
	assert(obj_key in object_stats.keys())
	if obj_key == "None":
		return null
	var stats: EntityStats = object_stats[obj_key]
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
		if obj_key == "PicnicBlanket":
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

	if obj.stats.interact_behavior == EntityStats.INTERACT_BEHAVIOR.TRIGGER_LEVEL_TRANSITION:
		obj.transition_target_level = transition_targets.get(obj_key, "")
		var target: String = obj.get_transition_target()
		if target:
			# the entity itself asks MainGame to change level; remember where it is for the way back
			transition_points[Level.resolve_path(target)] = obj.global_position
		else:
			obj.interaction_triggered.connect(clear_and_generate_world)
	main_game_node.add_child.call_deferred(obj)

	if obj_key == "PicnicBlanket":
		_spawn_picnic_basket(pos_tls, size_tls)

	return obj


func _spawn_picnic_basket(blanket_pos_tls: Vector2i, blanket_size_tls: Vector2i) -> void:
	@warning_ignore("integer_division")
	var basket_cell: Vector2i = blanket_pos_tls + (blanket_size_tls - Vector2i.ONE) / 2
	spawn_obj_at_pos("PicnicBasket", basket_cell, true)


## Spawn a landmark object in one of the preferred biomes with non-overlapping margin
func _spawn_object_in_biomes(obj_key: String, preferred_biomes: Array[WorldGrid.Biome], margin: int = 0) -> void:
	var size_tls: Vector2i = object_stats[obj_key].size_in_tiles
	var pos_tls: Vector2i = world_grid.get_random_free_land_cell(size_tls, rng, preferred_biomes, margin)
	if pos_tls == world_grid.invalid_cell():
		pos_tls = world_grid.get_random_free_land_cell(size_tls, rng, [], 0)
	if pos_tls != world_grid.invalid_cell():
		spawn_obj_at_pos(obj_key, pos_tls)


## Dock the boat on a coastal water tile adjacent to land and place a wooden dock tile leading to it
func _spawn_shoreline_boat() -> void:
	var boat_size: Vector2i = object_stats["Boat"].size_in_tiles
	var best_water_cell: Vector2i = world_grid.invalid_cell()
	var best_shore_cell: Vector2i = world_grid.invalid_cell()
	var best_score: float = -1e9

	for land_cell in world_grid.land_cells:
		var water_cell := Vector2i(land_cell.x + 1, land_cell.y + 1)
		if not world_grid.can_place_area(water_cell, boat_size, false):
			continue
		# Prefer southern coastline near center-east for familiar placement
		var score: float = float(land_cell.y) * 2.0 - abs(float(land_cell.x)) * 0.25 + rng.randf() * 2.0
		if score > best_score:
			best_score = score
			best_water_cell = water_cell
			best_shore_cell = land_cell

	if best_water_cell == world_grid.invalid_cell():
		return

	spawn_obj_at_pos("Boat", best_water_cell)
	if world_grid.is_land(best_shore_cell):
		world_grid.set_ground(best_shore_cell, WorldGrid.GroundMaterial.PATH)
		tile_map_layer_path.set_cells_terrain_connect([best_shore_cell], 0, 0)


## Sample a biome-appropriate object at cell, guaranteeing zero overlap via WorldGrid
func _spawn_biome_object_at(cell: Vector2i) -> bool:
	if not world_grid.is_free(cell):
		return false
	var biome: WorldGrid.Biome = world_grid.get_biome(cell)
	var weights_dict: Dictionary = BIOME_OBJECT_WEIGHTS.get(biome, BIOME_OBJECT_WEIGHTS[WorldGrid.Biome.MEADOW])
	var obj_key: String = _sample_weighted_object(weights_dict)
	if obj_key == "None" or obj_key in excluded_objects:
		return false

	var size_tls: Vector2i = object_stats[obj_key].size_in_tiles
	if not world_grid.can_place_area(cell, size_tls, true):
		return false

	spawn_obj_at_pos(obj_key, cell)
	return true


func _sample_weighted_object(weights_dict: Dictionary) -> String:
	var roll: float = rng.randf()
	var accum: float = 0.0
	for key: String in weights_dict.keys():
		accum += float(weights_dict[key])
		if roll < accum:
			return key
	return "None"


func _spawn_land_decorations() -> void:
	@warning_ignore("narrowing_conversion")
	var target_count: int = land_decoration_density * world_grid.land_cells.size()
	for _i in range(target_count):
		var pos_tls: Vector2i = world_grid.get_random_free_land_cell(Vector2i.ONE, rng)
		if pos_tls == world_grid.invalid_cell():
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
	var target_count: int = WATER_DECORATION_DENSITY * world_grid.bounds.get_area() * 0.25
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


func _spawn_enemies() -> void:
	var spawned_enemy_cells: Dictionary = { }
	for _i in range(num_enemies):
		var pos_tls: Vector2i = world_grid.get_random_free_land_cell(Vector2i.ONE, rng)
		if pos_tls == world_grid.invalid_cell() or spawned_enemy_cells.has(pos_tls):
			continue
		spawned_enemy_cells[pos_tls] = true
		var pos_px := Vector2i(world_grid.cell_to_world_center(pos_tls))
		enemy_spawner.spawn_random_enemy(pos_px)


func _shuffle_cells(arr: Array[Vector2i]) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2i = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
