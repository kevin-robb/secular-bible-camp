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

## Font styles in display order; add new ones (e.g. script) here. Keys are saved in settings.ini.
## - name: shown in the menu
## - path: font file ("" for the engine's default font)
## - pixel: whether this is a pixel font (sharp edges, and missing characters use PIXEL_FALLBACK)
## - scale: (optional) size multiplier. Pixel fonts look best when 16 * scale is a multiple of the
##   size they were drawn at, which is 8 for most of these but 9 or 18 for a couple.
const FONT_STYLES: Dictionary[String, Dictionary] = {
	"normal": { "name": "Normal", "path": "" },
	"pixel": { "name": "Pixel", "path": SPROUT_FONTS + "pixelfont_2_5x5_sproutlands.ttf", "pixel": true },
	"pixel_short": { "name": "Pixel Short", "path": SPROUT_FONTS + "pixelfont_1_5x4_sproutlands.ttf", "pixel": true },
	"pixel_wide": { "name": "Pixel Wide", "path": SPROUT_FONTS + "pixelfont_3_7x5_sproutlands.ttf", "pixel": true },
	"pixel_bold": { "name": "Pixel Bold", "path": SPROUT_FONTS + "pixelfont_4_7x7_sproutlands.ttf", "pixel": true, "scale": 1.125 },
	"pixel_tall": { "name": "Pixel Tall", "path": SPROUT_FONTS + "pixelfont_7_8x14_sproutlands.ttf", "pixel": true, "scale": 1.125 },
	"pixel_classic": { "name": "Pixel Classic", "path": PIXEL_FALLBACK, "pixel": true },
}
const DEFAULT_FONT_STYLE: String = "pixel"

## Font sizes in display order, as multipliers. Keys are saved in settings.ini.
const FONT_SIZES: Dictionary[String, Dictionary] = {
	"small": { "name": "Small", "scale": 0.75 },
	"medium": { "name": "Medium", "scale": 1.0 },
	"large": { "name": "Large", "scale": 1.25 },
	"huge": { "name": "Huge", "scale": 1.5 },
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
## Metadata set by this script: a node's original ("Medium") font size
const META_BASE_SIZE: StringName = &"ui_base_font_size"
## Metadata set by this script: a label's original shadow color
const META_BASE_SHADOW: StringName = &"ui_base_shadow_color"

## Key in FONT_STYLES. Setting it applies it and saves to settings.ini.
var font_style: String = DEFAULT_FONT_STYLE:
	set(value):
		font_style = value if FONT_STYLES.has(value) else DEFAULT_FONT_STYLE
		ConfigFileHandler.save_setting(CONFIG_SECTION, "font_style", font_style)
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

## The font currently in use
var font: Font
## The engine's own default font and size, from before we replaced them
var _engine_font: Font
var _engine_font_size: int
## Fonts already set up, by style key
var _fonts: Dictionary[String, Font] = { }


func _ready() -> void:
	var theme: Theme = ThemeDB.get_default_theme()
	_engine_font = theme.default_font if theme.default_font else ThemeDB.fallback_font
	_engine_font_size = theme.default_font_size if theme.default_font_size > 0 else ThemeDB.fallback_font_size
	get_tree().node_added.connect(_on_node_added)
	var saved_style: String = str(ConfigFileHandler.load_setting(CONFIG_SECTION, "font_style", DEFAULT_FONT_STYLE))
	var saved_size: String = str(ConfigFileHandler.load_setting(CONFIG_SECTION, "font_size", DEFAULT_FONT_SIZE))
	var saved_outline: String = str(ConfigFileHandler.load_setting(CONFIG_SECTION, "text_outline", DEFAULT_TEXT_OUTLINE))
	if saved_size != font_size:
		font_size = saved_size
	if saved_style != font_style:
		font_style = saved_style
	if saved_outline != text_outline:
		text_outline = saved_outline
	_apply()


## Convert a "Medium" font size to the size to use for the current style and size settings
func scaled_size(base_size: int) -> int:
	var style_scale: float = FONT_STYLES[font_style].get("scale", 1.0)
	return maxi(1, roundi(base_size * style_scale * float(FONT_SIZES[font_size].scale)))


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
	var out: Font = _engine_font
	if info.path:
		if ResourceLoader.exists(info.path):
			out = load(info.path)
		else:
			# the Assets submodule is private, so it might not be there
			push_warning("Missing font for style '%s': %s" % [style, info.path])
			out = load(PIXEL_FALLBACK) if info.get("pixel", false) else _engine_font
	if info.get("pixel", false) and out is FontFile:
		var file: FontFile = out
		file.hinting = TextServer.HINTING_NONE
		file.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		var fallbacks: Array[Font] = [_engine_font]
		if file.resource_path != PIXEL_FALLBACK:
			fallbacks.push_front(load(PIXEL_FALLBACK))
		file.fallbacks = fallbacks
	_fonts[style] = out
	return out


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
	var stroke: int = maxi(1, roundi(label.get_theme_font_size(&"font_size") * STROKE_RATIO)) if text_outline == "stroke" else 0
	label.add_theme_color_override(&"font_shadow_color", color if text_outline == "shadow" else Color.TRANSPARENT)
	label.add_theme_color_override(&"font_outline_color", color)
	label.add_theme_constant_override(&"outline_size", stroke)


## Scale the font size of one node, if it doesn't just use the default size
func _apply_font_size(control: Control) -> void:
	if not control.has_meta(META_BASE_SIZE):
		if control.has_theme_font_size_override(&"font_size"):
			control.set_meta(META_BASE_SIZE, control.get_theme_font_size(&"font_size"))
		elif control.has_meta(META_FIT_WIDTH):
			control.set_meta(META_BASE_SIZE, _engine_font_size)
		else:
			return
	var size: int = scaled_size(control.get_meta(META_BASE_SIZE))
	if control.has_meta(META_FIT_WIDTH):
		var fit_text: String = control.get_meta(META_FIT_TEXT, control.get(&"text"))
		var max_width: float = control.get_meta(META_FIT_WIDTH)
		while size > 1 and font.get_string_size(fit_text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_width:
			size -= 1
	control.add_theme_font_size_override(&"font_size", size)
