extends Node
## Autoload that owns the look of all text in the game: which font, and how big.
##
## - The font and base size are applied to Godot's default theme, which every Control falls back to.
##   So don't set a font on a node, theme, or LabelSettings, or it will ignore the player's choice.
## - Font sizes set on a node (theme_override_font_sizes/font_size) are treated as the "Medium" size,
##   and scaled automatically when the node enters the tree and whenever the setting changes.
##   LabelSettings sizes are NOT scaled; use theme overrides (including for outlines/colors) instead.
## - Labels with a drop shadow (e.g. from main_theme.tres) count as in-game text drawn over the world,
##   and get the player's choice of drop shadow, stroke, or neither. The shadow's color is used for
##   the stroke too. Labels without a shadow (menus, titles, dark text on speech bubbles) are left alone.
## - Text drawn inside fixed-size art can set META_FIT_WIDTH (and META_FIT_TEXT, the widest text it
##   will show) in its scene, to shrink as needed rather than overflow.

## Emitted after the font, size, or outline has been applied everywhere
signal style_changed

const CONFIG_SECTION: StringName = &"interface"
const SPROUT_FONTS: String = "res://Assets/SproutLands/ui_pack_premium/fonts/font_files_ttf/"
## Pixel font with every common character; fills in for those missing from other pixel fonts
const PIXEL_FALLBACK: String = "res://UI/Font/Silkscreen-Regular.ttf"
const PIXEL_FALLBACK_SIZE: int = 8

## Font styles in display order; add new ones here. Keys are saved in settings.ini.
## - name: shown in the menu
## - path: font file ("" for the engine's default font)
## - system: (instead of path) names of installed fonts to try, in order
## - pixel_size: (pixel fonts only) font size at which one pixel of the font is one pixel on screen.
##   Only multiples of it are used, without anti-aliasing, so every pixel of the font stays square.
##   Characters missing from the font come from PIXEL_FALLBACK.
const FONT_STYLES: Dictionary[String, Dictionary] = {
	"normal": { "name": "Normal", "path": "" },
	"pixel": { "name": "Pixel", "path": SPROUT_FONTS + "pixelfont_2_5x5_sproutlands.ttf", "pixel_size": 8 },
	"pixel_short": { "name": "Pixel Short", "path": SPROUT_FONTS + "pixelfont_1_5x4_sproutlands.ttf", "pixel_size": 8 },
	"pixel_wide": { "name": "Pixel Wide", "path": SPROUT_FONTS + "pixelfont_3_7x5_sproutlands.ttf", "pixel_size": 8 },
	"pixel_bold": { "name": "Pixel Bold", "path": SPROUT_FONTS + "pixelfont_4_7x7_sproutlands.ttf", "pixel_size": 9 },
	"pixel_tall": { "name": "Pixel Tall", "path": SPROUT_FONTS + "pixelfont_7_8x14_sproutlands.ttf", "pixel_size": 18 },
	"pixel_classic": { "name": "Pixel Classic", "path": PIXEL_FALLBACK, "pixel_size": PIXEL_FALLBACK_SIZE },
	# TODO replace "system" with the "path" of a font in Assets/, so it looks the same on every computer
	"script": { "name": "Script", "system": ["Z003", "URW Chancery L", "Apple Chancery", "Snell Roundhand", "Segoe Script", "Lucida Handwriting", "cursive"] },
}
const DEFAULT_FONT_STYLE: String = "pixel"
const DEFAULT_TITLE_FONT_STYLE: String = "script"
## Compact pixel fonts to use instead, where a pixel font is too big for the space even at its smallest
const COMPACT_FONT_STYLES: Array[String] = ["pixel", "pixel_short"]

