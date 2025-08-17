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


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	canvas_modulate_day_night_cycle.visible = true
	main_node = get_tree().root.get_child(-1)
	# clear anything done manually in the editor
	clear_world()
	# get size of camera window in tiles
	CAMERA_CENTER_PX = get_viewport().get_visible_rect().get_center()
	TILESIZE_PX = tile_map_layer_grass.tile_set.tile_size
	CAMERA_CENTER_TLS = CAMERA_CENTER_PX / TILESIZE_PX
	VISIBLE_AREA_TLS = CAMERA_CENTER_TLS / 2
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
	var well: BreakableObject = OBJECT_SCENES["Well"].instantiate()
	var buf_x: int = 3 # tile buffer away from edges
	var buf_y: int = 2 # tile buffer away from edges
	well.global_position = Vector2i(randi_range(-grass_fill_x + buf_x, grass_fill_x - buf_x - 1), 
									randi_range(-grass_fill_y + buf_y, grass_fill_y - buf_y - 1)) * TILESIZE_PX
	well.interaction_triggered.connect(clear_and_generate_world)
	main_node.add_child.call_deferred(well)

## Spawn an object on the given location
func spawn_object(pos: Vector2) -> void:
	var obj_type: String = "Tree"
	if randf() < 0.1:
		obj_type = "Chest" + ("Front" if randf() < 0.5 else "Side")
	var obj: BreakableObject = OBJECT_SCENES[obj_type].instantiate()
	obj.global_position = pos
	main_node.add_child.call_deferred(obj)
