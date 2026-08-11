class_name WorldGeneration
extends Node

#@onready var tile_map_layer_grass: TileMapLayer = $"../TileMapLayer_Grass"
#@onready var tile_map_layer_fences: TileMapLayer = $"../TileMapLayer_Fences"
@onready var canvas_modulate_day_night_cycle: CanvasModulate = $"../CanvasModulate_DayNightCycle"
@onready var enemy_spawner: EnemySpawner = $"../EnemySpawner"
var level_transition_anim_player: AnimationPlayer

##### TILE MAP LAYERS #####
@onready var sprout_lands_tile_map: Node2D = $"../Background/SproutLandsTileMap"
@onready var tile_map_layer_grass: TileMapLayer = $"../Background/SproutLandsTileMap/Grass"
@onready var tile_map_layer_fences: TileMapLayer = $"../Background/SproutLandsTileMap/Fence"
@onready var tile_map_layer_stone: TileMapLayer = $"../Background/SproutLandsTileMap/Stone"
@onready var tile_map_layer_water: TileMapLayer = $"../Background/SproutLandsTileMap/Water"
@onready var tile_map_layer_soil: TileMapLayer = $"../Background/SproutLandsTileMap/Soil"
@onready var tile_map_layer_path: TileMapLayer = $"../Background/SproutLandsTileMap/Path"
@onready var tile_map_layer_bush: TileMapLayer = $"../Background/SproutLandsTileMap/Bush"
@onready var tile_map_layer_objects: TileMapLayer = $"../Background/SproutLandsTileMap/Objects"

## Main scene for an object
const BREAKABLE_OBJECT = preload("res://Objects/Objects/breakable_object.tscn")
## Object resources to use when instantiating a BreakableObject
const OBJECT_STATS: Dictionary = {
	"Tree": preload("res://Resources/ObjectStats/tree.tres"),
	"ChestFront": preload("res://Resources/ObjectStats/chest_front.tres"),
	"ChestSide": preload("res://Resources/ObjectStats/chest_side.tres"),
	"Well": preload("res://Resources/ObjectStats/well.tres"),
	"ChickenCoop": preload("res://Resources/ObjectStats/chicken_coop.tres"),
	"RockPile": preload("res://Resources/ObjectStats/rock_pile.tres"),
	"Pebble": preload("res://Resources/ObjectStats/pebble.tres"),
	"SmallStump": preload("res://Resources/ObjectStats/small_stump.tres"),
	"Boat": preload("res://Resources/ObjectStats/boat.tres"),
	"PicnicBlanket": preload("res://Resources/ObjectStats/picnic_blanket.tres"),
	"PicnicBasket": preload("res://Resources/ObjectStats/picnic_basket.tres"),
	"OrangeTree": preload("res://Resources/ObjectStats/orange_tree.tres"),
	"Workbench": preload("res://Resources/ObjectStats/workbench.tres"),
}

## Objects will be added to Main so y sort works
@onready var main_game_node: Node2D = $".."
## Reference to the player for resetting the world state
var player: Player

## Location of camera center, in pixel coordinates (i.e., half screen size)
var CAMERA_CENTER_PX: Vector2i
## Size of tileset tiles in pixels, e.g., 16
var TILESIZE_PX: Vector2i
## Location of camera center, in tiles
var CAMERA_CENTER_TLS: Vector2i
## Area visible at any one time, in tiles, which is smaller than CAMERA_CENTER_TLS
var VISIBLE_AREA_TLS: Vector2i
## Larger area full of water on the outskirts
var WATER_AREA_TLS: Vector2i


