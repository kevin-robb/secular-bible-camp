@tool
class_name DevSettings
extends Resource
## Every global setting for how the game plays, looks, and sounds that players can't change themselves.
## Read them anywhere with e.g. DevSettings.current.crossfade_time.
##
## Change them in the game: Options > Developer Settings (with Developer Mode on). That applies right away, and
## saves to res://Resources/dev_settings.tres, so it's the new default for everyone, including in exported builds.
## That file can also be edited in the Godot inspector.
##
## To add a setting, add an @export variable here. The menu shows it by itself: its group is the section it's in,
## its type and @export_range decide the control, and its ## comment is the description. The value here is the
## original one, which the menu's reset button goes back to; dev_settings.tres only has those that were changed.
##
## Settings for one specific thing are in its own resource instead: LevelStats, BiomeStats, EntityStats, WeaponStats,
## Item (and its upgrade), SoundEffect, AudioTrack.

const PATH: String = "res://Resources/dev_settings.tres"

## The settings in use. The "changed" signal is emitted whenever one of them changes.
static var current: DevSettings:
	get:
		if not current:
			current = load(PATH) as DevSettings if ResourceLoader.exists(PATH) else null
			if not current:
				push_error("Could not load %s, using the original settings" % PATH)
				current = DevSettings.new()
		return current

@export_group("Developer")
## Go straight into the game on launch, if Developer Mode is on
@export var skip_main_menu: bool = false
## Keep the mouse inside the window while playing
@export var capture_mouse: bool = false
## Draw as many frames per second as the monitor shows, and no more. Without it, the image can tear, and the game
## uses as much of the computer as it can.
@export var vsync: bool = true
## Folder that screenshots are saved in
@export var screenshots_dir: String = "user://screenshots"
## Player speed multiplier for the "super speed" developer key
@export_range(1.0, 50.0, 0.5) var super_speed_mult: float = 10.0

@export_group("Audio")
## How long music, ambience, and weather tracks take to fade in, out, and into each other [s]. An AudioTrack can
## have its own crossfade_time.
@export_range(0.0, 30.0, 0.5) var crossfade_time: float = 4.0
## How long tracks take to fade out when leaving the game for the main menu [s]
@export_range(0.0, 10.0, 0.1) var quit_fade_time: float = 1.0
## How long the player must be in a different biome before changing to its tracks, so walking along the edge of
## one doesn't keep switching back and forth [s]
@export_range(0.0, 30.0, 0.5) var biome_track_delay: float = 2.0
## Most sound effects that can play at the same time; any more are skipped, except for SoundEffect.important ones.
## Each effect also has its own limits.
@export_range(1, 64, 1) var max_sounds: int = 16
## Most item pickup sounds that can play at the same time
@export_range(1, 64, 1) var max_pickup_sounds: int = 4
## Most sounds made by entities (animals, enemies) that can play at the same time
@export_range(1, 64, 1) var max_entity_sounds: int = 8
## Distance from the center of the screen at which sounds in the world can't be heard anymore [px; a tile is 16]
@export_range(50.0, 2000.0, 10.0) var hearing_distance: float = 450.0
## Don't repeat an entity's aggro sound within this time, e.g. if it keeps losing sight of the player [s]
@export_range(0.0, 60.0, 0.5) var aggro_sound_cooldown: float = 5.0

@export_group("Time & Weather")
## How long an in-game day takes in real time [s]
@export_range(10, 3600, 10, "or_greater") var day_length: int = 300
## Hour a new game starts at
@export_range(0, 23, 1) var start_hour: int = 12
## Hour that day begins, with dawn
@export_range(0, 12, 1) var day_hour: int = 5
## Hour that night begins, with dusk
@export_range(12, 23, 1) var night_hour: int = 18
## How long dawn lasts, for choosing music and ambience [hours]
@export_range(0, 6, 1) var dawn_length: int = 2
## How long dusk lasts, for choosing music and ambience [hours]
@export_range(0, 6, 1) var dusk_length: int = 2
## Chance that it rains, decided anew each time that day or night begins
@export_range(0.0, 1.0, 0.05) var rain_chance: float = 0.1
## How often the clock and the color of the daylight update
@export_enum("Every minute", "Every 10 minutes", "Every hour") var clock_precision: int = 0

