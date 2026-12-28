class_name PlayerLight
extends Node2D
## The light the player gives off at night and in dark levels (LevelStats.darkness): a circle around
## them, plus a cone in the direction they're facing once they have a flashlight.
##
## The world is darkened by the level's CanvasModulate (see day_night_cycle.gd). These lights use the
## "mix" blend mode, which replaces the level's tint with the light's own color wherever they reach.
## That color goes from the tint itself (no visible effect) to the light's configured one as it gets dark
## (white = the world's normal colors), and is never darker than the tint.
##
## If DevSettings.light_blocked_by_objects is on, objects the player can't walk through (trees, rocks, ...)
## cast shadows. Those objects themselves are lit by a second copy of each light that ignores shadows,
## since otherwise they'd be blacked out by their own. Instead, _update_exposure() checks how much of each one can be
## seen from the player, to darken those that are behind something else.

const DEFAULT_FALLOFF: Gradient = preload("res://Resources/Lighting/light_falloff_soft.tres")
const HARD_FALLOFF: Gradient = preload("res://Resources/Lighting/light_falloff_hard.tres")
## CanvasItem.light_mask of ordinary things, and of the objects that can block light
const MASK_DEFAULT: int = 1
const MASK_BLOCKERS: int = 2
## Radius of generated light textures [px]
const TEXTURE_RADIUS: int = 128
## How often to check which objects are near enough to be lit, and how much of each the light reaches [s]
const NEARBY_INTERVAL: float = 0.5
const EXPOSURE_INTERVAL: float = 0.05
## How long it takes an object to go from dark to lit as the light reaches it, or back [s]
const EXPOSURE_FADE_TIME: float = 0.15
## Where to aim at an object to see how much of it the light reaches: from one side of it (-1) to the other (1)
const EXPOSURE_SAMPLES: Array[float] = [-0.85, -0.4, 0.0, 0.4, 0.85]
## Fraction of an object that the light has to reach for it to be fully lit
const FULL_EXPOSURE: float = 0.5
const FADE_CONSOLE_USAGE: String = "lightfade {soft|hard|level|0.0 to 1.0}"
const COLOR_CONSOLE_USAGE: String = "lightcolor {area|lantern|flashlight} {#rrggbb|reset}"
const BLOCK_CONSOLE_USAGE: String = "lightblock [on|off]"

## Added to the level's base radius by lanterns
var lantern_radius: float = 0.0
## Flashlight cone; no flashlight if the distance is 0
var flashlight_arc_deg: float = 0.0
var flashlight_distance: float = 0.0
## Colors of the upgrades' lights; the light the player has without a lantern uses LevelStats.light_color
var lantern_color: Color = Color.WHITE
var flashlight_color: Color = Color.WHITE

## Each light is a pair: the one casting shadows, and the one lighting the objects that block light
var _circle: Array[PointLight2D] = []
var _cone: Array[PointLight2D] = []
## Falloff set by the "lightfade" console command, overriding the level's
var _falloff_override: Gradient
## Colors set by the "lightcolor" console command, by light name ("area", "lantern", "flashlight")
var _color_overrides: Dictionary[String, Color] = { }
## How much light reaches each object that blocks light and is near enough to be lit, by instance id (since they can be
## freed at any time), and how much should, which it fades to
var _exposure: Dictionary[int, float] = { }
var _exposure_goal: Dictionary[int, float] = { }
## Where the player was when this was last checked
var _exposure_from: Vector2 = Vector2.INF
var _time_to_nearby: float = 0.0
var _time_to_exposure: float = 0.0
## What the current textures were generated from
var _texture_falloff: Gradient
var _texture_arc_deg: float = -1.0

@onready var player: Player = get_owner()


