class_name Level
extends Node2D
## Root script for a world layer that the player can be in (overworld, caves, ...).
## Only the active level is in memory: MainGame loads a level's scene (in a background thread)
## when the player enters it, and frees it when they leave.
##
## Level scenes should have y_sort_enabled so their contents sort together with the Player,
## who lives in MainGame (above the level) and persists across level changes.
##
## Anything that belongs to the level (spawned entities, loot, projectiles, area effects) should be
## added under the level (see get_object_parent()), so it is freed along with it.

## Group containing the active level
const GROUP: StringName = &"active_level"

## Directory level scenes live in; lets levels be referenced by short name (e.g. "overworld")
const LEVELS_DIR: String = "res://Levels/"

## Whether this level is outside: weather (rain) and the outdoor ambience (birds, crickets, rain sounds)
## only happen in outdoor levels
@export var outdoors: bool = true


func _enter_tree() -> void:
	add_to_group(GROUP)


## Where the player appears when entering this level.
## @param from_level Scene path of the level being left ("" when starting a new game)
## Default: a Marker2D child named "Spawn", or the origin.
func get_spawn_position(_from_level: String) -> Vector2:
	var marker := get_node_or_null(^"Spawn") as Node2D
	return marker.global_position if marker else Vector2.ZERO


## State to keep while this level is unloaded (e.g. the world seed), so it can be rebuilt the same way.
## Called just before the level is freed; the result is handed back to restore_state()
## the next time the level is entered during this play session.
func save_state() -> Dictionary:
	return { }


## Called with the dictionary from save_state() (or an empty one on first visit),
## after instantiating but BEFORE the level enters the tree (so before any _ready()).
func restore_state(_state: Dictionary) -> void:
	pass


## The node that world objects (loot drops, projectiles, area effects) should be added to,
## so they are freed when the level unloads. Falls back to the current scene outside of a level.
static func get_object_parent(tree: SceneTree) -> Node:
	var level: Node = tree.get_first_node_in_group(GROUP)
	return level if level else tree.current_scene


## Whether the active level is outdoors (true when not in a level, e.g. in menus)
static func is_outdoors(tree: SceneTree) -> bool:
	var level := tree.get_first_node_in_group(GROUP) as Level
	return level.outdoors if level else true


## Player-facing name of a level from its name/path, e.g. "res://Levels/caves.tscn" -> "Caves"
static func get_display_name(name_or_path: String) -> String:
	return resolve_path(name_or_path).get_file().get_basename().capitalize()


## Resolve a level name ("caves") or path ("res://Levels/caves.tscn") to a scene path
static func resolve_path(name_or_path: String) -> String:
	if name_or_path.begins_with("res://") or name_or_path.begins_with("uid://"):
		return name_or_path
	return LEVELS_DIR + name_or_path.trim_suffix(".tscn") + ".tscn"
