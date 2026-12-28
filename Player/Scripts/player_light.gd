class_name PlayerLight
extends Node2D
## The light the player gives off at night and in dark levels (LevelStats.darkness): a circle around
## them, plus a cone in the direction they're facing once they have a flashlight.
##
## The world is darkened by the level's CanvasModulate (see day_night_cycle.gd). These lights use the
## "mix" blend mode, which replaces the level's tint with the light's own color wherever they reach.
## That color goes from the tint itself (no visible effect) to white (normal colors) as it gets dark,
## so the light never makes anything darker.
##
## If GlobalSettings.LIGHT_BLOCKED_BY_OBJECTS is on, objects the player can't walk through (trees, rocks, ...)
## cast shadows. Those objects themselves are lit by a second copy of each light that ignores shadows,
## since otherwise they'd be blacked out by their own.

const DEFAULT_FALLOFF: Gradient = preload("res://Resources/Lighting/light_falloff_soft.tres")
const HARD_FALLOFF: Gradient = preload("res://Resources/Lighting/light_falloff_hard.tres")
## CanvasItem.light_mask of ordinary things, and of the objects that can block light
const MASK_DEFAULT: int = 1
const MASK_BLOCKERS: int = 2
## Radius of generated light textures [px]
const TEXTURE_RADIUS: int = 128
## The lights fade in as the world gets darker than this (0 = full daylight, 1 = pitch black),
const MIN_DARKNESS: float = 0.25
## and are at full strength from here on
const FULL_DARKNESS: float = 0.6
const FADE_CONSOLE_USAGE: String = "lightfade {soft|hard|level|0.0 to 1.0}"
const BLOCK_CONSOLE_USAGE: String = "lightblock [on|off]"

## Added to the level's base radius by lanterns
var lantern_radius: float = 0.0
## Flashlight cone; no flashlight if the distance is 0
var flashlight_arc_deg: float = 0.0
var flashlight_distance: float = 0.0

## Each light is a pair: the one casting shadows, and the one lighting the objects that block light
var _circle: Array[PointLight2D] = []
var _cone: Array[PointLight2D] = []
## Falloff set by the "lightfade" console command, overriding the level's
var _falloff_override: Gradient
## What the current textures were generated from
var _texture_falloff: Gradient
var _texture_arc_deg: float = -1.0

@onready var player: Player = get_owner()


func _ready() -> void:
	_circle = _make_lights()
	_cone = _make_lights()
	UpgradeManager.add_lantern.connect(_on_add_lantern)
	UpgradeManager.add_flashlight.connect(_on_add_flashlight)
	Console.add_command("lightblock", console_lightblock, ["state"], 0, "Toggle whether trees, rocks, etc. block the player's light")
	Console.add_command("lightfade", console_lightfade, ["fade"], 0, "Set how the player's light fades out: " + FADE_CONSOLE_USAGE)


func _exit_tree() -> void:
	Console.remove_command("lightblock")
	Console.remove_command("lightfade")


func _on_add_lantern(radius_increase: float) -> void:
	lantern_radius += radius_increase


func _on_add_flashlight(arc_width_deg: float, distance: float) -> void:
	flashlight_arc_deg = maxf(flashlight_arc_deg, arc_width_deg)
	flashlight_distance = maxf(flashlight_distance, distance)


## In step with the player's aim, which updates just before this
func _physics_process(_delta: float) -> void:
	var level := get_tree().get_first_node_in_group(Level.GROUP) as Level
	if not level or not level.stats:
		return
	var tint: Color = _get_tint()
	var darkness: float = 1.0 - clampf(tint.get_luminance(), 0.0, 1.0)
	var strength: float = smoothstep(MIN_DARKNESS, FULL_DARKNESS, darkness)
	var radius: float = 0.0
	if level.stats.darkness or lantern_radius > 0.0:
		radius = level.stats.light_radius + lantern_radius
	if strength > 0.0:
		_update_textures(level.stats)
	_update_lights(_circle, radius, strength, tint)
	_update_lights(_cone, flashlight_distance, strength, tint)
	rotation = player.aim_angle


## The color the level is tinted with now: white = full daylight, black = pitch black
func _get_tint() -> Color:
	var overlay := get_tree().get_first_node_in_group(DayNightCycle.GROUP) as DayNightCycle
	return overlay.color if overlay and overlay.visible else Color.WHITE


func _make_lights() -> Array[PointLight2D]:
	var lights: Array[PointLight2D] = []
	for mask: int in [MASK_DEFAULT, MASK_BLOCKERS]:
		var light := PointLight2D.new()
		light.blend_mode = Light2D.BLEND_MODE_MIX
		light.range_item_cull_mask = mask
		light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
		light.enabled = false
		add_child(light)
		lights.append(light)
	return lights