## Font sizes in display order, as multipliers. Keys are saved in settings.ini.
## Pixel fonts can only grow in whole steps, so they have their own multipliers that land on them.
const FONT_SIZES: Dictionary[String, Dictionary] = {
	"small": { "name": "Small", "scale": 0.75, "pixel_scale": 0.5 },
	"medium": { "name": "Medium", "scale": 1.0, "pixel_scale": 1.0 },
	"large": { "name": "Large", "scale": 1.25, "pixel_scale": 1.5 },
	"huge": { "name": "Huge", "scale": 1.5, "pixel_scale": 2.0 },
}
const DEFAULT_FONT_SIZE: String = "medium"

## Ways to make in-game text stand out from the world, in display order. Keys are saved in settings.ini.
const TEXT_OUTLINES: Dictionary[String, Dictionary] = {
	"shadow": { "name": "Drop Shadow" },
	"stroke": { "name": "Stroke" },
	"none": { "name": "None" },
}
const DEFAULT_TEXT_OUTLINE: String = "stroke"
## Stroke thickness (outline_size) as a fraction of the font size
const STROKE_RATIO: float = 0.25

## Metadata: widest this text may be [px, unscaled]; its font shrinks to fit
const META_FIT_WIDTH: StringName = &"ui_fit_width"
## Metadata: text to measure for META_FIT_WIDTH (default: the text it has when applied)
const META_FIT_TEXT: StringName = &"ui_fit_text"
## Metadata: set to true on a Label to use the title font instead
const META_TITLE: StringName = &"ui_title"
## Metadata set by this script: a node's original ("Medium") font size
const META_BASE_SIZE: StringName = &"ui_base_font_size"
## Metadata set by this script: the font style a node uses, if it isn't always font_style
const META_STYLE: StringName = &"ui_font_style"
## Metadata set by this script: a label's original shadow color
const META_BASE_SHADOW: StringName = &"ui_base_shadow_color"

## Key in FONT_STYLES. Setting it applies it and saves to settings.ini.
var font_style: String = DEFAULT_FONT_STYLE:
	set(value):
		font_style = value if FONT_STYLES.has(value) else DEFAULT_FONT_STYLE
		ConfigFileHandler.save_setting(CONFIG_SECTION, "font_style", font_style)
		_apply()
## Key in FONT_STYLES, for big titles (nodes with META_TITLE). Setting it applies it and saves to settings.ini.
var title_font_style: String = DEFAULT_TITLE_FONT_STYLE:
	set(value):
		title_font_style = value if FONT_STYLES.has(value) else DEFAULT_TITLE_FONT_STYLE
		ConfigFileHandler.save_setting(CONFIG_SECTION, "title_font_style", title_font_style)
		_apply()
## Key in FONT_SIZES. Setting it applies it and saves to settings.ini.
var font_size: String = DEFAULT_FONT_SIZE:
	set(value):
		font_size = value if FONT_SIZES.has(value) else DEFAULT_FONT_SIZE
		ConfigFileHandler.save_setting(CONFIG_SECTION, "font_size", font_size)
		_apply()
## Key in TEXT_OUTLINES. Setting it applies it and saves to settings.ini.
var text_outline: String = DEFAULT_TEXT_OUTLINE:
	set(value):
		text_outline = value if TEXT_OUTLINES.has(value) else DEFAULT_TEXT_OUTLINE
		ConfigFileHandler.save_setting(CONFIG_SECTION, "text_outline", text_outline)
		_apply()

## Material for UI in the world that should stay readable in the dark
var _unlit_material := CanvasItemMaterial.new()
## The font currently in use
var font: Font
## The engine's own default font and size, from before we replaced them
var _engine_font: Font
var _engine_font_size: int
## Fonts already set up, by style key
var _fonts: Dictionary[String, Font] = { }