func _ready() -> void:
	_circle = _make_lights()
	_cone = _make_lights()
	UpgradeManager.add_lantern.connect(_on_add_lantern)
	UpgradeManager.add_flashlight.connect(_on_add_flashlight)
	Console.add_command("lightblock", console_lightblock, ["state"], 0, "Set whether trees, rocks, etc. block the player's light")
	Console.add_command("lightcolor", console_lightcolor, ["light", "color"], 0, "Try out light colors: " + COLOR_CONSOLE_USAGE)
	Console.add_command("lightfade", console_lightfade, ["fade"], 0, "Set how the player's light fades out: " + FADE_CONSOLE_USAGE)


func _exit_tree() -> void:
	Console.remove_command("lightblock")
	Console.remove_command("lightcolor")
	Console.remove_command("lightfade")


func _on_add_lantern(radius_increase: float, light_color: Color) -> void:
	lantern_color = light_color
	lantern_radius += radius_increase


func _on_add_flashlight(arc_width_deg: float, distance: float, light_color: Color) -> void:
	flashlight_color = light_color
	flashlight_arc_deg = maxf(flashlight_arc_deg, arc_width_deg)
	flashlight_distance = maxf(flashlight_distance, distance)


## In step with the player's aim, which updates just before this
func _physics_process(delta: float) -> void:
	var level := get_tree().get_first_node_in_group(Level.GROUP) as Level
	if not level or not level.stats:
		return
	var tint: Color = _get_tint()
	var darkness: float = 1.0 - clampf(tint.get_luminance(), 0.0, 1.0)
	var strength: float = smoothstep(DevSettings.current.light_min_darkness, DevSettings.current.light_full_darkness, darkness)
	var radius: float = 0.0
	if level.stats.darkness or lantern_radius > 0.0:
		radius = level.stats.light_radius + lantern_radius
	if strength > 0.0:
		_update_textures(level.stats)
	var circle_color: Color = _color_overrides.get("area", level.stats.light_color)
	if lantern_radius > 0.0:
		circle_color = _color_overrides.get("lantern", lantern_color)
	var cone_color: Color = _color_overrides.get("flashlight", flashlight_color)
	_update_lights(_circle, radius, _get_lit_color(tint, circle_color, strength))
	_update_lights(_cone, flashlight_distance, _get_lit_color(tint, cone_color, strength))
	rotation = player.aim_angle
	if strength > 0.0:
		_update_exposure(maxf(radius, flashlight_distance), delta)


## Work out how much light reaches the objects that block it (see Entity.set_light_exposure)
func _update_exposure(reach: float, delta: float) -> void:
	_time_to_nearby -= delta
	if _time_to_nearby <= 0.0:
		_time_to_nearby = NEARBY_INTERVAL
		_find_nearby(reach + 100.0) # their sprites can be big, and the player is moving
		_exposure_from = Vector2.INF # something may have been broken or added
	_time_to_exposure -= delta
	var update_goals: bool = _time_to_exposure <= 0.0 and global_position != _exposure_from
	if update_goals:
		_time_to_exposure = EXPOSURE_INTERVAL
		_exposure_from = global_position
	for id in _exposure:
		var entity := instance_from_id(id) as Entity
		if not entity:
			continue # freed since the last check of what's nearby
		if update_goals and entity.light_occluder:
			_exposure_goal[id] = _get_exposure(entity)
		if _exposure[id] != _exposure_goal[id]:
			_exposure[id] = move_toward(_exposure[id], _exposure_goal[id], delta / EXPOSURE_FADE_TIME)
			entity.set_light_exposure(_exposure[id])


func _find_nearby(distance: float) -> void:
	var nearby: Dictionary[int, float] = { }
	for entity: Entity in get_tree().get_nodes_in_group(Entity.LIGHT_BLOCKERS_GROUP):
		if entity.global_position.distance_squared_to(global_position) > distance * distance:
			continue
		var id: int = entity.get_instance_id()
		if _exposure.has(id):
			nearby[id] = _exposure[id]
		else:
			# it's still out of the light, so no need to fade
			nearby[id] = _get_exposure(entity)
			_exposure_goal[id] = nearby[id]
			entity.set_light_exposure(nearby[id])
	for id in _exposure:
		if not nearby.has(id):
			_exposure_goal.erase(id)
	_exposure = nearby


