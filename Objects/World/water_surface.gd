class_name WaterSurface
extends Node2D
## The water around the island, drawn as a single rectangle. Having a tile for each cell of it made up most of the time
## it took to load a level.

## Area to cover [px]
var area: Rect2:
	set(value):
		area = value
		queue_redraw()


func _draw() -> void:
	draw_rect(area, Color.WHITE)