## Wrapper class for more semantic Map access.
class Map:
	## Map is 2D, but is stretched to 1d for easier storage
	var map_1d: Array[bool]
	var rows: int
	var cols: int
	var half_rows: int
	var half_cols: int
	var possible_spawn_cells: Array[Vector2i] # precomputed list of all possible cells an object can spawn on


	## Init map with all false. Cells will be set true to denote occupied.
	func _init(size: Vector2i) -> void:
		map_1d = []
		rows = size.x
		cols = size.y
		@warning_ignore("integer_division")
		half_rows = rows / 2
		@warning_ignore("integer_division")
		half_cols = cols / 2
		map_1d.resize(rows * cols)
		map_1d.fill(false)
		# populate possible spawn cells
		possible_spawn_cells = []
		@warning_ignore("integer_division")
		for r in range(-half_rows + 2, half_rows - 1):
			@warning_ignore("integer_division")
			for c in range(-half_cols + 2, half_cols - 1):
				possible_spawn_cells.append(Vector2i(r, c))
		# immediately mark area around the player's spawn as occupied so we don't end up spawning stuck in a tree
		# TODO this still doesn't seem to work...
		set_occ_in_area(Vector2i(-1, -1), Vector2i(3, 3))


	## Reset map by setting all cells back to false.
	func reset() -> void:
		map_1d.fill(false)


	## Access using shifted tile coords. where 0,0 is at the center, so
	## r in [-rows/2, rows/2], and c in [-cols/2, cols/2]
	## When checking if occupied, also return true if out of bounds
	func occ_at(r: int, c: int) -> bool:
		var r_trans: int = r + half_rows
		var c_trans: int = c + half_cols
		if r_trans < 0 or r_trans >= rows or c_trans < 0 or c_trans >= cols:
			#print("out of bounds: ", r, ", ", c)
			return true
		return map_1d[r_trans * cols + c_trans]


	## Set the value of a cell
	func set_val(r: int, c: int, val: bool) -> void:
		var r_trans: int = r + half_rows
		var c_trans: int = c + half_cols
		if r_trans < 0 or r_trans >= rows or c_trans < 0 or c_trans >= cols:
			return
		map_1d[r_trans * cols + c_trans] = val


	## Set a cell as occupied
	func set_occ(r: int, c: int) -> void:
		set_val(r, c, true)


	## Check if there are any occupied cells in a given area
	## @param pos (r,c) to check
	## @param size_tls (height,width) of area
	## @note if size_tls > (1,1), pos is the top-left cell
	func occ_in_area(pos: Vector2i, size_tls: Vector2i = Vector2i(1, 1)) -> bool:
		var r: int = pos.x
		var c: int = pos.y
		var h: int = size_tls.x
		var w: int = size_tls.y
		for dr in range(0, h):
			for dc in range(0, w):
				if occ_at(r + dr, c + dc):
					return true
		return false


	## Stamp a region as occupied
	## @param pos (r,c) to check
	## @param size_tls (height,width) of area
	## @note if size_tls > (1,1), pos is the top-left cell
	func set_occ_in_area(pos: Vector2i, size_tls: Vector2i = Vector2i(1, 1)) -> void:
		var r: int = pos.x
		var c: int = pos.y
		var h: int = size_tls.x
		var w: int = size_tls.y
		for dr in range(0, h):
			for dc in range(0, w):
				set_occ(r + dr, c + dc)


	## Find a random region of free cells of the given size.
	## size_tls: size of free area needed (default 1x1), to avoid overlap with other objects and map edges.
	##           if size > (1,1), returned coord will be for top-left of area.
	## mark_occ: whether to mark the area as occupied before returning.
	## returns coords of chosen cell, or ZERO if failed.
	## Note this assumes ZERO will never be a valid spawn location.
	func get_random_free_cell(size_tls: Vector2i = Vector2i(1, 1), mark_occ: bool = true) -> Vector2i:
		var pos_valid: bool = false
		var attempts: int = 5
		var pos_tls: Vector2i
		# Try to generate a random valid position
		while not pos_valid and attempts > 0:
			pos_tls = possible_spawn_cells.pick_random()
			# occupancy check will automatically handle necessary edge buffer
			pos_valid = not occ_in_area(pos_tls, size_tls)
			attempts -= 1
		if not pos_valid:
			#print("Reached max attempts trying to find random free cell, giving up")
			return Vector2i.ZERO
		if mark_occ:
			# Mark the region occupied
			set_occ_in_area(pos_tls, size_tls)
		return pos_tls

## Map is defined as 2D bool array, where true = occupied.
## This allows disconnected spawners to still avoid overlap.
var MAP_GRASS: Map
var MAP_WATER: Map

## Possible object keys and their chances to spawn at a random tile
var OBJ_WEIGHTS: Dictionary[String, float] = {
	"None": 0.0, # will be set to 1.0 - sum of other weights
	"Tree": 0.1,
	"OrangeTree": 0.01,
	"RockPile": 0.01,
	"Pebble": 0.02,
	"SmallStump": 0.02,
	"ChestFront": 0.001,
	"ChestSide": 0.001,
	#"PicnicBasket" : 0.001,  # only on blanket
}
var obj_keys: Array[String]
var obj_weights: PackedFloat32Array
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