## How lit an object is from here, going by how much of it can be seen past the other objects that block light
func _get_exposure(entity: Entity) -> float:
	if not DevSettings.current.light_blocked_by_objects:
		return 1.0
	var center: Vector2 = entity.light_occluder.global_position
	var side: Vector2 = (center - global_position).orthogonal().normalized()
	var half_width: float = 0.0
	for point in entity.light_occluder.occluder.polygon:
		half_width = maxf(half_width, absf(entity.light_occluder.transform.basis_xform(point).dot(side)))
	var query := PhysicsRayQueryParameters2D.new()
	query.from = global_position
	query.collision_mask = Entity.LAYER_LIGHT_BLOCKERS
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var reached: int = 0
	for sample in EXPOSURE_SAMPLES:
		query.to = center + side * half_width * sample
		# it has to get to the object's near side; others may well overlap the rest of it
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty() or hit.collider == entity:
			reached += 1
	return minf(float(reached) / EXPOSURE_SAMPLES.size() / FULL_EXPOSURE, 1.0)


## The color the level is tinted with now: white = full daylight, black = pitch black
func _get_tint() -> Color:
	var overlay := get_tree().get_first_node_in_group(DayNightCycle.GROUP) as DayNightCycle
	return overlay.color if overlay and overlay.visible else Color.WHITE


## What a light should tint the world with: from the level's tint to the light's own color as it gets dark.
## Each channel is at least the tint's, so a dim or toned light can't darken anything.
## Fully transparent if the light should be off.
func _get_lit_color(tint: Color, light_color: Color, strength: float) -> Color:
	if strength <= 0.0:
		return Color(0, 0, 0, 0)
	var color: Color = tint.lerp(light_color, strength)
	return Color(maxf(color.r, tint.r), maxf(color.g, tint.g), maxf(color.b, tint.b))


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


func _update_lights(lights: Array[PointLight2D], radius: float, color: Color) -> void:
	for light in lights:
		light.enabled = radius > 0.0 and color != Color(0, 0, 0, 0)
		if light.enabled:
			light.texture_scale = radius / TEXTURE_RADIUS
			# texture_scale doesn't apply to the offset
			light.offset.x = light.get_meta(&"center_x", 0.0) * light.texture_scale
			light.color = color
			# same color but transparent, since black would leave dark fringes along shadow edges
			light.shadow_color = Color(color, 0.0)
	lights[0].shadow_enabled = DevSettings.current.light_blocked_by_objects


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
		light.set_meta(&"center_x", left + width / 2.0) # where the texture's center goes, before scaling


## Console command: "lightblock" toggles, "lightblock on|off" sets it
func console_lightblock(state_param: String) -> void:
	if state_param in ["h", "help"]:
		Console.print_line("Usage: " + BLOCK_CONSOLE_USAGE)
		return
	var state: int = GlobalSettings.parse_console_toggle(state_param, DevSettings.current.light_blocked_by_objects, BLOCK_CONSOLE_USAGE)
	if state != -1:
		DevSettings.current.change(&"light_blocked_by_objects", state == 1)
		DevSettings.current.save()
		Console.print_line("Objects block light: " + str(state == 1))


## Console command to try out light colors; "reset" goes back to the configured one
func console_lightcolor(light_param: String, color_param: String) -> void:
	if light_param not in ["area", "lantern", "flashlight"] or not (color_param == "reset" or Color.html_is_valid(color_param)):
		Console.print_line("Usage: " + COLOR_CONSOLE_USAGE)
		return
	if color_param == "reset":
		_color_overrides.erase(light_param)
	else:
		_color_overrides[light_param] = Color(Color.html(color_param), 1.0)
	Console.print_line("Light color of %s: %s" % [light_param, color_param])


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
