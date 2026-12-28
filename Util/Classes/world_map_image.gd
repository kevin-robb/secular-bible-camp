class_name WorldMapImage
extends RefCounted
## Dev tool: draws a generated level as an image, from its WorldGrid (console command "mapimage").
## Left half: biomes (BiomeStats.map_color). Right half: ground materials.
## Markers on both halves: enemies (red), transition objects like the well/boat (magenta), player (yellow).

const WATER_COLOR := Color(0.2, 0.4, 0.8)
const GROUND_COLORS: Dictionary[WorldGrid.GroundMaterial, Color] = {
	WorldGrid.GroundMaterial.GRASS: Color(0.55, 0.8, 0.35),
	WorldGrid.GroundMaterial.DARK_GRASS: Color(0.1, 0.45, 0.15),
	WorldGrid.GroundMaterial.SOIL: Color(0.6, 0.4, 0.2),
	WorldGrid.GroundMaterial.STONE: Color(0.6, 0.6, 0.6),
	WorldGrid.GroundMaterial.PATH: Color(0.9, 0.8, 0.5),
}
const ENEMY_COLOR := Color.RED
const TRANSITION_COLOR := Color.MAGENTA
const PLAYER_COLOR := Color.YELLOW
## Tiles of water kept around the land
const PADDING: int = 4
## Gap between the two halves, in tiles
const GAP: int = 4


## Render the level built by world_gen; each tile is cell_px x cell_px pixels
static func render(world_gen: WorldGeneration, cell_px: int = 4) -> Image:
	var grid: WorldGrid = world_gen.world_grid
	# crop to the land (plus padding)
	var area := Rect2i(Vector2i.ZERO, Vector2i.ONE)
	if not grid.land_cells.is_empty():
		area = Rect2i(grid.land_cells[0], Vector2i.ONE)
		for c in grid.land_cells:
			area = area.expand(c)
		area.size += Vector2i.ONE
	area = area.grow(PADDING).intersection(grid.bounds)
	var half_offset := Vector2i(area.size.x + GAP, 0)

	var image := Image.create_empty(area.size.x * 2 + GAP, area.size.y, false, Image.FORMAT_RGB8)
	image.fill(WATER_COLOR)
	for c in grid.land_cells:
		var p: Vector2i = c - area.position
		var biome: BiomeStats = world_gen.get_biome_stats(c)
		image.set_pixelv(p, biome.map_color if biome else Color.BLACK)
		image.set_pixelv(p + half_offset, GROUND_COLORS.get(grid.get_ground(c), Color.BLACK))
	# gap between the halves
	image.fill_rect(Rect2i(area.size.x, 0, GAP, area.size.y), Color(0.1, 0.1, 0.1))

	var markers: Array = [] # [cell, color], drawn after scaling so they stay visible
	for node in world_gen.main_game_node.get_children():
		if node is Entity and node.stats and not node.is_queued_for_deletion():
			if node.level_transition:
				markers.append([grid.world_to_cell(node.global_position), TRANSITION_COLOR])
			elif node.stats.can_move:
				markers.append([grid.world_to_cell(node.global_position), ENEMY_COLOR])
	var player: Node2D = world_gen.get_tree().get_first_node_in_group("player")
	if player:
		markers.append([grid.world_to_cell(player.global_position), PLAYER_COLOR])

	image.resize(image.get_width() * cell_px, image.get_height() * cell_px, Image.INTERPOLATE_NEAREST)
	var size: int = maxi(cell_px, 3)
	for m: Array in markers:
		var cell: Vector2i = m[0]
		if not area.has_point(cell):
			continue
		for offset: Vector2i in [Vector2i.ZERO, half_offset]:
			@warning_ignore("integer_division")
			var center: Vector2i = (cell - area.position + offset) * cell_px + Vector2i.ONE * (cell_px / 2)
			@warning_ignore("integer_division")
			image.fill_rect(Rect2i(center - Vector2i.ONE * (size / 2), Vector2i.ONE * size), m[1])
	return image


## Lines explaining the colors, for printing alongside the image
static func legend(world_gen: WorldGeneration) -> PackedStringArray:
	var lines := PackedStringArray(["Left: biomes   Right: ground   (each tile = one cell)"])
	var biome_names := PackedStringArray()
	for b in world_gen._biomes:
		if b:
			biome_names.append("%s #%s" % [b.get_display_name(), b.map_color.to_html(false)])
	lines.append("Biomes: " + ", ".join(biome_names))
	var ground_names := PackedStringArray()
	for g in GROUND_COLORS:
		ground_names.append("%s #%s" % [WorldGrid.GroundMaterial.find_key(g).capitalize(), GROUND_COLORS[g].to_html(false)])
	lines.append("Ground: " + ", ".join(ground_names))
	lines.append("Markers: enemies red, transitions (well, boat, ...) magenta, player yellow")
	return lines