func _ready() -> void:
	_unlit_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	ignore_lighting(InteractionManager)
	var theme: Theme = ThemeDB.get_default_theme()
	_engine_font = theme.default_font if theme.default_font else ThemeDB.fallback_font
	_engine_font_size = theme.default_font_size if theme.default_font_size > 0 else ThemeDB.fallback_font_size
	get_tree().node_added.connect(_on_node_added)
	var saved_style: String = str(ConfigFileHandler.load_setting(CONFIG_SECTION, "font_style", DEFAULT_FONT_STYLE))
	var saved_size: String = str(ConfigFileHandler.load_setting(CONFIG_SECTION, "font_size", DEFAULT_FONT_SIZE))
	var saved_outline: String = str(ConfigFileHandler.load_setting(CONFIG_SECTION, "text_outline", DEFAULT_TEXT_OUTLINE))
	var saved_title: String = str(ConfigFileHandler.load_setting(CONFIG_SECTION, "title_font_style", DEFAULT_TITLE_FONT_STYLE))
	if saved_size != font_size:
		font_size = saved_size
	if saved_style != font_style:
		font_style = saved_style
	if saved_title != title_font_style:
		title_font_style = saved_title
	if saved_outline != text_outline:
		text_outline = saved_outline
	_apply()


## Make a node and its children ignore night and darkness, for UI that's drawn in the world
## (dialog, popups, prompts). Doesn't replace existing materials.
func ignore_lighting(node: Node) -> void:
	if node is CanvasItem and not (node as CanvasItem).material:
		(node as CanvasItem).material = _unlit_material
	for c in node.get_children():
		ignore_lighting(c)


## Convert a "Medium" font size to the size to use for a style (default: the current one), at the
## current size setting
func scaled_size(base_size: int, style: String = font_style) -> int:
	var pixel_size: int = FONT_STYLES[style].get("pixel_size", 0)
	if pixel_size == 0:
		return maxi(1, roundi(base_size * float(FONT_SIZES[font_size].scale)))
	return pixel_size * maxi(1, roundi(base_size * float(FONT_SIZES[font_size].pixel_scale) / pixel_size))


## Convert the maximum width of a text box, widening it for larger text so it doesn't get too tall
func scaled_text_width(base_width: int) -> int:
	return roundi(base_width * clampf(float(scaled_size(_engine_font_size)) / _engine_font_size, 1.0, 1.75))


func _apply() -> void:
	if not _engine_font:
		return # not ready yet
	font = _get_font(font_style)
	var theme: Theme = ThemeDB.get_default_theme()
	theme.default_font = font
	theme.default_font_size = scaled_size(_engine_font_size)
	# used by anything drawing text without a theme
	ThemeDB.fallback_font = font
	ThemeDB.fallback_font_size = theme.default_font_size
	_apply_to_tree(get_tree().root)
	style_changed.emit()


## Load and set up the font for a style (once)
func _get_font(style: String) -> Font:
	if _fonts.has(style):
		return _fonts[style]
	var info: Dictionary = FONT_STYLES[style]
	var pixel_size: int = info.get("pixel_size", 0)
	var out: Font = _engine_font
	if info.has("system"):
		var system_font := SystemFont.new()
		system_font.font_names = PackedStringArray(info.system)
		system_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		out = system_font
	elif info.path:
		if ResourceLoader.exists(info.path):
			out = load(info.path)
		else:
			# the Assets submodule is private, so it might not be there
			push_warning("Missing font for style '%s': %s" % [style, info.path])
			out = load(PIXEL_FALLBACK) if pixel_size else _engine_font
	if pixel_size and out is FontFile:
		_setup_pixel_font(out as FontFile, pixel_size)
	_fonts[style] = out
	return out


## Make a pixel font render sharply, and fill in its missing characters
func _setup_pixel_font(file: FontFile, pixel_size: int) -> void:
	file.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	file.hinting = TextServer.HINTING_NONE
	file.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	if file.resource_path == PIXEL_FALLBACK:
		file.fallbacks = [_engine_font] as Array[Font]
		return
	var fallback_file: FontFile = load(PIXEL_FALLBACK)
	_setup_pixel_font(fallback_file, PIXEL_FALLBACK_SIZE)
	# scale it so its pixels line up at this font's sizes too
	var fallback := FontVariation.new()
	fallback.base_font = fallback_file
	var fallback_scale: float = PIXEL_FALLBACK_SIZE * maxf(1.0, roundf(float(pixel_size) / PIXEL_FALLBACK_SIZE)) / pixel_size
	fallback.variation_transform = Transform2D().scaled(Vector2.ONE * fallback_scale)
	file.fallbacks = [fallback, _engine_font] as Array[Font]