@export_group("Lighting")
## Whether objects the player can't walk through (trees, rocks, ...) block the player's light at night and in dark
## levels, casting shadows. Individual objects can opt out with EntityStats.blocks_light.
@export var light_blocked_by_objects: bool = true
## The player's lights start to show once it's darker than this (0 = full daylight, 1 = pitch black)
@export_range(0.0, 1.0, 0.05) var light_min_darkness: float = 0.25
## The player's lights are at full strength once it's this dark (0 = full daylight, 1 = pitch black)
@export_range(0.0, 1.0, 0.05) var light_full_darkness: float = 0.6

@export_group("Player")
## Health the player starts a new game with
@export_range(1.0, 100.0, 1.0, "or_greater") var player_max_health: float = 10.0
## How long the player can't be hurt again after being hurt [s]
@export_range(0.0, 10.0, 0.1) var player_invincibility_time: float = 1.5
## Rocks (ammo) the player starts a new game with
@export_range(0, 100, 1, "or_greater") var starting_rocks: int = 3
## Walking speed, before upgrades [px/s]
@export_range(10.0, 500.0, 5.0) var player_speed: float = 100.0
## How long it takes to reach full speed [s]
@export_range(0.01, 2.0, 0.01) var player_acceleration_time: float = 0.1
## Speed multiplier while holding the fire button
@export_range(0.0, 1.0, 0.05) var firing_speed_mult: float = 0.5
## Whether the player can walk around during a dialog
@export var can_move_during_dialog: bool = true

@export_group("Dash")
## Whether the player can dash from the start of a new game, without the upgrade
@export var start_with_dash: bool = false
## Speed multiplier while dashing
@export_range(1.0, 10.0, 0.1) var dash_speed_mult: float = 3.0
## How long a dash lasts [s]
@export_range(0.05, 2.0, 0.05) var dash_duration: float = 0.2
## How long the player can't be hurt, from the start of a dash [s]
@export_range(0.0, 5.0, 0.05) var dash_invincibility_time: float = 0.5
## Whether the player passes through things while dashing
@export var dash_through_objects: bool = true
## Time after a dash that the player is still slowing down, so still leaves ghosts [s]
@export_range(0.05, 2.0, 0.05) var dash_recovery_time: float = 0.15
## Time after that before the player can dash again [s]
@export_range(0.05, 10.0, 0.05) var dash_cooldown: float = 0.5
## Time between the ghosts left behind by a dash [s]
@export_range(0.01, 1.0, 0.01) var dash_ghost_interval: float = 0.03
## How long those ghosts take to fade out [s]
@export_range(0.05, 5.0, 0.05) var dash_ghost_fade_time: float = 1.0

@export_group("Aiming & Camera")
## With the aim keys, how long a diagonal is kept after letting go of one of its two keys [s], so letting go of both
## at slightly different moments keeps the diagonal
@export_range(0.0, 1.0, 0.01) var diagonal_grace_time: float = 0.1
## Distance from the player to the arrow showing the aim direction [px]
@export_range(0.0, 100.0, 1.0) var aim_arrow_distance: float = 22.0
## Length and width of the arrow showing the aim direction [px]
@export var aim_arrow_size: Vector2 = Vector2(6, 7)
## Color of the arrow showing the aim direction
@export var aim_arrow_color: Color = Color(1, 1, 1, 0.85)
## Color of the outline of that arrow
@export var aim_arrow_outline_color: Color = Color(0, 0, 0, 0.6)
## How far the camera moves toward the mouse (0 = stays on the player)
@export_range(0.0, 1.0, 0.01) var camera_follow_mouse: float = 0.1
## How quickly the camera follows (1 = instantly)
@export_range(0.01, 1.0, 0.01) var camera_follow_speed: float = 0.25
## How fast the camera moves around while it shakes. How much it shakes is up to WeaponStats.camera_shake_amount.
@export_range(0.0, 200.0, 1.0) var camera_shake_speed: float = 30.0
## How quickly camera shake stops (higher = sooner)
@export_range(0.5, 50.0, 0.5) var camera_shake_decay: float = 8.0

