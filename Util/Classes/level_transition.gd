@tool
class_name LevelTransition
extends Resource
## Makes a kind of world object (e.g. the Well) take the player somewhere when interacted with.
## Listed in LevelStats.transitions; applies to every object with object_key spawned in that level.

enum Action {
	GO_TO_LEVEL, ## Move the player to target_level
	RESET_LEVEL, ## Rebuild the current level from a new random seed (forgetting the player's changes)
}

## Which object this applies to (a key of WorldGeneration.OBJECT_STATS_PATHS, e.g. "Well", "Boat")
@export var object_key: String = ""
@export var action: Action = Action.GO_TO_LEVEL:
	set(value):
		action = value
		notify_property_list_changed() # show/hide target_level
## For GO_TO_LEVEL: the level to go to (its LevelStats resource). Stored as a path so the
## target level isn't loaded until the player actually goes there.
@export_file("*.tres") var target_level: String = ""
## (optional) Interaction prompt; empty = "Go to <level name>" or "Reset world"
@export var interact_text: String = ""


func _validate_property(property: Dictionary) -> void:
	match property.name:
		"object_key":
			property.hint = PROPERTY_HINT_ENUM_SUGGESTION
			property.hint_string = ",".join(WorldGeneration.OBJECT_STATS_PATHS.keys())
		"target_level":
			if action != Action.GO_TO_LEVEL:
				property.usage = PROPERTY_USAGE_NO_EDITOR


func get_interact_text() -> String:
	if interact_text:
		return interact_text
	match action:
		Action.GO_TO_LEVEL:
			return "Go to " + LevelStats.get_display_name_of(target_level)
		Action.RESET_LEVEL:
			return "Reset world"
	return ""
