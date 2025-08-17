class_name WorldGeneration extends Node

@onready var tile_map_layer_grass: TileMapLayer = $"../TileMapLayer_Grass"
@onready var tile_map_layer_fences: TileMapLayer = $"../TileMapLayer_Fences"
@onready var canvas_modulate_day_night_cycle: CanvasModulate = $"../../CanvasModulate_DayNightCycle"
@onready var level_transition_anim_player: AnimationPlayer = $"../LevelTransitionFade/AnimationPlayer"

const OBJECT_SCENES: Dictionary = {
	"Tree" : preload("res://Objects/Objects/Specific/tree.tscn"),
	"ChestFront" : preload("res://Objects/Objects/Specific/chest_front.tscn"),
	"ChestSide" : preload("res://Objects/Objects/Specific/chest_side.tscn"),
	"Well" : preload("res://Objects/Objects/Specific/well.tscn"),
}

## Objects will be added to Main so y sort works
var main_node: Node2D
## Reference to the player for resetting the world state
var player : Player

## Location of camera center, in pixel coordinates (i.e., half screen size)
var CAMERA_CENTER_PX: Vector2i
## Size of tileset tiles in pixels, e.g., 16
var TILESIZE_PX: Vector2i
## Location of camera center, in tiles
var CAMERA_CENTER_TLS: Vector2i
## Area visible at any one time, in tiles, which is smaller than CAMERA_CENTER_TLS
var VISIBLE_AREA_TLS: Vector2i

## Wrapper class for more semantic Map access.
class Map:
	## Map is 2D, but is stretched to 1d for easier storage
	var map_1d: Array[bool]
	var rows: int
	var cols: int
	## Init map with all false. Cells will be set true to denote occupied.
	func _init(size: Vector2i) -> void:
		map_1d = []
		rows = size.x
		cols = size.y
		map_1d.resize(rows * cols)
		map_1d.fill(false)
	## Reset map by setting all cells back to false.
	func reset() -> void:
		map_1d.fill(false)
	## Access using shifted tile coords. where 0,0 is at the center, so
	## r in [-rows/2, rows/2], and c in [-cols/2, cols/2]
	## When checking if occupied, also return true if out of bounds
	func occ_at(r: int, c: int) -> bool:
		var r_trans: int = r + rows/2
		var c_trans: int = c + cols/2
		if r_trans < 0 or r_trans >= rows or c_trans < 0 or c_trans >= cols:
			return true
		return map_1d[r_trans * cols + c_trans]
	func set_val(r: int, c: int, val: bool) -> void:
		var r_trans: int = r + rows/2
		var c_trans: int = c + cols/2
		if r_trans < 0 or r_trans >= rows or c_trans < 0 or c_trans >= cols:
			return
		map_1d[r_trans * cols + c_trans] = val
	func set_occ(r: int, c: int) -> void:
		set_val(r, c, true)
	# Check if there are any occupied cells in a given area
	func occ_in_area(pos: Vector2i, size: Vector2i) -> bool:
		var r = pos.x
		var c = pos.y
		var rr = floor(size.x / 2)
		var rc = floor(size.y / 2)
		## TODO handle neg to pos for dr, handle position in middle, incl for even sizes
		for dr in range(-rr, rr):
			for dc in range(-rc, rc):
				if occ_at(r+dr, c+dc):
					return true
		return false
	func set_occ_in_area(pos: Vector2i, size: Vector2i) -> void:
		var r = pos.x
		var c = pos.y
		var rr = floor(size.x / 2)
		var rc = floor(size.y / 2)
		## TODO handle neg to pos for dr, handle position in middle, incl for even sizes
		for dr in range(-rr, rr):
			for dc in range(-rc, rc):
				set_occ(r+dr, c+dc)

## Map is defined as 2D bool array, where true = occupied.
## This allows disconnected spawners to still avoid overlap.
var MAP: Map

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	canvas_modulate_day_night_cycle.visible = true
	main_node = get_tree().root.get_child(-1)
	# get size of camera window in tiles
	CAMERA_CENTER_PX = get_viewport().get_visible_rect().get_center()
	TILESIZE_PX = tile_map_layer_grass.tile_set.tile_size
	CAMERA_CENTER_TLS = CAMERA_CENTER_PX / TILESIZE_PX
	VISIBLE_AREA_TLS = CAMERA_CENTER_TLS / 2
	# init the world map
	MAP = Map.new(VISIBLE_AREA_TLS)
	# clear anything done manually in the editor
	clear_world()
	# generate the initial world
	generate_world()

