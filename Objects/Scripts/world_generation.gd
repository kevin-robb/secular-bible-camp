extends Node
#
### Database of all objects with their settings
#@export var object_db: Dictionary[String, ObjectStats]

@onready var tile_map_layer_blue_dungeon: TileMapLayer = $"../TileMapLayer_BlueDungeon"
@onready var tile_map_layer_grass: TileMapLayer = $"../TileMapLayer_Grass"
@onready var tile_map_layer_fences: TileMapLayer = $"../TileMapLayer_Fences"
@onready var canvas_modulate_day_night_cycle: CanvasModulate = $"../../CanvasModulate_DayNightCycle"

#const BREAKABLE_OBJECT = preload("res://Objects/Scenes/breakable_object.tscn")

const OBJECT_SCENES: Dictionary = {
	"Tree" : preload("res://Objects/Scenes/Objects/tree.tscn"),
	"ChestFront" : preload("res://Objects/Scenes/Objects/chest_front.tscn"),
	"ChestSide" : preload("res://Objects/Scenes/Objects/chest_side.tscn"),
}

## Objects will be added to Main so y sort works
var main_node: Node2D

func _ready() -> void:
	canvas_modulate_day_night_cycle.visible = true
	main_node = get_tree().root.get_child(-1)
	# clear anything done manually in the editor
	tile_map_layer_blue_dungeon.clear()
	tile_map_layer_grass.clear()
	tile_map_layer_fences.clear()
	# get size of camera window in tiles
	#var screen_size_px: Vector2i = get_viewport().get_visible_rect().size
	var camera_center_px: Vector2i = get_viewport().get_visible_rect().get_center()
	var tilesize_px: Vector2i = tile_map_layer_grass.tile_set.tile_size
	var camera_center_tiles: Vector2i = camera_center_px / tilesize_px
	# fill camera size with grass tiles. note 0,0 = center (player spawn location)
	var grass_cells: Array[Vector2i] = []
	for r in range(-camera_center_tiles.x, camera_center_tiles.x):
		for c in range(-camera_center_tiles.y, camera_center_tiles.y):
			if abs(r) < camera_center_tiles.x - 1 and abs(c) < camera_center_tiles.y - 1 and randf() < 0.1:
				# random chance to spawn a tree here
				spawn_object(Vector2i(r, c) * tilesize_px)
			grass_cells.append(Vector2i(r, c))
	tile_map_layer_grass.set_cells_terrain_connect(grass_cells, 0, 0)
	# fence on border cells
	var fence_cells: Array[Vector2i] = []
	for r in range(-camera_center_tiles.x, camera_center_tiles.x):
		fence_cells.append(Vector2i(r, -camera_center_tiles.y))
		fence_cells.append(Vector2i(r, camera_center_tiles.y - 1))
	for c in range(-camera_center_tiles.y, camera_center_tiles.y):
		fence_cells.append(Vector2i(-camera_center_tiles.x, c))
		fence_cells.append(Vector2i(camera_center_tiles.x - 1, c))
	tile_map_layer_fences.set_cells_terrain_connect(fence_cells, 1, 0)
	

## Spawn an object on the given location
func spawn_object(pos: Vector2) -> void:
	var obj_type: String = "Tree"
	if randf() < 0.01:
		obj_type = "Chest" + ("Front" if randf() < 0.5 else "Side")
	var obj: BreakableObject = OBJECT_SCENES[obj_type].instantiate()
	obj.global_position = pos
	main_node.add_child.call_deferred(obj)