func _update_lights(lights: Array[PointLight2D], radius: float, strength: float, tint: Color) -> void:
	for light in lights:
		light.enabled = radius > 0.0 and strength > 0.0
		if light.enabled:
			light.texture_scale = radius / TEXTURE_RADIUS
			light.color = tint.lerp(Color.WHITE, strength)
			# same color but transparent, since black would leave dark fringes along shadow edges
			light.shadow_color = Color(light.color, 0.0)
	lights[0].shadow_enabled = GlobalSettings.LIGHT_BLOCKED_BY_OBJECTS


## Regenerate the light textures if the falloff or flashlight arc changed
func _update_textures(stats: LevelStats) -> void:
	var falloff: Gradient = stats.light_falloff if stats.light_falloff else DEFAULT_FALLOFF
	if _falloff_override:
		falloff = _falloff_override
	var falloff_changed: bool = falloff != _texture_falloff
	if falloff_changed:
		_set_texture(_circle, 360.0, falloff)
	if flashlight_distance > 0.0 and (falloff_changed or flashlight_arc_deg != _texture_arc_deg):
		_set_texture(_cone, flashlight_arc_deg, falloff)
		_texture_arc_deg = flashlight_arc_deg
	_texture_falloff = falloff


## Draw a light pointing right: a sector of a circle, fading out toward its rim and sides
## according to the falloff's alpha.
func _set_texture(lights: Array[PointLight2D], arc_deg: float, falloff: Gradient) -> void:
	var half_arc: float = deg_to_rad(clampf(arc_deg, 1.0, 360.0)) / 2.0
	# just big enough to contain the sector, which starts at x = 0
	var left: int = floori(minf(0.0, cos(half_arc)) * TEXTURE_RADIUS)
	var half_height: int = ceili((1.0 if half_arc >= PI / 2.0 else sin(half_arc)) * TEXTURE_RADIUS)
	var width: int = TEXTURE_RADIUS - left
	# look up the falloff ahead of time, since there are a lot of pixels
	var alphas := PackedByteArray()
	for i in TEXTURE_RADIUS + 1:
		alphas.append(roundi(clampf(falloff.sample(float(i) / TEXTURE_RADIUS).a, 0.0, 1.0) * 255.0))

	var is_circle: bool = arc_deg >= 360.0
	var data := PackedByteArray()
	data.resize(width * half_height * 2 * 2) # 2 bytes per pixel: white, alpha
	data.fill(255)
	for row in half_height: # the top and bottom halves are the same
		var y: float = row + 0.5
		var top: int = (half_height - 1 - row) * width * 2 + 1
		var bottom: int = (half_height + row) * width * 2 + 1
		for column in width:
			var x: float = left + column + 0.5
			var alpha: int = 0
			var distance: float = sqrt(x * x + y * y)
			if distance < TEXTURE_RADIUS:
				alpha = alphas[int(distance)]
				if not is_circle:
					var side: float = atan2(y, x) / half_arc
					@warning_ignore("integer_division")
					alpha = alpha * alphas[int(side * TEXTURE_RADIUS)] / 255 if side < 1.0 else 0
			data[top + column * 2] = alpha
			data[bottom + column * 2] = alpha
	var image := Image.create_from_data(width, half_height * 2, false, Image.FORMAT_LA8, data)
	var texture := ImageTexture.create_from_image(image)
	# keep the old texture until both lights have let go of it; otherwise the renderer logs errors
	@warning_ignore("unused_variable")
	var old_texture: Texture2D = lights[0].texture
	for light in lights:
		light.texture = texture
		light.offset = Vector2(left + width / 2.0, 0.0) # from the texture's center to the light's origin


## Console command: "lightblock" toggles, "lightblock on|off" sets it
func console_lightblock(state_param: String) -> void:
	if state_param in ["h", "help"]:
		Console.print_line("Usage: " + BLOCK_CONSOLE_USAGE)
		return
	var state: int = GlobalSettings.parse_console_toggle(state_param, GlobalSettings.LIGHT_BLOCKED_BY_OBJECTS, BLOCK_CONSOLE_USAGE)
	if state != -1:
		GlobalSettings.LIGHT_BLOCKED_BY_OBJECTS = state == 1
		Console.print_line("Objects block light: " + str(state == 1))


## Console command to try out falloffs: a number is the fraction of the radius that fades out
## (0 = hard edge, 1 = fades all the way from the center), "level" goes back to the level's own
func console_lightfade(fade_param: String) -> void:
	match fade_param:
		"soft":
			_falloff_override = DEFAULT_FALLOFF
		"hard":
			_falloff_override = HARD_FALLOFF
		"level":
			_falloff_override = null
		_:
			if not fade_param.is_valid_float() or fade_param.to_float() < 0.0 or fade_param.to_float() > 1.0:
				Console.print_line("Usage: " + FADE_CONSOLE_USAGE)
				return
			var fade: float = fade_param.to_float()
			_falloff_override = Gradient.new()
			_falloff_override.offsets = PackedFloat32Array([0.0, 1.0 - fade, 1.0]) if fade > 0.0 else PackedFloat32Array([0.0, 1.0])
			_falloff_override.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]) if fade > 0.0 else PackedColorArray([Color.WHITE, Color.WHITE])
	Console.print_line("Light fade: " + fade_param)