## Reset the world to a fresh random state
func clear_and_generate_world() -> void:
	# fade to black, wait before doing anything
	level_transition_anim_player.play("fade_out")
	await level_transition_anim_player.animation_finished
	# do the world resetting and regenerating
	clear_world()
	generate_world()
	# put the player back at 0,0
	player.global_position = Vector2(0, 0)
	# fade back from black, don't wait
	level_transition_anim_player.play_backwards("fade_out")

## Reset all tile layers and clear the world
func clear_world() -> void:
	for c in $"..".get_children(true):
		if c is TileMapLayer:
			c.clear()
	for c in main_node.get_children():
		if c is BreakableObject or c is Enemy or c is ItemDrop:
			c.call_deferred("queue_free")
	MAP.reset()

## Generate tiles for the world, and randomly place objects and level transition
func generate_world() -> void:
	# fill camera size with grass tiles. note 0,0 = center (player spawn location)
	var grass_fill_x: int = VISIBLE_AREA_TLS.x
	var grass_fill_y: int = VISIBLE_AREA_TLS.y
	var grass_cells: Array[Vector2i] = []
	for r in range(-grass_fill_x, grass_fill_x):
		for c in range(-grass_fill_y, grass_fill_y):
			if abs(r) < grass_fill_x - 1 and abs(c) < grass_fill_y - 1 and randf() < 0.1:
				# random chance to spawn a tree here
				spawn_object(Vector2i(r, c) * TILESIZE_PX)
			grass_cells.append(Vector2i(r, c))
	tile_map_layer_grass.set_cells_terrain_connect(grass_cells, 0, 0)
	# fence on border cells
	var fence_cells: Array[Vector2i] = []
	for r in range(-grass_fill_x, grass_fill_x):
		fence_cells.append(Vector2i(r, -grass_fill_y))
		fence_cells.append(Vector2i(r, grass_fill_y - 1))
	for c in range(-grass_fill_y, grass_fill_y):
		fence_cells.append(Vector2i(-grass_fill_x, c))
		fence_cells.append(Vector2i(grass_fill_x - 1, c))
	tile_map_layer_fences.set_cells_terrain_connect(fence_cells, 1, 0)
	# spawn the level transition
	spawn_rand("Well", Vector2i(2,3), Vector2i(3,3))

## Spawn an object of the given type randomly on the map.
## edge_buf gives (dr, dc) for min distance from map edges.
## size_tls gives radii (rr, rc) to mark tiles occupied, to avoid overlap with other objs.
func spawn_rand(obj_key:String, edge_buf:Vector2i, size_tls:Vector2i) -> void:
	var pos_valid: bool = false
	var attempts: int = 5
	var pos_tls: Vector2i 
	# Try to generate a random valid position
	while not pos_valid and attempts > 0:
		pos_tls = Vector2i(randi_range(-MAP.rows + edge_buf.x, MAP.rows - edge_buf.x - 1), 
						   randi_range(-MAP.cols + edge_buf.y, MAP.cols - edge_buf.y - 1))
		pos_valid = MAP.occ_in_area(pos_tls, size_tls)
		attempts -= 1
	if not pos_valid:
		print("Reached max attempts trying to spawn " + obj_key + ", giving up")
		return
	# Mark the region occupied
	MAP.set_occ_in_area(pos_tls, size_tls)
	# Setup the actual object
	var obj: BreakableObject = OBJECT_SCENES[obj_key].instantiate()
	obj.global_position = pos_tls * TILESIZE_PX
	## TODO only need to do this for Well
	obj.interaction_triggered.connect(clear_and_generate_world)
	main_node.add_child.call_deferred(obj)

## Spawn an object on the given location
func spawn_object(pos: Vector2) -> void:
	var obj_type: String = "Tree"
	if randf() < 0.1:
		obj_type = "Chest" + ("Front" if randf() < 0.5 else "Side")
	var obj: BreakableObject = OBJECT_SCENES[obj_type].instantiate()
	obj.global_position = pos
	main_node.add_child.call_deferred(obj)
