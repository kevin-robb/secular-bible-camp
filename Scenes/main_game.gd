class_name MainGame
extends Node2D
## Root of a play session. Owns the things that persist for the whole session (Player, PlayerHUD)
## and swaps levels (overworld, caves, ...) in and out underneath them.
## Levels are defined by LevelStats resources in res://Resources/Levels/, each naming the scene that builds it.
##
## Only the active level is kept in memory. Entering a level starts loading its scene on a background
## thread while the screen fades out; the previous level is then freed. A level's save_state() is kept
## for the session so it can be rebuilt the same way when the player returns (e.g. the same world seed).

## Emitted after a new level has been added and the player placed in it
signal level_changed(level: Level)

const GROUP: StringName = &"main_game"
## Level the game starts in
const START_LEVEL: String = "uid://chji7iitqrdwa" # res://Resources/Levels/overworld.tres
const CONSOLE_USAGE: String = "level {name|res://path.tres|reset}   e.g. \"level overworld\""

## Fade animation ("fade_out") on the ActiveSceneManager; must be set before adding to the tree
var transition_anim_player: AnimationPlayer
var current_level: Level
## LevelStats path of current_level
var current_level_path: String = ""
## Whether a level change is in progress (ignore further requests until it's done)
var is_changing_level: bool = false

## save_state() of each level visited this session, by LevelStats path
var _level_states: Dictionary[String, Dictionary] = { }

@onready var player: Player = $Player


func _enter_tree() -> void:
	add_to_group(GROUP) # before children's _ready, so e.g. the player's camera can find us


func _ready() -> void:
	assert(transition_anim_player, "Must set MainGame.transition_anim_player before add_child")
	Console.add_command("level", console_level, ["level"], 0, "Go to a level (name in res://Resources/Levels/ or LevelStats path), or reset the current one")
	# screen is already faded out by ActiveSceneManager, so build the first level straight away
	change_level(START_LEVEL, true)


func _exit_tree() -> void:
	Console.remove_command("level")


## Fade the screen to black; await this to wait for the fade to finish
func fade_out() -> void:
	transition_anim_player.play("fade_out")
	await transition_anim_player.animation_finished


func fade_in() -> void:
	transition_anim_player.play_backwards("fade_out")


## Do what a LevelTransition says (an object like the well was interacted with)
func use_transition(transition: LevelTransition) -> void:
	if not transition:
		return
	match transition.action:
		LevelTransition.Action.GO_TO_LEVEL:
			await change_level(transition.target_level)
		LevelTransition.Action.RESET_LEVEL:
			await reset_level()


## Rebuild the current level from scratch (new random seed, forgetting the player's changes to it)
func reset_level() -> void:
	if current_level_path:
		await change_level(current_level_path, false, true)


## Move the player to another level: fade out, free the current level, load + build the new one, fade in.
## Await this to wait until the new level has been entered (the fade-in continues afterward).
## @param level LevelStats path, or name of one in res://Resources/Levels/ (e.g. "caves")
## @param skip_fade_out Whether the screen is already faded out
## @param reset Forget the level's saved state, so it's generated anew
func change_level(level: String, skip_fade_out: bool = false, reset: bool = false) -> void:
	if is_changing_level:
		return
	var path: String = LevelStats.resolve_path(level)
	var stats := load(path) as LevelStats if ResourceLoader.exists(path) else null
	if not stats:
		Console.print_error("Level not found: %s (expected a LevelStats resource)" % path)
		return
	if not ResourceLoader.exists(stats.scene, "PackedScene"):
		Console.print_error("Scene for level %s not found: %s" % [path, stats.scene])
		return
	is_changing_level = true
	# start loading in the background while the screen fades out
	ResourceLoader.load_threaded_request(stats.scene, "PackedScene")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	if not skip_fade_out:
		await fade_out()

	var from_path: String = current_level_path
	_unload_current_level()
	if reset:
		_level_states.erase(path)

	var packed: PackedScene = ResourceLoader.load_threaded_get(stats.scene) # blocks only if still loading
	var new_level: Level = packed.instantiate() as Level if packed else null
	if not new_level:
		Console.print_error("Failed to load level scene %s (its root node must use a script extending Level)" % stats.scene)
		is_changing_level = false
		player.process_mode = Node.PROCESS_MODE_INHERIT
		fade_in()
		return

	new_level.stats = stats
	new_level.name = path.get_file().get_basename().to_pascal_case()
	new_level.restore_state(_level_states.get(path, { }))
	current_level = new_level
	current_level_path = path
	add_child(new_level) # the level builds itself in _ready (e.g. world generation)
	move_child(new_level, 0) # keep it before the HUD in the tree
	player.global_position = new_level.get_spawn_position(from_path)
	player.process_mode = Node.PROCESS_MODE_INHERIT
	Console.print_line("Entered level %s" % path)
	TimeManager.refresh_ambience() # outdoor soundscape/weather only plays in outdoor levels
	level_changed.emit(new_level)
	is_changing_level = false
	fade_in()


## Teleport the player to the current level's guaranteed-clear spot (e.g. if stuck behind objects)
func unstuck_player() -> void:
	if not current_level or is_changing_level or not player.alive:
		return
	player.global_position = current_level.get_safe_position()
	player.velocity = Vector2.ZERO
	Console.print_line("Unstuck: moved player to %s" % player.global_position)


## Save the level's state, then take it out of the tree and free it (along with everything spawned in it)
func _unload_current_level() -> void:
	if not current_level:
		return
	_level_states[current_level_path] = current_level.save_state()
	# areas being freed may not report the player leaving, so drop any interaction prompts now
	InteractionManager.clear_areas()
	DialogManager.end_dialog()
	# removing first means group lookups (active_level, world_generation, ...) stop finding it immediately
	remove_child(current_level)
	current_level.queue_free()
	current_level = null
	current_level_path = ""


## Console command: "level <name|path>" moves to that level, "level reset" rebuilds the current one;
## no argument lists the available levels
func console_level(level_param: String) -> void:
	if level_param == "reset":
		reset_level()
		return
	if level_param in ["", "l", "list", "h", "help"]:
		Console.print_line("Usage: " + CONSOLE_USAGE)
		Console.print_line("Current level: " + current_level_path)
		Console.print_line("Available levels:")
		for f in ResourceLoader.list_directory(LevelStats.LEVELS_DIR):
			if f.ends_with(".tres"):
				Console.print_line("    " + f.trim_suffix(".tres"))
		return
	change_level(level_param)