@export_group("Combat & Enemies")
## How fast time goes during the short pause when hitting something (1 = no pause)
@export_range(0.05, 1.0, 0.05) var hit_pause_speed: float = 0.75
## How long that pause lasts [s]
@export_range(0.0, 1.0, 0.01) var hit_pause_time: float = 0.05
## How long enemies stand still between wandering, at least [s]
@export_range(1, 60, 1) var enemy_idle_time_min: int = 3
## How long enemies stand still between wandering, at most [s]
@export_range(1, 60, 1) var enemy_idle_time_max: int = 10
## An enemy that was provoked gives up the chase farther away than its aggro radius times this
@export_range(1.0, 5.0, 0.05) var provoked_chase_radius_mult: float = 1.5
## The player counts as out of an enemy's reach farther away than its attack range times this. More than 1, so the
## enemy doesn't keep switching between chasing and attacking at the edge.
@export_range(1.0, 5.0, 0.05) var melee_leave_range_mult: float = 1.25
## How often a chasing enemy plans its path again [s]; lower is more accurate but slower
@export_range(0.05, 5.0, 0.05) var enemy_path_interval: float = 0.2
## Distance at which someone stops talking when the player walks away [px]
@export_range(10.0, 500.0, 5.0) var stop_talking_distance: float = 40.0

@export_group("Levels")
## Level that a new game starts in
@export var start_level: String = "overworld"
## How long it takes to fade to and from black, e.g. when changing levels [s]
@export_range(0.05, 5.0, 0.05) var level_fade_time: float = 1.0
## How far away things are drawn, compared to the distance from the player to the corner of the screen
@export_range(0.5, 10.0, 0.1) var render_distance_visuals: float = 1.2
## How far away things move and act, compared to the distance from the player to the corner of the screen
@export_range(0.5, 10.0, 0.1) var render_distance_physics: float = 3.0

@export_group("Text & Popups")
## Time per letter as dialog is typed out [s]
@export_range(0.005, 0.5, 0.005) var dialog_letter_time: float = 0.03
## Time per space as dialog is typed out [s]
@export_range(0.005, 0.5, 0.005) var dialog_space_time: float = 0.06
## Time per punctuation mark as dialog is typed out [s]
@export_range(0.005, 0.5, 0.005) var dialog_punctuation_time: float = 0.06
## Widest that dialog and popups can be before the text wraps [px]
@export_range(64, 1024, 8) var dialog_max_width: int = 256
## How long an upgrade popup stays, as the reading speed it allows for [letters/s]
@export_range(5.0, 200.0, 1.0) var popup_reading_speed: float = 30.0
## How long upgrade popups take to fade out [s]
@export_range(0.0, 10.0, 0.1) var popup_fade_time: float = 1.0
## Thickness of the "Stroke" text outline, as a fraction of the font size
@export_range(0.05, 1.0, 0.05) var text_stroke_ratio: float = 0.25

@export_group("Damage Numbers")
## How far damage numbers spread to the sides [px, standard deviation]
@export_range(0.0, 100.0, 1.0) var damage_number_spread: float = 10.0
## How high damage numbers jump [px]
@export_range(0.0, 100.0, 1.0) var damage_number_height: float = 12.0
## How much that height varies [px, standard deviation]
@export_range(0.0, 100.0, 1.0) var damage_number_height_variation: float = 6.0
## How long damage numbers take to jump up, and to shrink away [s]
@export_range(0.05, 5.0, 0.05) var damage_number_jump_time: float = 0.25
## How far damage numbers fall after that [px]
@export_range(0.0, 200.0, 1.0) var damage_number_fall_distance: float = 20.0
## How long damage numbers take to fall [s]
@export_range(0.05, 5.0, 0.05) var damage_number_fall_time: float = 0.5