## Spawn densities of non-interactive decoration sprites.
## We will attempt to spawn decor on this ratio of total free cells of specified type.
const GRASS_DECORATION_DENSITY: float = 0.1
const WATER_DECORATION_DENSITY: float = 0.1

## Number of enemies to spawn on grass tiles
const NUM_ENEMIES_TO_SPAWN: int = 20


func _ready() -> void:
	assert(level_transition_anim_player, "Must set MainGame.level_transition_anim_player before add_child")
	var total_weight: float = 0.0
	for w: float in OBJ_WEIGHTS.values():
		total_weight += w
	assert(total_weight <= 1.0, "Object spawn rates must sum to <= 1")
	# assign remaining weight to None
	OBJ_WEIGHTS["None"] = 1.0 - total_weight
	# save final arrays to use for sampling
	obj_keys = OBJ_WEIGHTS.keys()
	obj_weights = (OBJ_WEIGHTS.values())

	# set the physics collision for all layers
	for c in sprout_lands_tile_map.get_children(true):
		if c is TileMapLayer and c.tile_set.get_physics_layers_count() > 0:
			c.tile_set.set_physics_layer_collision_layer(0, 128)
			c.tile_set.set_physics_layer_collision_mask(0, 0)

	player = get_tree().get_first_node_in_group("player")
	canvas_modulate_day_night_cycle.reset()
	#main_game_node = get_tree().root.get_child(-1)
	# get size of camera window in tiles
	CAMERA_CENTER_PX = get_viewport().get_visible_rect().get_center()
	TILESIZE_PX = tile_map_layer_grass.tile_set.tile_size
	@warning_ignore("integer_division")
	CAMERA_CENTER_TLS = CAMERA_CENTER_PX / TILESIZE_PX
	@warning_ignore("integer_division")
	VISIBLE_AREA_TLS = CAMERA_CENTER_TLS / 2
	WATER_AREA_TLS = CAMERA_CENTER_TLS * 4
	# init the world map
	MAP_GRASS = Map.new(CAMERA_CENTER_TLS)
	MAP_WATER = Map.new(WATER_AREA_TLS)
	# clear anything done manually in the editor
	clear_world()
	# generate the initial world
	generate_world()
	# fade in from black
	level_transition_anim_player.play_backwards("fade_out")


## Reset the world to a fresh random state
func clear_and_generate_world() -> void:
	# disable player's processes so enemies can't kill player while it fades to black
	player.process_mode = Node.PROCESS_MODE_DISABLED
	# fade to black, wait before doing anything
	level_transition_anim_player.play("fade_out")
	await level_transition_anim_player.animation_finished
	# do the world resetting and regenerating
	clear_world()
	generate_world()
	# reset the screen tint
	canvas_modulate_day_night_cycle.reset()
	# put the player back at 0,0
	player.global_position = Vector2(0, 0)
	# re-enable the player's processes
	player.process_mode = Node.PROCESS_MODE_INHERIT
	# fade back from black, don't wait
	level_transition_anim_player.play_backwards("fade_out")


## Reset all tile layers and clear the world
func clear_world() -> void:
	for c in $"..".get_children(true):
		if c is TileMapLayer:
			c.clear()
	for c in sprout_lands_tile_map.get_children(true):
		if c is TileMapLayer:
			c.clear()
	for c in main_game_node.get_children():
		if c is BreakableObject or c is Enemy or c is ItemDrop:
			c.call_deferred("queue_free")
	for c in get_tree().root.get_children():
		if c is AoEDamage:
			c.call_deferred("queue_free")
	MAP_GRASS.reset()
	MAP_WATER.reset()
	enemy_spawner.reset(main_game_node)

#var fence_cells: Array[Vector2i] = []
#func _process(_delta: float) -> void:
#if randf() < 0.01 and not fence_cells.is_empty():
## remove a fence
#var cell: Vector2i = fence_cells.pick_random()
#tile_map_layer_fences.set_cell(cell, -1)
## TODO this does remove it, but does not update the neighbors' connection sprites
## TODO now how to detect when a particular tile was hit with the axe


