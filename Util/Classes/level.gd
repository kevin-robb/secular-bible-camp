class_name Level
extends Node2D
## Root script for a world layer that the player can be in (overworld, caves, ...).
## Each level is defined by a LevelStats resource (res://Resources/Levels/*.tres) naming the scene that builds it.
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

## This level's settings; set by MainGame after instantiating, before adding it to the tree
var stats: LevelStats


func _enter_tree() -> void:
	add_to_group(GROUP)


## Where the player appears when entering this level.
## @param from_level LevelStats path of the level being left ("" when starting a new game)
## Default: a Marker2D child named "Spawn", or the origin.
func get_spawn_position(_from_level: String) -> Vector2:
	var marker := get_node_or_null(^"Spawn") as Node2D
	return marker.global_position if marker else Vector2.ZERO


## A position that's always clear to stand on, for getting the player unstuck (pause menu "Unstuck").
## Default: where a new game starts (get_spawn_position("")); generated levels keep their center clear.
func get_safe_position() -> Vector2:
	return get_spawn_position("")


## The biome at a position, or null if there isn't one (used to pick background tracks)
func get_biome_at(_position: Vector2) -> BiomeStats:
	return null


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
	return level.stats.outdoors if level and level.stats else true