@export_group("Input")
## How far a stick or trigger must move to switch to the controller, so a drifting stick doesn't
@export_range(0.05, 1.0, 0.05) var controller_switch_threshold: float = 0.5
## How far the mouse must move at once to switch to it, so a bump of the desk doesn't [px]
@export_range(0.0, 100.0, 1.0) var mouse_switch_threshold: float = 3.0

## What the player's own options start out as. These only matter for options that aren't in settings.ini yet, so
## for new players, not on a computer that has already run the game.
@export_group("Defaults for New Players")
@export_range(0.0, 100.0, 1.0) var default_master_volume: float = 100.0
@export_range(0.0, 100.0, 1.0) var default_music_volume: float = 100.0
@export_range(0.0, 100.0, 1.0) var default_sfx_volume: float = 100.0
@export var default_font_style: String = "pixel"
@export var default_title_font_style: String = "script"
@export var default_font_size: String = "medium"
@export var default_text_outline: String = "stroke"
@export var default_show_controls_hud: bool = true
@export var default_always_show_aim: bool = false
@export var default_show_fps: bool = true
@export var default_show_damage_numbers: bool = true


## Fill in the choices for settings that name something defined elsewhere
func _validate_property(property: Dictionary) -> void:
	var choices := PackedStringArray()
	match property.name:
		"start_level":
			for file in ResourceLoader.list_directory(LevelStats.LEVELS_DIR):
				if file.ends_with(".tres"):
					choices.append(file.trim_suffix(".tres"))
		"default_font_style", "default_title_font_style", "default_font_size", "default_text_outline":
			if Engine.is_editor_hint():
				return # UIStyle only runs in the game, so it's a text field in the inspector
			match property.name:
				"default_font_size":
					choices = UIStyle.FONT_SIZES.keys()
				"default_text_outline":
					choices = UIStyle.TEXT_OUTLINES.keys()
				_:
					choices = UIStyle.FONT_STYLES.keys()
	if choices:
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ",".join(choices)


## Whether changes can be saved into the project: only when running from it, not in an exported build
static func can_save() -> bool:
	return OS.has_feature("editor")


## Change a setting right away, without saving it
func change(setting: StringName, value: Variant) -> void:
	if get(setting) != value:
		set(setting, value)
		emit_changed()


## Make the current settings the defaults, by saving them into the project. Returns false if that isn't possible.
func save() -> bool:
	if not can_save():
		return false
	var error: Error = ResourceSaver.save(self, PATH)
	if error != OK:
		push_error("Could not save %s: %s" % [PATH, error_string(error)])
	return error == OK


func get_original_value(setting: StringName) -> Variant:
	return (get_script() as Script).get_property_default_value(setting)


## All settings in display order: their property info, plus "section" and "description"
func get_settings() -> Array[Dictionary]:
	var descriptions: Dictionary[String, String] = _read_descriptions()
	var settings: Array[Dictionary] = []
	var section: String = ""
	for property in get_property_list():
		if property.usage & PROPERTY_USAGE_GROUP:
			section = property.name
		elif property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.usage & PROPERTY_USAGE_EDITOR:
			property["section"] = section
			# a description of the whole section goes for all settings in it that don't have their own
			property["description"] = descriptions.get(property.name, "")
			if not property["description"]:
				property["description"] = descriptions.get(section, "")
			settings.append(property)
	return settings


## The ## comments above the settings. Exported builds don't include the source code, so there are none there.
func _read_descriptions() -> Dictionary[String, String]:
	var descriptions: Dictionary[String, String] = { }
	var name_regex := RegEx.create_from_string("^@export.*\\bvar (\\w+)")
	var comment := PackedStringArray()
	for line in (get_script() as Script).source_code.split("\n"):
		if line.begins_with("##"):
			comment.append(line.trim_prefix("##").strip_edges())
			continue
		var found: RegExMatch = name_regex.search(line)
		if found:
			descriptions[found.get_string(1)] = " ".join(comment)
		elif line.begins_with("@export_group"):
			descriptions[line.get_slice("\"", 1)] = " ".join(comment)
		comment.clear()
	return descriptions