## Generate tiles for the world, and randomly place objects and level transition
func generate_world() -> void:
	###### TILES ######
	var grass_cells: Array[Vector2i] = []
	var fence_cells: Array[Vector2i] = []
	var water_cells: Array[Vector2i] = []

	@warning_ignore("integer_division")
	var HALF_WATER_AREA_TLS: Vector2i = WATER_AREA_TLS / 2
	for r in range(-HALF_WATER_AREA_TLS.x, HALF_WATER_AREA_TLS.x + 1):
		for c in range(-HALF_WATER_AREA_TLS.y, HALF_WATER_AREA_TLS.y + 1):
			var cell: Vector2i = Vector2i(r, c)
			water_cells.append(cell) # Water behind all cells
			# On or inside border gets grass, otherwise water
			if abs(r) <= VISIBLE_AREA_TLS.x and abs(c) <= VISIBLE_AREA_TLS.y:
				grass_cells.append(cell)
				# Border rows/cols get fence (on top of grass)
				if abs(r) == VISIBLE_AREA_TLS.x or abs(c) == VISIBLE_AREA_TLS.y:
					fence_cells.append(cell)
				#elif randf() <= 0.01:  # random fence posts to look like tree stumps
				## TODO also spawn one of these on a tree's location when it's chopped down?
				#fence_cells.append(cell)

	# assign cells and generate tilemap, including collision
	# TODO MAP_GRASS.possible_spawn_cells is basically the same as grass_cells plus a border
	tile_map_layer_water.set_cells_terrain_connect(water_cells, 0, 0)
	tile_map_layer_grass.set_cells_terrain_connect(grass_cells, 0, 0)
	tile_map_layer_fences.set_cells_terrain_connect(fence_cells, 0, 0)

	###### OBJECTS ######
	# spawn the level transition
	spawn_obj_at_rand_pos("Well")
	# maybe spawn a chicken coop
	if randf() < 0.2:
		spawn_obj_at_rand_pos("ChickenCoop")
	if randf() < 1.0:
		spawn_obj_at_rand_pos("PicnicBlanket")
	if randf() < 1.0:
		spawn_obj_at_rand_pos("Workbench")

	# spawn docked boat on the south corner
	var boat_cell: Vector2i = Vector2i(VISIBLE_AREA_TLS.x + 2, VISIBLE_AREA_TLS.y + 1)
	MAP_WATER.set_occ_in_area(boat_cell, OBJECT_STATS["Boat"].size_in_tiles) # block off this spot
	var obj: BreakableObject = BREAKABLE_OBJECT.instantiate()
	obj.stats = OBJECT_STATS["Boat"]
	obj.global_position = boat_cell * TILESIZE_PX
	main_game_node.add_child.call_deferred(obj)

	# randomly spawn trees, chests, etc
	for cell in MAP_GRASS.possible_spawn_cells:
		spawn_rand_obj_at_pos(cell)

	# decorations on land
	@warning_ignore("narrowing_conversion")
	var NUM_GRASS_DECORATIONS_TO_SPAWN: int = GRASS_DECORATION_DENSITY * MAP_GRASS.possible_spawn_cells.size()
	#for pos_tls in MAP_GRASS.possible_spawn_cells:  # uncomment to fill all possible cells, for testing. (also disable previous spawn_obj_ calls above)
	#if MAP_GRASS.occ_in_area(pos_tls): continue
	for _i: int in range(NUM_GRASS_DECORATIONS_TO_SPAWN):
		var pos_tls: Vector2i = MAP_GRASS.get_random_free_cell()
		if pos_tls == Vector2i.ZERO:
			continue # failed to find a valid cell
		var atlas_coord := Vector2i(randi_range(0, 6), randi_range(0, 16))
		tile_map_layer_objects.set_cell(pos_tls, 0, atlas_coord)

	# decorations out on the water
	@warning_ignore("integer_division")
	MAP_WATER.set_occ_in_area(Vector2i.ZERO - CAMERA_CENTER_TLS / 2, CAMERA_CENTER_TLS + Vector2i(1, 1)) # block out middle area where there is not water
	@warning_ignore("narrowing_conversion")
	var NUM_WATER_DECORATIONS_TO_SPAWN: int = WATER_DECORATION_DENSITY * MAP_WATER.possible_spawn_cells.size()
	#for pos_tls in MAP_WATER.possible_spawn_cells:  # uncomment to fill all possible cells, for testing.
	#if MAP_WATER.occ_in_area(pos_tls): continue
	for _i in range(NUM_WATER_DECORATIONS_TO_SPAWN):
		var pos_tls: Vector2i = MAP_WATER.get_random_free_cell()
		if pos_tls == Vector2i.ZERO:
			continue # failed to find a valid cell
		var atlas_coord := Vector2i(randi_range(0, 13), randi_range(0, 2))
		tile_map_layer_objects.set_cell(pos_tls, 3, atlas_coord)

	###### ENEMIES ######
	# keep track of actual spawn locations to catch bugs for spawning enemies on top of each other
	var spawned_enemy_positions: Array[Vector2i] = []
	for _i in range(NUM_ENEMIES_TO_SPAWN):
		# check occupied so we don't spawn 2 enemies on top of each other, the collision freaks out
		var pos_tls: Vector2i = MAP_GRASS.get_random_free_cell()
		if pos_tls == Vector2i.ZERO:
			continue # failed to find a valid cell
		var pos_px: Vector2i = pos_tls * TILESIZE_PX
		assert(pos_px not in spawned_enemy_positions, "Attempting to spawn on enemy on top of another")
		spawned_enemy_positions.append(pos_px)
		enemy_spawner.spawn_random_enemy(pos_px)