func _on_node_added(node: Node) -> void:
	if node is Control:
		_apply_to_control(node as Control)


func _apply_to_tree(node: Node) -> void:
	if node == Console:
		return # it uses the font, but has its own size control (ctrl + mouse wheel)
	if node is Control:
		_apply_to_control(node as Control)
	for c in node.get_children():
		_apply_to_tree(c)


func _apply_to_control(control: Control) -> void:
	_apply_font_size(control)
	if control is Label:
		_apply_text_outline(control as Label) # after the size, since the stroke depends on it


## Swap a label's drop shadow for the chosen outline, if it has one
func _apply_text_outline(label: Label) -> void:
	if not label.has_meta(META_BASE_SHADOW):
		var shadow: Color = label.get_theme_color(&"font_shadow_color")
		if shadow.a <= 0.0:
			return
		label.set_meta(META_BASE_SHADOW, shadow)
	var color: Color = label.get_meta(META_BASE_SHADOW)
	var stroke: int = 0
	if text_outline == "stroke":
		var size: int = label.get_theme_font_size(&"font_size")
		# thickness on each side is a whole number of the font's pixels (or screen pixels, if not a pixel font)
		var pixel_size: int = FONT_STYLES[label.get_meta(META_STYLE, font_style)].get("pixel_size", 0)
		var pixel: float = float(size) / pixel_size if pixel_size else 1.0
		stroke = roundi(2 * pixel * maxf(1.0, roundf(size * STROKE_RATIO / 2 / pixel)))
	label.add_theme_color_override(&"font_shadow_color", color if text_outline == "shadow" else Color.TRANSPARENT)
	label.add_theme_color_override(&"font_outline_color", color)
	label.add_theme_constant_override(&"outline_size", stroke)


## Scale the font size of one node, and set its font if it doesn't just use the default font/size
func _apply_font_size(control: Control) -> void:
	var is_title: bool = control.get_meta(META_TITLE, false)
	if not control.has_meta(META_BASE_SIZE):
		if control.has_theme_font_size_override(&"font_size"):
			control.set_meta(META_BASE_SIZE, control.get_theme_font_size(&"font_size"))
		elif is_title or control.has_meta(META_FIT_WIDTH):
			control.set_meta(META_BASE_SIZE, _engine_font_size)
		else:
			return
	var base_size: int = control.get_meta(META_BASE_SIZE)
	var main_style: String = title_font_style if is_title else font_style
	var style: String = main_style
	var size: int = _fitted_size(control, base_size, style)
	if FONT_STYLES[style].has("pixel_size"):
		# a pixel font can't go below its pixel_size, so use a more compact one if that's too big
		for compact: String in COMPACT_FONT_STYLES:
			if size > 0 and FONT_STYLES[style].pixel_size <= base_size * 1.5:
				break
			style = compact
			size = _fitted_size(control, base_size, style)
	control.add_theme_font_size_override(&"font_size", size if size > 0 else int(FONT_STYLES[style].get("pixel_size", 1)))
	control.set_meta(META_STYLE, style)
	if style != font_style:
		control.add_theme_font_override(&"font", _get_font(style))
	else:
		control.remove_theme_font_override(&"font")


## Get the font size for a node, shrunk to satisfy META_FIT_WIDTH if it has one. 0 if it can't fit.
func _fitted_size(control: Control, base_size: int, style: String) -> int:
	var size: int = scaled_size(base_size, style)
	if not control.has_meta(META_FIT_WIDTH):
		return size
	var fit_text: String = control.get_meta(META_FIT_TEXT, control.get(&"text"))
	var max_width: float = control.get_meta(META_FIT_WIDTH)
	var step: int = FONT_STYLES[style].get("pixel_size", 1)
	while size > 0 and _get_font(style).get_string_size(fit_text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_width:
		size -= step
	return size
