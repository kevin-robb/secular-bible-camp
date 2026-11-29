class_name WorldGridVisualizer
extends CanvasLayer
## Debug overlay for a WorldGrid: draws cell occupancy and any active entity paths.
## Toggle with the "dev_toggle_world_grid" action (requires GlobalSettings.DEVELOPER_MODE),
## or the "worldviz [on|off]" dev console command.
## Lives on its own CanvasLayer (following the viewport) so CanvasModulate day/night tinting doesn't affect it.

## Group that path-following states join while they have an active path.
## Members must implement `get_debug_path() -> PackedVector2Array` (world-space, starting at the entity).
## Optional: `get_debug_path_color() -> Color` (defaults to COLOR_PATH), and
## `get_debug_probe_cells() -> Array[Vector2i]` to outline cells being tested (e.g. wander lookahead).
const PATH_SOURCE_GROUP: StringName = &"world_grid_path_source"
## Group the visualizer itself joins, e.g. so the options menu can hide it when developer mode is turned off
const GROUP: StringName = &"world_grid_visualizer"
const CONSOLE_USAGE: String = "worldviz [on|off]"

const COLOR_FREE := Color(0.1, 0.9, 0.2, 0.25)
const COLOR_SOFT := Color(1.0, 0.55, 0.0, 0.35) # occupied, but walkable
const COLOR_SOLID := Color(0.95, 0.1, 0.1, 0.4) # occupied, blocks pathfinding
const COLOR_WATER := Color(0.2, 0.4, 1.0, 0.15) # not occupied, but not walkable
const COLOR_GRID_LINE := Color(0, 0, 0, 0.15)
const COLOR_PATH := Color(0.0, 1.0, 1.0, 0.9)
const COLOR_PATH_TARGET := Color(1.0, 1.0, 0.0, 0.9)
const COLOR_WANDER := Color(1.0, 0.3, 1.0, 0.9)
const PATH_WIDTH: float = 1.5

var world_grid: WorldGrid
var _canvas: Node2D


func _init(p_world_grid: WorldGrid = null) -> void:
	world_grid = p_world_grid
	name = "WorldGridVisualizer"
	layer = GlobalSettings.CANVAS_LAYER_DEBUG_OVERLAY # below the HUD and menus
	follow_viewport_enabled = true
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS # keep drawing (and toggleable) while paused
	_canvas = Node2D.new()
	_canvas.draw.connect(_on_canvas_draw)
	add_child(_canvas)


func _input(event: InputEvent) -> void:
	if not GlobalSettings.DEVELOPER_MODE or DisplayManager.console_is_open:
		return
	if event.is_action_pressed("dev_toggle_world_grid"):
		set_enabled(not visible)


func _ready() -> void:
	add_to_group(GROUP)
	set_process(visible)
	Console.add_command("worldviz", console_worldviz, ["state"], 0, "Toggle the world grid / path debug overlay (same as the V key)")


func _exit_tree() -> void:
	Console.remove_command("worldviz")


func set_enabled(on: bool) -> void:
	visible = on
	set_process(on)
	_canvas.queue_redraw()
	Console.print_line("World Grid Debug Draw: " + str(on))


## Console command: "worldviz" toggles, "worldviz on|off" sets it
func console_worldviz(state_param: String) -> void:
	if state_param in ["h", "help"]:
		Console.print_line("Usage: " + CONSOLE_USAGE)
		return
	var state: int = GlobalSettings.parse_console_toggle(state_param, visible, CONSOLE_USAGE)
	if state != -1:
		set_enabled(state == 1)


func _process(_delta: float) -> void:
	_canvas.queue_redraw()


func _on_canvas_draw() -> void:
	if not world_grid:
		return
	_draw_cells()
	_draw_paths()


## Draw only the cells currently on screen.
func _draw_cells() -> void:
	var view_rect: Rect2 = _get_visible_world_rect()
	var ts := Vector2(world_grid.tile_size)
	var first: Vector2i = world_grid.world_to_cell(view_rect.position)
	var last: Vector2i = world_grid.world_to_cell(view_rect.end)
	var cell_rect := Rect2i(first, last - first + Vector2i.ONE).intersection(world_grid.bounds)

	for y in range(cell_rect.position.y, cell_rect.end.y):
		for x in range(cell_rect.position.x, cell_rect.end.x):
			var cell := Vector2i(x, y)
			var color: Color
			match world_grid.get_occupancy(cell):
				WorldGrid.OccupancyType.SOLID:
					color = COLOR_SOLID
				WorldGrid.OccupancyType.SOFT:
					color = COLOR_SOFT
				_:
					color = COLOR_WATER if world_grid.is_water(cell) else COLOR_FREE
			var r := Rect2(Vector2(cell) * ts, ts)
			_canvas.draw_rect(r, color, true)
			_canvas.draw_rect(r, COLOR_GRID_LINE, false, 1.0)


func _draw_paths() -> void:
	var ts := Vector2(world_grid.tile_size)
	for source: Node in get_tree().get_nodes_in_group(PATH_SOURCE_GROUP):
		if not source.has_method("get_debug_path"):
			continue
		var color: Color = source.call("get_debug_path_color") if source.has_method("get_debug_path_color") else COLOR_PATH

		if source.has_method("get_debug_probe_cells"):
			var cells: Array[Vector2i] = source.call("get_debug_probe_cells")
			for cell in cells:
				var probe_color: Color = color if world_grid.is_walkable(cell) else COLOR_SOLID
				_canvas.draw_rect(Rect2(Vector2(cell) * ts, ts), probe_color, false, 1.0)

		var path: PackedVector2Array = source.call("get_debug_path")
		if path.size() < 2:
			continue
		_canvas.draw_polyline(path, color, PATH_WIDTH)
		for i in range(1, path.size() - 1):
			_canvas.draw_circle(path[i], 1.5, color)
		_canvas.draw_circle(path[path.size() - 1], 3.0, COLOR_PATH_TARGET)


func _get_visible_world_rect() -> Rect2:
	var vp: Viewport = get_viewport()
	var inv: Transform2D = vp.get_canvas_transform().affine_inverse()
	var screen := Rect2(Vector2.ZERO, vp.get_visible_rect().size)
	# Transform corners into world space (handles camera zoom/offset)
	var a: Vector2 = inv * screen.position
	var b: Vector2 = inv * screen.end
	return Rect2(a.min(b), (b - a).abs())