## Spawn an object of the given type at the given location
## @param obj_key: Key in OBJECT_STATS
## @param pos_tls: Position as int coords on MAP_GRASS
func spawn_obj_at_pos(obj_key: String, pos_tls: Vector2i) -> void:
	assert(obj_key in OBJECT_STATS.keys())
	if obj_key == "None":
		return # spawn nothing
	if pos_tls == Vector2i.ZERO:
		return # failed to find a valid cell
	var obj: BreakableObject = BREAKABLE_OBJECT.instantiate()
	obj.stats = OBJECT_STATS[obj_key]
	# global position will be center of object, while pos_tls is the top-left. so, need to correct
	@warning_ignore("integer_division")
	var obj_center_tls: Vector2 = pos_tls + ((obj.stats.size_in_tiles - Vector2i(1, 1)) / 2)
	obj.global_position = obj_center_tls * Vector2(TILESIZE_PX)
	obj.global_position += TILESIZE_PX.x * Vector2(randf(), randf()) * 0.5 # perturb position randomly
	if obj_key == "PicnicBlanket":
		spawn_obj_at_pos("PicnicBasket", obj_center_tls) # spawn a basket on it
	if obj.stats.interact_behavior == ObjectStats.INTERACT_BEHAVIOR.TRIGGER_LEVEL_TRANSITION:
		obj.interaction_triggered.connect(clear_and_generate_world)
	main_game_node.add_child.call_deferred(obj)


## Spawn an object of the given type randomly on the map.
## @param obj_key: Key in OBJECT_STATS
func spawn_obj_at_rand_pos(obj_key: String) -> void:
	var size_tls: Vector2i = OBJECT_STATS[obj_key].size_in_tiles
	var pos_tls: Vector2i = MAP_GRASS.get_random_free_cell(size_tls)
	spawn_obj_at_pos(obj_key, pos_tls)


## Randomly sample an object (or more likely, nothing) on the given location
## @param pos_tls: Position as int coords on MAP_GRASS. If already occupied, does nothing.
## @return bool: whether an object was successfully spawned
func spawn_rand_obj_at_pos(pos_tls: Vector2i) -> bool:
	#if MAP_GRASS.occ_at(pos_tls.x, pos_tls.y): return false
	# Randomly sample an object
	var obj_key: String = obj_keys[rng.rand_weighted(obj_weights)]
	if obj_key == "None":
		return false # spawn nothing
	# Check if position works for this object's size
	if MAP_GRASS.occ_in_area(pos_tls, OBJECT_STATS[obj_key].size_in_tiles):
		print("failed to spawn ", obj_key, " at ", pos_tls, " since map area is not free")
		return false
	spawn_obj_at_pos(obj_key, pos_tls)
	# Mark the location as occupied
	MAP_GRASS.set_occ_in_area(pos_tls, OBJECT_STATS[obj_key].size_in_tiles)
	return true
